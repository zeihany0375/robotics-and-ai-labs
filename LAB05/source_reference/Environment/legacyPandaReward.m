function reward = legacyPandaReward(loggedSignals, updatedInfo, action, isDone, config)
%PANDAREWARD Reward progress and completed holds and penalize unsafe motion.

if nargin < 5
    config = pandaConfig();
end

% Both distances are measured against the target active before the action.
targetPosition = loggedSignals.waypoints(loggedSignals.waypointIndex, :)';
previousDistance = norm(targetPosition - loggedSignals.currentPosition);
newDistance = norm(targetPosition - updatedInfo.currentPosition);
progressReward = config.rewardProgressWeight * (previousDistance - newDistance);

action = action(:);
actionPenalty = config.rewardActionWeight * mean(action.^2);
actionChange = action - loggedSignals.previousAction;
actionChangePenalty = config.rewardActionChangeWeight * mean(actionChange.^2);

% Calculate ordinary reward
reward = progressReward ...
       - actionPenalty ...
       - actionChangePenalty ...
       - config.rewardTimePenalty;


safetyFailure = isDone && ...
    any(updatedInfo.terminationReason == ...
    ["Joint limit violation", "Self-collision", "Uncertified motion"]);

if ~safetyFailure && ...
        newDistance <= config.positionTolerance

    reward = reward + config.rewardDwell;

end

if updatedInfo.waypointCompleted
    reward = reward + config.rewardWaypoint;
end

if isDone
    switch updatedInfo.terminationReason
        case "Success"
            reward = reward + config.rewardSuccess;
        case "Timeout"
            reward = reward + config.rewardTimeout;
        case {"Joint limit violation", "Self-collision", "Uncertified motion"}
            reward = reward + config.rewardFailure;
    end
end
end

