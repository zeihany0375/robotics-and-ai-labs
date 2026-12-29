function [isSafe, failureReason] = pandaSafety(q, config)
%PANDASAFETY Check arm joint limits and Panda self-collision.

q = q(:);
assert(numel(q) == config.numJoints, "Expected exactly seven joint angles.");
withinLimits = all(q >= config.jointLimits(:, 1) & q <= config.jointLimits(:, 2));
if ~withinLimits
    isSafe = false;
    failureReason = "Joint limit violation";
    return
end

jointPositions = pandaFullConfiguration(q, config);
if checkCollision(config.collisionRobot, jointPositions, ...
        "SkippedSelfCollisions", config.skippedBodyPairs)
    isSafe = false;
    failureReason = "Self-collision";
    return
end

isSafe = true;
failureReason = "";
end
