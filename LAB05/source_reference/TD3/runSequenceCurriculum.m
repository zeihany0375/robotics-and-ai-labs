function result=runSequenceCurriculum(root)
% Conservative learned continuation; the frozen baseline is never overwritten.
source=fileparts(mfilename('fullpath'));addpath(source,'-begin');setupPandaTD3();
record=jsondecode(fileread(fullfile(root,'results','BEST_STAGE1.json')));
parent=load(record.checkpoint,'agent');actor=getActor(parent.agent);
sequenceFolder=strtrim(fileread(fullfile(root,'results','latest_sequence14.txt')));
folder=fullfile(root,'results',['curriculum15_' char(datetime('now',Format='yyyyMMdd_HHmmss_SSS'))]);mkdir(folder);
writeText(fullfile(root,'results','latest_curriculum15.txt'),folder);
diary(fullfile(folder,'training_log.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
allSteps=0;budgets=[2000,4000];waypoints=[2,4];result=struct;
for stage=1:2
    config=pandaConfig();config.numWaypoints=waypoints(stage);config.rewardVersion="dense_potential_v1";
    stageFolder=fullfile(folder,sprintf('stage_%d_waypoints',config.numWaypoints));mkdir(stageFolder);
    settings=td3Settings();settings.actorLearnRate=1e-6;settings.policyUpdateFrequency=4;
    settings.targetNoiseStd=.01;settings.explorationStd=.03;settings.explorationMinStd=.005;settings.targetSmoothFactor=.005;
    rng(15010+stage,'twister');fresh=createPandaTD3(makePandaEnv(config),config,settings);
    opts=fresh.AgentOptions;opts.TargetPolicySmoothModel.StandardDeviationMin=.01;
    agent=rlTD3Agent(actor,getCritic(fresh),opts);initialWeights=getLearnableParameters(getActor(agent));
    assert(agent.ExperienceBuffer.Length==0 && agent.AgentOptions.NumStepsToLookAhead==1);
    rng(15000+stage,'twister');training=cell(32,1);
    for k=1:32,[~,training{k}]=pandaReset(config);end
    if stage==1,data=load(fullfile(sequenceFolder,'two_waypoint_cases.mat'),'states');
    else,data=load(fullfile(sequenceFolder,'four_waypoint_development.mat'),'states');end
    development=data.states(1:3);
    save(fullfile(stageFolder,'cases.mat'),'training','development','config','settings','record','-v7.3');
    save(fullfile(stageFolder,'initial_agent.mat'),'agent','config','settings','-v7.3');
    steps=0;updates=0;episode=0;wins=0;safety=0;warm=false;nextCheck=1000;
    rows=cell(0,12);episodeRows=cell(0,7);probeRows=cell(0,5);
    initial=probe(agent,config,development);bestScore=score(initial);bestPath=fullfile(stageFolder,'initial_agent.mat');
    probeRows(end+1,:)={0,initial.successes,initial.error,initial.steps,bestScore};
    rng(15020+stage,'twister');noise=RandStream('mt19937ar','Seed',15030+stage);budget=budgets(stage);
    while steps<budget && ~isfile(fullfile(folder,'STOP_REQUESTED'))
        episode=episode+1;index=mod(episode-1,32)+1;info=training{index};obs=observe(info,config);done=false;ret=0;
        currentActor=getActor(agent);
        % Finish actual episodes. Budget can overshoot by <=599 real steps.
        for t=1:600
            a=getAction(currentActor,{obs});sigma=max(.005,.03*(1-1e-5)^steps);
            action=max(-1,min(1,double(a{1})+sigma*randn(noise,7,1)));
            [nextObs,reward,done,next]=pandaStep(action,info,config);
            append(agent.ExperienceBuffer,struct('Observation',{{obs}},'Action',{{action}},'Reward',reward,'NextObservation',{{nextObs}},'IsDone',logical(done)));
            steps=steps+1;ret=ret+reward;
            rows(end+1,:)={steps,episode,t,index,reward,done,next.isSuccess,next.distanceToWaypoint,next.completedWaypoints,next.dwellSteps,string(next.terminationReason),max(abs(next.appliedJointIncrement))}; %#ok<AGROW>
            info=next;obs=nextObs;if done,break;end
        end
        assert(done);wins=wins+info.isSuccess;
        if ~info.isSuccess && string(info.terminationReason)~="Timeout",safety=safety+1;end
        episodeRows(end+1,:)={episode,steps,t,ret,info.isSuccess,info.completedWaypoints,string(info.terminationReason)}; %#ok<AGROW>
        if agent.ExperienceBuffer.Length>=512
            if ~warm
                weights=getLearnableParameters(getActor(agent));o=agent.AgentOptions;o.PolicyUpdateFrequency=1e9;agent.AgentOptions=o;
                trainFromData(agent,rlTrainingFromDataOptions(MaxEpochs=2,NumStepsPerEpoch=500,Verbose=false,Plots="none"));
                assert(delta(weights,getLearnableParameters(getActor(agent)))==0);
                o=agent.AgentOptions;o.PolicyUpdateFrequency=4;agent.AgentOptions=o;updates=updates+1000;warm=true;
            end
            trainFromData(agent,rlTrainingFromDataOptions(MaxEpochs=1,NumStepsPerEpoch=t,Verbose=false,Plots="none"));updates=updates+t;
        end
        assert(agent.ExperienceBuffer.Length==steps);
        fprintf('CURRICULUM %dWP steps%d/%d ep%d: %s (%d/%d), return %.3f\n',config.numWaypoints,steps,budget,episode,info.terminationReason,info.completedWaypoints,config.numWaypoints,ret);
        writeJson(fullfile(folder,'progress.json'),struct('stageWaypoints',config.numWaypoints,'steps',steps,'budget',budget,'priorStageSteps',allSteps,'updates',updates,'episodes',episode,'successes',wins,'safetyTerminations',safety));
        writeTables(rows,episodeRows,probeRows,stageFolder);
        if steps>=nextCheck || steps>=budget
            check=probe(agent,config,development);s=score(check);
            checkpoint=fullfile(stageFolder,sprintf('step_%05d.mat',steps));save(checkpoint,'agent','config','settings','steps','updates','episode','-v7.3');
            if s>bestScore,bestScore=s;bestPath=checkpoint;end
            probeRows(end+1,:)={steps,check.successes,check.error,check.steps,s};writeTables(rows,episodeRows,probeRows,stageFolder);
            writeJson(fullfile(stageFolder,'best_checkpoint.json'),struct('checkpoint',bestPath,'score',bestScore));
            fprintf('PROBE %dWP %d: %d/3, mean steps %.1f.\n',config.numWaypoints,steps,check.successes,check.steps);
            nextCheck=nextCheck+1000;
        end
    end
    save(fullfile(stageFolder,'final_checkpoint.mat'),'agent','config','settings','steps','updates','episode','-v7.3');
    recordStage=struct('waypoints',config.numWaypoints,'budget',budget,'actualSteps',steps,'updates',updates,'episodes',episode,'trainingSuccesses',wins,'safetyTerminations',safety,'actorParameterChange',delta(initialWeights,getLearnableParameters(getActor(agent))),'bestCheckpoint',bestPath, ...
        'trainingResetSeed',15000+stage,'initialCriticSeed',15010+stage,'learningSeed',15020+stage,'explorationSeed',15030+stage,'criticAndReplayReset',true);
    writeJson(fullfile(stageFolder,'completed.json'),recordStage);
    result.(sprintf('stage%d',stage))=recordStage;allSteps=allSteps+steps;
    % Retain the best development checkpoint, including the unchanged parent.
    chosen=load(bestPath,'agent');actor=getActor(chosen.agent);
    if isfile(fullfile(folder,'STOP_REQUESTED')),break;end
end
result.additionalRealTrainingSteps=allSteps;result.folder=folder;
writeJson(fullfile(folder,'completed.json'),result);disp(result);
end
function p=probe(agent,c,states)
actor=getActor(agent);wins=0;errors=[];steps=[];
for k=1:numel(states)
    info=states{k};obs=observe(info,c);
    for t=1:600,a=getAction(actor,{obs});[obs,~,done,info]=pandaStep(double(a{1}),info,c);if done,break;end;end
    wins=wins+info.isSuccess;errors(end+1)=info.distanceToWaypoint;steps(end+1)=t; %#ok<AGROW>
end
p=struct('successes',wins,'error',mean(errors),'steps',mean(steps));
end
function s=score(p)
s=10000*p.successes-p.steps-10*p.error;
end
function obs=observe(info,c)
obs=[info.q;info.waypoints(info.waypointIndex,:)'-info.currentPosition;(info.waypointIndex-1)/max(1,c.numWaypoints-1);info.dwellSteps/c.requiredDwellSteps;info.previousAction];
end
function d=delta(a,b)
d=0;for k=1:numel(a),x=a{k};y=b{k};if isa(x,'dlarray'),x=extractdata(x);end;if isa(y,'dlarray'),y=extractdata(y);end;d=d+sum((double(x)-double(y)).^2,'all');end;d=sqrt(d);
end
function writeTables(rows,episodes,probes,folder)
writetable(cell2table(rows,VariableNames={'Step','Episode','EpisodeStep','Case','Reward','IsDone','Success','PositionError_m','CompletedWaypoints','DwellSteps','TerminationReason','MaxJointIncrement_rad'}),fullfile(folder,'transitions.csv'));
writetable(cell2table(episodes,VariableNames={'Episode','TotalSteps','EpisodeSteps','Return','Success','CompletedWaypoints','TerminationReason'}),fullfile(folder,'episodes.csv'));
writetable(cell2table(probes,VariableNames={'Steps','Successes','MeanError_m','MeanSteps','Score'}),fullfile(folder,'probes.csv'));
end
function writeJson(path,v)
writeText(path,jsonencode(v,PrettyPrint=true));
end
function writeText(path,v)
fid=fopen(path,'w');assert(fid>=0);cleanup=onCleanup(@()fclose(fid));fprintf(fid,'%s\n',v); %#ok<NASGU>
end
