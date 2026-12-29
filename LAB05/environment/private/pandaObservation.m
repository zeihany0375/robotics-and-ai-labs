function observation = pandaObservation(info, config)
%PANDAOBSERVATION Joint angles, XYZ error, index, dwell, and previous action.

positionError = info.waypoints(info.waypointIndex, :)' - info.currentPosition;
observation = [
    info.q
    positionError
    (info.waypointIndex - 1) / max(1, config.numWaypoints - 1)
    info.dwellSteps / config.requiredDwellSteps
    info.previousAction
];
end
