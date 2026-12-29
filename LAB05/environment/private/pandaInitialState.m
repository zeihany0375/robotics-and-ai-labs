function info = pandaInitialState(q, waypoints, config)
%PANDAINITIALSTATE Assemble episode state at an already-validated start.

info.q = q(:);
info.waypoints = waypoints;
info.waypointIndex = 1;
info.dwellSteps = 0;
info.stepCount = 0;
info.previousAction = zeros(config.numActions, 1);
info.currentPosition = pandaPosition(q, config);
info.evaluatedWaypointIndex = 1;
info.distanceToWaypoint = norm(waypoints(1, :)' - info.currentPosition);
info.completedWaypoints = 0;
info.waypointCompleted = false;
info.isSuccess = false;
info.failureReason = "";
info.terminationReason = "";
info.attemptedJointIncrement = zeros(config.numJoints, 1);
info.appliedJointIncrement = zeros(config.numJoints, 1);
info.motionCertificate = struct('queries',0,'certifiedIntervals',0,'coveredFraction',0, ...
    'minimumCertifiedClearance',Inf,'failureAlpha',NaN,'detail',"");
end
