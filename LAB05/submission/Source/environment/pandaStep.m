
function [nextObservation, reward, isDone, updatedInfo] = pandaStep(action, loggedSignals, config)
%PANDASTEP Apply an action with conservative continuous collision checking.

if nargin < 3
    config = pandaConfig();
end

assert(strlength(loggedSignals.terminationReason) == 0, ...
    "Reset the episode before stepping again.");

validateattributes(action, {'numeric'}, ...
    {'real', 'finite', 'vector', 'numel', config.numActions});

% Normalize and clip the action
action = max(config.actionLowerLimit, ...
    min(config.actionUpperLimit, action(:)));

% Calculate the complete proposed movement
deltaQ = action .* config.maxJointIncrement;
candidate = loggedSignals.q + deltaQ;

% Initialize updated state
updatedInfo = loggedSignals;
updatedInfo.stepCount = loggedSignals.stepCount + 1;
updatedInfo.attemptedJointIncrement = deltaQ;
updatedInfo.evaluatedWaypointIndex = loggedSignals.waypointIndex;
updatedInfo.waypointCompleted = false;

% Certify the entire joint-space segment BEFORE applying the action.
[isSafe, failureReason, updatedInfo.motionCertificate] = ...
    pandaContinuousSafety(loggedSignals.q, candidate, config);

% ==========================================
% ACCEPT OR REJECT MOVEMENT
% ==========================================

if isSafe

    % Accept the complete movement
    updatedInfo.q = candidate;
    updatedInfo.previousAction = action;
    updatedInfo.appliedJointIncrement = deltaQ;

    updatedInfo.currentPosition = pandaPosition(candidate, config);

    % Update waypoint and dwell information
    updatedInfo = advanceWaypoint(updatedInfo, config);

    % Success or timeout
    if updatedInfo.completedWaypoints == config.numWaypoints

        updatedInfo.isSuccess = true;
        updatedInfo.terminationReason = "Success";

    elseif updatedInfo.stepCount >= config.maxEpisodeSteps

        updatedInfo.failureReason = "Timeout";
        updatedInfo.terminationReason = "Timeout";

    end

else

    % Reject the complete movement
    updatedInfo.appliedJointIncrement = zeros(config.numJoints, 1);

    targetPosition = updatedInfo.waypoints( ...
        updatedInfo.evaluatedWaypointIndex, :)';

    updatedInfo.distanceToWaypoint = norm( ...
        targetPosition - updatedInfo.currentPosition);

    updatedInfo.failureReason = failureReason;
    updatedInfo.terminationReason = failureReason;

end

% ==========================================
% FINAL OBSERVATION AND REWARD
% ==========================================

isDone = strlength(updatedInfo.terminationReason) > 0;

nextObservation = pandaObservation(updatedInfo, config);

reward = pandaReward( ...
    loggedSignals, updatedInfo, action, isDone, config);

end


function info = advanceWaypoint(info, config)

targetPosition = info.waypoints( ...
    info.evaluatedWaypointIndex, :)';

info.distanceToWaypoint = norm( ...
    targetPosition - info.currentPosition);

if info.distanceToWaypoint > config.positionTolerance

    info.dwellSteps = 0;
    return;

end

info.dwellSteps = info.dwellSteps + 1;

if info.dwellSteps == config.requiredDwellSteps

    info.waypointCompleted = true;
    info.completedWaypoints = info.completedWaypoints + 1;

    if info.waypointIndex < config.numWaypoints

        info.waypointIndex = info.waypointIndex + 1;
        info.dwellSteps = 0;

    end
end

end
