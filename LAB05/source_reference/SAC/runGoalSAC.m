function runFolder = runGoalSAC(variant,runName,targetSteps,options)
%RUNGOALSAC Collect real episodes, relabel them, run native SAC updates.
%   Workers>0 collects episodes and evaluates on a process pool while this
%   process learns. Resumes from results/<runName>: the replay buffer is rebuilt
%   from the saved episodes in their original order, so checkpoints stay small.
%   InitFrom starts from a saved agent (for example from offlineTrain). Preload
%   names earlier runs whose training episodes fill the replay buffer first;
%   their steps were already spent and are not counted again in this run.
arguments
    variant (1,1) string
    runName (1,1) string
    targetSteps (1,1) double {mustBeInteger,mustBePositive}
    options.Seed (1,1) double = 3101
    options.Workers (1,1) double = 0
    options.Evaluate (1,1) logical = true
    options.Settings (1,1) struct = struct()
    options.InitFrom (1,1) string = ""
    options.Preload (1,:) string = strings(1,0)
end
root = fileparts(mfilename('fullpath'));
addpath(root,fullfile(root,'environment'),'-begin');
[config,settings] = goalSetup(variant,Seed=options.Seed);
maxNumCompThreads(6);   % batch workers start with a single thread
for name = string(fieldnames(options.Settings))'
    settings.(name) = options.Settings.(name);
end
config.goalActionRepeat = settings.ActionRepeat;
config.goalFineReward = settings.FineRewardWeight;
if isfield(settings,'MaxEpisodeSteps'), config.maxEpisodeSteps = settings.MaxEpisodeSteps; end
config.goalContinue = isfield(settings,'Continue') && settings.Continue;
if isfield(settings,'LimitWeight'), config.goalLimitWeight = settings.LimitWeight; end
settings.InitFrom = options.InitFrom;
settings.Preload = options.Preload;
runFolder = fullfile(root,'results',runName);
stateFile = fullfile(runFolder,'state.mat');
loaded = load(fullfile(root,'reference_development_bank.mat'),'bank');
bank = loaded.bank;
tuning = tuningBank();

pool = [];
if options.Workers>0
    pool = gcp('nocreate');
    if isempty(pool), pool = parpool('Processes',options.Workers); end
    wait(parfevalOnAll(pool,@addpath,0,root,fullfile(root,'environment')));
end

if isfile(stateFile)
    S = load(stateFile);
    agent = S.agent;
    state = S.state;
    assert(isequaln(state.Settings,settings),'Settings differ from the saved run.');
    reset(agent.ExperienceBuffer);
    reached = preload(agent,config,settings,root);
    for e = state.Order
        saved.ep = loadEpisode(episodeFile(runFolder,e));
        reached = [reached saved.ep.P1]; %#ok<AGROW>
        append(agent.ExperienceBuffer,relabelEpisode(saved.ep,config,settings, ...
            episodeStream(settings,e),reached));
    end
    assert(agent.ExperienceBuffer.Length==state.ReplayLength,'Replay rebuild mismatch.');
    if isfield(state,'Fingerprint')
        assert(isequal(replayFingerprint(agent.ExperienceBuffer),state.Fingerprint), ...
            'Replay rebuild content mismatch.');
        fprintf('Replay rebuilt exactly: %d rows.\n',agent.ExperienceBuffer.Length);
    end
else
    if ~isfolder(fullfile(runFolder,'episodes')), mkdir(fullfile(runFolder,'episodes')); end
    state = struct("Settings",settings,"Steps",0,"Dispatched",0,"Order",zeros(1,0), ...
        "Updates",0,"ReplayLength",0,"NextEval",settings.EvalInterval,"Seconds",0,"Rng",[]);
    rng(settings.AgentSeed,'twister');
    if settings.InitFrom==""
        agent = createGoalSAC(config,settings);
    else
        initial = load(settings.InitFrom,'agent');
        agent = initial.agent;
        reset(agent.ExperienceBuffer);
        assert(agent.AgentOptions.DiscountFactor==settings.Discount, ...
            'The saved agent uses a different discount.');
    end
    preload(agent,config,settings,root);
    state.ReplayLength = agent.ExperienceBuffer.Length;
    state.Rng = rng;
end
reached = preloadedPositions(settings,root);
for e = state.Order
    saved.ep = loadEpisode(episodeFile(runFolder,e));
    reached = [reached saved.ep.P1]; %#ok<AGROW>
end
rng(state.Rng);
agent.UseExplorationPolicy = true;

clock = tic;
previousSeconds = state.Seconds;
jobs = parallel.FevalFuture.empty;
caps = zeros(1,0);                      % step caps of episodes in flight
maxLag = 1200;                          % updates owed before collection pauses
done = false;
while ~done
    % Stop dispatching at the next evaluation point so it happens on a drained pool.
    limit = min(targetSteps,state.NextEval);
    owed = owedUpdates(state,settings);
    ready = [];
    if isempty(pool)
        if owed==0 && state.Steps<targetSteps
            cap = min(config.maxEpisodeSteps,targetSteps-state.Steps);
            state.Dispatched = state.Dispatched+1;
            state.Rng = rng;
            ready = collectJob(config,getModel(getActor(agent)), ...
                episodeSeed(settings,state.Dispatched),cap);
            rng(state.Rng);
        end
    else
        while numel(jobs)<options.Workers && owed<=maxLag && state.Steps+sum(caps)<limit
            cap = min(config.maxEpisodeSteps,targetSteps-state.Steps-sum(caps));
            state.Dispatched = state.Dispatched+1;
            jobs(end+1) = parfeval(pool,@collectJob,1,config,getModel(getActor(agent)), ...
                episodeSeed(settings,state.Dispatched),cap); %#ok<AGROW>
            caps(end+1) = cap; %#ok<AGROW>
        end
        if ~isempty(jobs)
            if owed>0, patience = 0; else, patience = 5; end
            [index,ep] = fetchNext(jobs,patience);
            if ~isempty(index)
                ready = ep;
                jobs(index) = [];
                caps(index) = [];
            end
        end
    end

    if ~isempty(ready)
        reached = [reached ready.P1]; %#ok<AGROW>
        state = absorb(state,agent,ready,config,settings,runFolder, ...
            previousSeconds+toc(clock),reached);
    end

    batch = min(owedUpdates(state,settings),50);
    for u = 1:batch
        learnFromExperiencesInMemory(agent);
    end
    state.Updates = state.Updates+batch;

    drained = isempty(jobs) && owedUpdates(state,settings)==0;
    if drained && (state.Steps>=state.NextEval || state.Steps>=targetSteps)
        state.Rng = rng;
        state.Seconds = previousSeconds+toc(clock);
        saveState(stateFile,agent,state);
        copyfile(stateFile,fullfile(runFolder,sprintf('agent_%07d.mat',state.Steps)));
        if options.Evaluate
            evaluateAll(agent,config,bank,tuning,runFolder,state.Steps,options.Workers);
            rng(state.Rng);
        end
        state.NextEval = (floor(state.Steps/settings.EvalInterval)+1)*settings.EvalInterval;
        state.Seconds = previousSeconds+toc(clock);
        saveState(stateFile,agent,state);
        done = state.Steps>=targetSteps;
    end
end
end

function owed = owedUpdates(state,settings)
owed = max(0,floor(settings.UpdatesPerStep*max(0,state.Steps-settings.WarmupSteps)) ...
    - state.Updates);
end

function state = absorb(state,agent,ep,config,settings,folder,seconds,reached)
e = ep.Seed-settings.ResetSeed*100000;
save(episodeFile(folder,e),'ep');
[rows,relabelled] = relabelEpisode(ep,config,settings, ...
    episodeStream(settings,e),reached);
append(agent.ExperienceBuffer,rows);
state.Order(end+1) = e;
state.Steps = state.Steps+numel(ep.R);
state.ReplayLength = agent.ExperienceBuffer.Length;
appendRow(fullfile(folder,'ledger.csv'),table(e,numel(ep.R),state.Steps,ep.Reason, ...
    sum(ep.Completed),min(vecnorm(ep.W(ep.Index,:)'-ep.P1)),relabelled.Completions, ...
    state.Updates,state.ReplayLength,seconds, ...
    VariableNames=["Episode","Steps","CumulativeSteps","Reason","RealWaypoints", ...
    "ClosestDistance_m","VirtualCompletions","Updates","ReplayLength","Seconds"]));
end

function reached = preload(agent,config,settings,root)
% Same order and random streams as offlineTrain, so the rows are identical.
[reached,episodes] = preloadedPositions(settings,root);
for k = 1:numel(episodes)
    append(agent.ExperienceBuffer,relabelEpisode(episodes{k},config,settings, ...
        RandStream('mt19937ar','Seed',9000+k),reached));
end
end

function [reached,episodes] = preloadedPositions(settings,root)
episodes = {};
reached = zeros(3,0);
for source = settings.Preload
    folder = fullfile(root,'results',source,'episodes');
    if ~isfolder(folder), folder = fullfile(root,'results',source); end
    files = dir(fullfile(folder,'episode_*.mat'));
    assert(~isempty(files),'No saved episodes in %s.',source);
    for f = files'
        saved.ep = loadEpisode(fullfile(f.folder,f.name));
        episodes{end+1} = saved.ep; %#ok<AGROW>
        reached = [reached saved.ep.P1]; %#ok<AGROW>
    end
end
end

function f = replayFingerprint(buffer)
% Order-sensitive sums over every stored row.
E = allExperiences(buffer);
n = numel(E);
values = zeros(1,n);
for k = 1:n
    values(k) = double(E(k).Reward)+sum(double(E(k).Observation{1}(:))) ...
        +2*sum(double(E(k).Action{1}(:)))+3*sum(double(E(k).NextObservation{1}(:))) ...
        +5*double(E(k).IsDone);
end
f = [n sum(values) sum(values.*(1:n))];
end

function seed = episodeSeed(settings,episode)
seed = settings.ResetSeed*100000+episode;
end

function stream = episodeStream(settings,episode)
stream = RandStream('mt19937ar','Seed',episodeSeed(settings,episode)+50000);
end

function file = episodeFile(folder,episode)
file = fullfile(folder,'episodes',sprintf('episode_%06d.mat',episode));
end

function saveState(file,agent,state)
state.Fingerprint = replayFingerprint(agent.ExperienceBuffer);
temporary = file+".partial.mat";
save(temporary,'agent','state');
movefile(temporary,file,'f');
end

function appendRow(file,row)
writetable(row,file,WriteMode="append",WriteVariableNames=~isfile(file));
end

function evaluateAll(agent,config,bank,tuning,folder,step,workers)
[summary,cases] = evaluateGoalSAC(agent,config,bank,"projected",workers);
writetable(cases,fullfile(folder,sprintf('cases_%07d.csv',step)));
summary = [table(step,"development",VariableNames=["TrainingSteps","Bank"]) summary];
local = evaluateGoalSAC(agent,config,tuning,"projected",workers);
local = [table(step,"local14003",VariableNames=["TrainingSteps","Bank"]) local];
appendRow(fullfile(folder,'evaluations.csv'),[summary;local]);
end

function bank = tuningBank()
% Ten local-region cases (protected pandaReset, seed 14003). This approximates
% the team's TD3 tuning set; their generator file is not on this computer.
previous = rng;
restore = onCleanup(@() rng(previous));
rng(14003,'twister');
base = pandaConfig();
bank.Cases = repmat(struct('observation',[],'info',[]),10,1);
for k = 1:10
    [bank.Cases(k).observation,bank.Cases(k).info] = pandaReset(base);
end
end
