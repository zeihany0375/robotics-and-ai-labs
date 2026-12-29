function reward=pandaReward(previous,next,action,isDone,config)
%PANDAREWARD Bounded dense cost plus discount-consistent potential shaping.
if isfield(config,'rewardVersion') && string(config.rewardVersion)=="legacy"
    reward=legacyPandaReward(previous,next,action,isDone,config);return
end
target=previous.waypoints(previous.waypointIndex,:)';
distance=norm(target-next.currentPosition);action=action(:);
base=-0.05*min(distance/config.positionTolerance,4)-0.005 ...
    -0.002*mean(action.^2)-0.002*mean((action-previous.previousAction).^2);
if next.waypointCompleted,base=base+1;end
if isDone
    switch next.terminationReason
        case "Success",base=base+5;
        case "Timeout",base=base-1;
        case {"Joint limit violation","Self-collision","Uncertified motion"},base=base-25;
    end
end
if isfield(config,'rewardVersion') && string(config.rewardVersion)=="direct_progress_v2"
    oldDistance=norm(target-previous.currentPosition);
    oldProgress=min(config.numWaypoints,previous.completedWaypoints+previous.dwellSteps/config.requiredDwellSteps);
    newProgress=min(config.numWaypoints,next.completedWaypoints+next.dwellSteps/config.requiredDwellSteps);
    reward=base+5*(oldDistance-distance)/config.positionTolerance+0.5*(newProgress-oldProgress);
    return
end
before=potential(previous,config);after=0;
if ~isDone,after=potential(next,config);end
reward=base+0.99*after-before;
end

function value=potential(info,config)
distance=norm(info.waypoints(info.waypointIndex,:)'-info.currentPosition);
progress=info.completedWaypoints+info.dwellSteps/config.requiredDwellSteps;
value=-2*log1p(distance/config.positionTolerance)+0.5*progress;
end
