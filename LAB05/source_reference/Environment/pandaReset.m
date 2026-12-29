function [initialObservation, loggedSignals] = pandaReset(config)
%PANDARESET Sample a safe start and four ordered, separated targets.

if nargin < 1
    config = pandaConfig();
end

for attempt = 1:config.maxSamplingAttempts
    q = sampleArm(config.taskStartArm, config.startJointRange);
    if pandaSafety(q, config)
        break
    end
    if attempt == config.maxSamplingAttempts
        error("Panda:StartSampling", "Could not sample a safe episode start.");
    end
end
startPosition = pandaPosition(q, config);

waypoints = zeros(config.numWaypoints, 3);
waypointJointConfigurations = zeros(config.numJoints, config.numWaypoints);
waypointsGenerated = 0;
for attempt = 1:config.maxSamplingAttempts
    if isfield(config, 'maximumInitialTargetDistance')
        assert(config.numWaypoints == 1, 'Near-target reset is for Stage 1 only.');
        candidate = sampleArm(q, config.nearTargetJointRange);
    else
        candidate = sampleArm(config.taskStartArm, config.waypointJointRange);
    end
    if ~pandaSafety(candidate, config)
        continue
    end

    targetPosition = pandaPosition(candidate, config)';
    if isfield(config, 'maximumInitialTargetDistance') && ...
            norm(targetPosition - startPosition') > config.maximumInitialTargetDistance
        continue
    end
    previousPositions = [startPosition'; waypoints(1:waypointsGenerated, :)];
    if any(vecnorm(previousPositions - targetPosition, 2, 2) < config.minWaypointSeparation)
        continue
    end

    waypointsGenerated = waypointsGenerated + 1;
    waypoints(waypointsGenerated, :) = targetPosition;
    waypointJointConfigurations(:, waypointsGenerated) = candidate;
    if waypointsGenerated == config.numWaypoints
        break
    end
end
if waypointsGenerated < config.numWaypoints
    error("Panda:WaypointSampling", "Could not sample four safe and separated waypoints.");
end

loggedSignals = pandaInitialState(q, waypoints, config);
loggedSignals.waypointJointConfigurations = waypointJointConfigurations;
initialObservation = pandaObservation(loggedSignals, config);
end

function q = sampleArm(centre, range)
q = centre + (2 * rand(size(centre)) - 1) .* range;
end
