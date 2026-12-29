function ep = collectEpisode(policyFcn,config,obs,info,maxSteps)
%COLLECTEPISODE Run one real four-waypoint episode through the protected step.
%   policyFcn maps (observation, state) to a raw action in [-1,1]^7.
N = min(maxSteps,config.maxEpisodeSteps-info.stepCount);
ep = struct("O",zeros(19,N),"A",zeros(7,N),"C",zeros(7,N),"NO",zeros(19,N), ...
    "R",zeros(1,N),"Done",false(1,N),"P0",zeros(3,N),"P1",zeros(3,N), ...
    "Index",zeros(1,N),"Completed",false(1,N),"Block",zeros(1,N), ...
    "W",info.waypoints,"Reason","");
repeat = 1;
if isfield(config,'goalActionRepeat'), repeat = config.goalActionRepeat; end
block = 0; held = repeat;
T = 0;
for t = 1:N
    if held>=repeat                    % new decision
        raw = policyFcn(obs,info);
        held = 0; block = block+1;
    end
    held = held+1;
    ep.Block(t) = block;
    command = pandaPilotAction(raw,info.q,config);
    ep.O(:,t) = obs;
    ep.A(:,t) = raw(:);
    ep.C(:,t) = command;
    ep.P0(:,t) = info.currentPosition;
    ep.Index(t) = info.waypointIndex;
    [obs,reward,done,info] = pandaStep(command,info,config);
    ep.NO(:,t) = obs;
    ep.R(t) = reward;
    ep.Done(t) = done;
    ep.P1(:,t) = info.currentPosition;
    ep.Completed(t) = info.waypointCompleted;
    if info.waypointCompleted
        held = repeat;                 % decide again for the next waypoint
    end
    T = t;
    if done
        break
    end
end
ep.Reason = string(info.terminationReason);
for name = ["O","A","C","NO","R","Done","P0","P1","Index","Completed","Block"]
    ep.(name) = ep.(name)(:,1:T);
end
end
