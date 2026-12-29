function config = pandaConfig()
%PANDACONFIG Shared kinematics, task settings, and reward parameters.

persistent cachedConfig
if ~isempty(cachedConfig)
    config = cachedConfig;
    return
end

config.robot = loadrobot("frankaEmikaPanda", "DataFormat", "struct");
config.endEffector = "panda_hand";
config.numJoints = 7;
config.jointNames = "panda_joint" + string((1:config.numJoints)');
configuration = homeConfiguration(config.robot);
configurationNames = string({configuration.JointName});
[foundArm, config.armIndices] = ismember(config.jointNames, configurationNames);
[foundFingers, config.fingerIndices] = ismember( ...
    ["panda_finger_joint1", "panda_finger_joint2"], configurationNames);
assert(all(foundArm) && all(foundFingers), "Panda joint mapping is incomplete.");
config.homeJointPositions = [configuration.JointPosition];
config.fingerPosition = 0.02;

config.jointLimits = nan(config.numJoints, 2);
bodies = config.robot.Bodies;
for i = 1:numel(bodies)
    [foundJoint, armIndex] = ismember(string(bodies{i}.Joint.Name), config.jointNames);
    if foundJoint
        config.jointLimits(armIndex, :) = bodies{i}.Joint.PositionLimits;
    end
end
assert(all(isfinite(config.jointLimits), "all"), "Panda arm joint limits are incomplete.");

config.collisionRobot = copy(config.robot);
config.collisionRobot.DataFormat = "row";
config.skippedBodyPairs = cell(0, 2);
for i = 1:numel(bodies)
    if ~isempty(bodies{i}.Parent)
        config.skippedBodyPairs(end + 1, :) = {bodies{i}.Parent.Name, bodies{i}.Name};
    end
end
% The hand is attached to link7 through the fixed link8.
config.skippedBodyPairs(end + 1, :) = {'panda_link7', 'panda_hand'};

config.numWaypoints = 4;
config.positionTolerance = 0.02;
config.dwellTime = 0.5;
config.sampleTime = 0.05;
config.stepsPerSecond = 1 / config.sampleTime;
config.requiredDwellSteps = ceil(config.dwellTime / config.sampleTime);
config.maxEpisodeSteps = 600;
config.maxEpisodeTime = config.maxEpisodeSteps * config.sampleTime;

config.numObservations = 19;
config.numActions = config.numJoints;
config.actionUpperLimit = ones(config.numActions, 1);
config.actionLowerLimit = -config.actionUpperLimit;
config.maxJointIncrement = 0.01;
% Conservative continuous self-collision certificate (metres).
config.ccdClearanceMargin = 1e-4;
config.ccdMaxDepth = 24;
config.ccdMaxQueries = 4096;
config.motionModel = pandaMotionModel(config);

config.taskStartArm = [0; -pi/4; 0; -3*pi/4; 0; pi/2; pi/4];
% Local sampling ranges for Progress 2. Keep these aligned with the team configuration.
config.startJointRange = deg2rad(5) * ones(config.numJoints, 1);
config.waypointJointRange = deg2rad(10) * ones(config.numJoints, 1);
config.minWaypointSeparation = 0.04;
config.maxSamplingAttempts = 3000;

config.rewardProgressWeight = 10;
config.rewardWaypoint = 20;
config.rewardDwell = 0.1;
config.rewardActionWeight = 0.025;
config.rewardActionChangeWeight = 0.010;
config.rewardTimePenalty = 0.005;
config.rewardSuccess = 100;
config.rewardFailure = -100;
config.rewardTimeout = -20;

cachedConfig = config;
end
