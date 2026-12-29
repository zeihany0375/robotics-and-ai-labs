function result=runLocalArm(studyFolder,arm,stepBudget)
%RUNLOCALARM Matched fresh, bounded TD3 policies with two dense rewards.
if nargin<3,stepBudget=20000;end
arm=string(arm);assert(any(arm==["potential","direct"]));
source=fileparts(mfilename('fullpath'));addpath(source,'-begin');setupPandaTD3();
folder=fullfile(studyFolder,char(arm));assert(~isfolder(folder));mkdir(folder);
diary(fullfile(folder,'training_log.txt'));cleanup=onCleanup(@()diary('off')); %#ok<NASGU>
data=load(fullfile(studyFolder,'shared_cases.mat'));template=load(fullfile(studyFolder,'fresh_agent_template.mat'));
agent=template.agent;config=data.config;settings=template.settings;
if arm=="direct",config.rewardVersion="direct_progress_v2";end
assert(agent.ExperienceBuffer.Length==0 && agent.AgentOptions.NumStepsToLookAhead==1);
save(fullfile(folder,'initial_agent.mat'),'agent','config','settings','-v7.3');
status=struct('status','training','arm',char(arm),'budget',stepBudget,'codeFolder',source, ...
    'reward',char(config.rewardVersion),'actorOutputScale',.25,'goalInputScale_m',.02);
writeJson(fullfile(folder,'status.json'),status);
rng(7102,'twister');stream=RandStream('mt19937ar','Seed',7103);
steps=0;updates=0;segments=0;successes=0;safety=0;truncated=0;warm=false;
nextCheck=1000;bestScore=-Inf;bestPath=fullfile(folder,'initial_agent.mat');
rows=cell(0,10);probeRows=cell(0,5);timer=tic;
baseline=probe(agent,data,config);bestScore=score(baseline);
probeRows(end+1,:)={0,baseline.reach,baseline.hold,baseline.error,bestScore};writeProbes(probeRows,folder);
stopFile=fullfile(folder,'STOP_REQUESTED');
while steps<stepBudget && ~isfile(stopFile)
    segments=segments+1;caseIndex=mod(segments-1,numel(data.trainingCases))+1;
    info=data.trainingCases{caseIndex};obs=observe(info,config);actor=getActor(agent);done=false;
    for t=1:min(100,stepBudget-steps)
        command=getAction(actor,{obs});sigma=max(.02,.10*(1-1e-5)^steps);
        action=max(-1,min(1,double(command{1})+sigma*randn(stream,7,1)));
        [nextObs,reward,done,next]=pandaStep(action,info,config);
        append(agent.ExperienceBuffer,struct('Observation',{{obs}},'Action',{{action}}, ...
            'Reward',reward,'NextObservation',{{nextObs}},'IsDone',logical(done)));
        steps=steps+1;
        rows(end+1,:)={steps,segments,t,caseIndex,reward,logical(done),logical(next.isSuccess), ...
            next.distanceToWaypoint,next.dwellSteps,string(next.terminationReason)}; %#ok<AGROW>
        info=next;obs=nextObs;if done,break;end
    end
    successes=successes+info.isSuccess;
    if done && ~info.isSuccess,safety=safety+1;end
    if ~done,truncated=truncated+1;end
    if agent.ExperienceBuffer.Length>=512
        if ~warm
            weights=getLearnableParameters(getActor(agent));opts=agent.AgentOptions;
            opts.PolicyUpdateFrequency=1e9;agent.AgentOptions=opts;
            trainFromData(agent,rlTrainingFromDataOptions(MaxEpochs=2,NumStepsPerEpoch=500,Verbose=false,Plots="none"));
            assert(parameterDelta(weights,getLearnableParameters(getActor(agent)))==0);
            opts=agent.AgentOptions;opts.PolicyUpdateFrequency=2;agent.AgentOptions=opts;
            updates=updates+1000;warm=true;
        end
        trainFromData(agent,rlTrainingFromDataOptions(MaxEpochs=1,NumStepsPerEpoch=t,Verbose=false,Plots="none"));
        updates=updates+t;
    end
    assert(agent.ExperienceBuffer.Length==steps);
    progress=struct('steps',steps,'budget',stepBudget,'segments',segments,'successes',successes, ...
        'safetyTerminations',safety,'nonterminalSegmentEnds',truncated,'gradientUpdates',updates);
    writeJson(fullfile(folder,'progress.json'),progress);
    if steps>=nextCheck || steps>=stepBudget
        check=probe(agent,data,config);s=score(check);
        path=fullfile(folder,sprintf('step_%05d.mat',steps));
        save(path,'agent','config','settings','steps','updates','segments','-v7.3');
        if s>bestScore,bestScore=s;bestPath=path;end
        probeRows(end+1,:)={steps,check.reach,check.hold,check.error,s};writeProbes(probeRows,folder);
        writeJson(fullfile(folder,'best_checkpoint.json'),struct('checkpoint',bestPath,'score',bestScore));
        fprintf('%s %d/%d: reach %d/5 hold %d/5.\n',arm,steps,stepBudget,check.reach,check.hold);
        nextCheck=nextCheck+1000;
        if size(probeRows,1)>=3 && all(cell2mat(probeRows(end-1:end,2:3))==5,'all'),break;end
    end
end
transitions=cell2table(rows,VariableNames={'Step','Segment','SegmentStep','Case','Reward', ...
    'IsDone','Success','PositionError_m','DwellSteps','TerminationReason'});
writetable(transitions,fullfile(folder,'transitions.csv'));
save(fullfile(folder,'final_checkpoint.mat'),'agent','config','settings','steps','updates','segments','transitions','-v7.3');
result=struct('steps',steps,'gradientUpdates',updates,'segments',segments,'successfulSegments',successes, ...
    'safetyTerminations',safety,'nonterminalSegmentEnds',truncated,'bestCheckpoint',bestPath,'wallTime_s',toc(timer));
status.status='completed';status.result=result;writeJson(fullfile(folder,'status.json'),status);disp(result);
end

function result=probe(agent,data,config)
actor=getActor(agent);wins=[0,0];errors=zeros(5,1);
for task=1:2
    if task==1,states=data.developmentCases;cap=100;else,states=data.holdCases;cap=50;end
    for k=1:5
        info=states{k};obs=observe(info,config);
        for t=1:cap
            command=getAction(actor,{obs});[obs,~,done,info]=pandaStep(double(command{1}),info,config);
            if done,break;end
        end
        wins(task)=wins(task)+info.isSuccess;if task==1,errors(k)=info.distanceToWaypoint;end
    end
end
result=struct('reach',wins(1),'hold',wins(2),'error',mean(errors));
end

function value=score(result)
value=100*result.reach-result.error;if result.hold<5,value=value-10000+10*result.hold;end
end

function obs=observe(info,config)
obs=[info.q;info.waypoints(1,:)'-info.currentPosition;0;info.dwellSteps/config.requiredDwellSteps;info.previousAction];
end

function value=parameterDelta(a,b)
value=0;
for k=1:numel(a),x=a{k};y=b{k};if isa(x,'dlarray'),x=extractdata(x);end;if isa(y,'dlarray'),y=extractdata(y);end
    d=double(x)-double(y);value=value+sum(d(:).^2);
end
value=sqrt(value);
end

function writeProbes(rows,folder)
writetable(cell2table(rows,VariableNames={'Steps','ReachSuccesses','HoldSuccesses','MeanError_m','Score'}),fullfile(folder,'probes.csv'));
end

function writeJson(path,value)
fid=fopen(path,'w');assert(fid>=0);cleanup=onCleanup(@()fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s\n',jsonencode(value,PrettyPrint=true));
end
