function [env, config] = makePandaEnv(config)
%MAKEPANDAENV Create the sequential waypoint reaching environment.

if nargin < 1
    config = pandaConfig();
end

observationInfo = rlNumericSpec([config.numObservations, 1]);
observationInfo.Name = "joint angles, target error, waypoint index, dwell, previous action";
actionInfo = rlNumericSpec([config.numActions, 1], ...
    "LowerLimit", config.actionLowerLimit, "UpperLimit", config.actionUpperLimit);
actionInfo.Name = "normalized joint increments";

env = rlFunctionEnv(observationInfo, actionInfo, ...
    @(action, info) pandaStep(action, info, config), @() pandaReset(config));
end
