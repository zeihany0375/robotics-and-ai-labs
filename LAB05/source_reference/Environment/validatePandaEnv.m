function results = validatePandaEnv(outputDirectory, config)
%VALIDATEPANDAENV Run the Progress 2 checks and save reproducible evidence.

if nargin < 1
    outputDirectory = fullfile(fileparts(mfilename("fullpath")), "progress2_results", "validation");
end
if nargin < 2
    config = pandaConfig();
end
if ~isfolder(outputDirectory)
    mkdir(outputDirectory);
end

previousRng = rng;
restoreRng = onCleanup(@() rng(previousRng));
rng(2202, "twister");
env = makePandaEnv(config);
initialObservation = reset(env);
[observation, reward, done] = step(env, zeros(config.numActions, 1));
assert(isequal(size(initialObservation), [config.numObservations, 1]));
assert(isequal(size(observation), [config.numObservations, 1]));
assert(isfinite(reward) && ~done, "Public environment smoke check failed.");

rng(2202, "twister");
resetResults = validateResets(config);
writetable(resetResults, fullfile(outputDirectory, "reset_validation.csv"));
fprintf("Reset validation passed for %d cases with distinct starts.\n", height(resetResults));

[safetyResults, safetyCommands] = validateSafety(config);
writetable(safetyResults, fullfile(outputDirectory, "safety_checks.csv"));
writetable(safetyCommands, fullfile(outputDirectory, "safety_commands.csv"));
fprintf("Clipping, joint-limit termination, self-collision termination, and timeout passed.\n");

[waypointQ, waypoints] = sequenceWaypoints(config);
interruptedHold = validateInterruptedHold(waypoints, config);
orderedCompletion = validateOrderedCompletion(waypointQ, waypoints, config);
saveSequence(interruptedHold, "interrupted_hold", "Interrupted hold at waypoint 1", ...
    outputDirectory, config);
saveSequence(orderedCompletion, "ordered_completion", "Out-of-order visit followed by all four holds", ...
    outputDirectory, config);
fprintf("Sequence checks passed in %d and %d steps.\n", ...
    height(interruptedHold), height(orderedCompletion));
results = struct("resets", resetResults, "safety", safetyResults, ...
    "interruptedHold", interruptedHold, "orderedCompletion", orderedCompletion);
end

function cases = validateResets(config)
numCases = 20;
starts = zeros(numCases, config.numJoints);
targets = zeros(numCases, 3 * config.numWaypoints);
witnesses = zeros(numCases, config.numJoints * config.numWaypoints);
minSeparation = zeros(numCases, 1);
for i = 1:numCases
    [observation, state] = pandaReset(config);
    assert(isequal(size(observation), [config.numObservations, 1]) && all(isfinite(observation)));
    assert(state.waypointIndex == 1 && state.dwellSteps == 0 && state.stepCount == 0);
    assert(state.completedWaypoints == 0 && ~state.isSuccess && state.terminationReason == "");
    assert(pandaSafety(state.q, config));
    assert(all(abs(state.q - config.taskStartArm) <= config.startJointRange + 1e-12));
    assert(norm(pandaPosition(state.q, config) - state.currentPosition) < 1e-12);

    for wp = 1:config.numWaypoints
        witness = state.waypointJointConfigurations(:, wp);
        assert(pandaSafety(witness, config));
        assert(all(abs(witness - config.taskStartArm) <= config.waypointJointRange + 1e-12));
        assert(norm(pandaPosition(witness, config) - state.waypoints(wp, :)') < 1e-12);
    end
    points = [state.currentPosition'; state.waypoints];
    separation = inf;
    for j = 1:config.numWaypoints
        separation = min(separation, min(vecnorm(points(j+1:end, :) - points(j, :), 2, 2)));
    end
    assert(separation >= config.minWaypointSeparation - 1e-12);
    starts(i, :) = state.q';
    targets(i, :) = reshape(state.waypoints', 1, []);
    witnesses(i, :) = reshape(state.waypointJointConfigurations, 1, []);
    minSeparation(i) = separation;
end
assert(size(unique(starts, "rows"), 1) == numCases, "Sampled starts must be distinct in this run.");
cases = table((1:numCases)', true(numCases, 1), true(numCases, 1), minSeparation, ...
    'VariableNames', ["Case", "StartSafe", "AllWaypointWitnessesSafe", "MinimumSeparation_m"]);
cases = [cases, array2table(starts, 'VariableNames', "StartQ" + (1:config.numJoints) + "_rad")];
targetNames = reshape(("W" + (1:config.numWaypoints)' + ["_X_m", "_Y_m", "_Z_m"])', 1, []);
cases = [cases, array2table(targets, 'VariableNames', targetNames)];
witnessNames = reshape("W" + (1:config.numWaypoints) + "_Q" + (1:config.numJoints)' + "_rad", 1, []);
cases = [cases, array2table(witnesses, 'VariableNames', witnessNames)];
end

function [cases, commands] = validateSafety(config)
[~, targets] = sequenceWaypoints(config);
q = config.taskStartArm;
action = zeros(config.numJoints, 1);
for signValue = [-1, 1]
    action(1) = signValue * 3;
    state = pandaInitialState(q, targets, config);
    [~, ~, done, after] = pandaStep(action, state, config);
    expectedDelta = zeros(config.numJoints, 1);
    expectedDelta(1) = signValue * config.maxJointIncrement(1);
    assert(~done && norm(after.q - q - expectedDelta) < 1e-12);
    assert(isequal(after.appliedJointIncrement, expectedDelta));
end

qLimit = q;
qLimit(1) = config.jointLimits(1, 1) + config.maxJointIncrement(1) / 4;
limitAction = zeros(config.numActions, 1);
limitAction(1) = -1;
limitReward = verifySafetyTerminal(qLimit, limitAction, "Joint limit violation", targets, config);

[qSafe, qCollision] = collisionTestPoses(config);
collisionAction = (qCollision - qSafe) ./ config.maxJointIncrement;
assert(all(abs(collisionAction) <= 1));
collisionReward = verifySafetyTerminal(qSafe, collisionAction, "Self-collision", targets, config);

timeout = pandaInitialState(q, targets, config);
timeout.stepCount = config.maxEpisodeSteps - 1;
[~, timeoutReward, done, after] = pandaStep(zeros(config.numActions, 1), timeout, config);
assert(done && ~after.isSuccess && after.terminationReason == "Timeout");
assert(after.stepCount == config.maxEpisodeSteps);
assert(abs(timeoutReward - (config.rewardTimeout - config.rewardTimePenalty)) < 1e-9);

cases = table(["Positive and negative clipping"; "Joint limit"; "Self-collision"; "Timeout"], ...
    true(4, 1), [NaN; limitReward; collisionReward; timeoutReward], ...
    'VariableNames', ["Check", "Passed", "TerminalReward"]);
commands = table(["Joint limit"; "Self-collision"], 'VariableNames', "Check");
commands = [commands, array2table([qLimit'; qSafe'], ...
    'VariableNames', "StartQ" + (1:config.numJoints) + "_rad")];
commands = [commands, array2table([limitAction'; collisionAction'], ...
    'VariableNames', "Action" + (1:config.numActions))];
end

function reward = verifySafetyTerminal(q, action, reason, waypoints, config)
assert(pandaSafety(q, config), "Safety fixture must start at a valid pose.");
state = pandaInitialState(q, waypoints, config);
[~, reward, done, after] = pandaStep(action, state, config);
assert(done && ~after.isSuccess && after.failureReason == reason);
assert(after.stepCount == 1 && isequal(after.q, q) && ~any(after.appliedJointIncrement));
assert(~after.waypointCompleted && after.completedWaypoints == 0 && after.dwellSteps == 0);
expectedReward = config.rewardFailure - config.rewardTimePenalty - ...
    (config.rewardActionWeight + config.rewardActionChangeWeight) * mean(action.^2);
assert(abs(reward - expectedReward) < 1e-9);
end

function [qSafe, qCollision] = collisionTestPoses(config)
stream = RandStream("mt19937ar", "Seed", 2203);
lower = config.jointLimits(:, 1);
upper = config.jointLimits(:, 2);
for i = 1:500
    qCollision = lower + (upper - lower) .* rand(stream, config.numJoints, 1);
    [safe, reason] = pandaSafety(qCollision, config);
    if ~safe && reason == "Self-collision"
        break
    end
end
assert(~safe && reason == "Self-collision", "Could not find an in-limit collision fixture.");

qSafe = config.taskStartArm;
assert(pandaSafety(qSafe, config));
% Shrink the bracket until one permitted action crosses into collision.
while any(abs(qCollision - qSafe) > config.maxJointIncrement)
    middle = (qCollision + qSafe) / 2;
    if pandaSafety(middle, config)
        qSafe = middle;
    else
        qCollision = middle;
    end
end
assert(pandaSafety(qSafe, config));
[~, collisionReason] = pandaSafety(qCollision, config);
assert(collisionReason == "Self-collision");
end

function [jointTargets, targets] = sequenceWaypoints(config)
jointTargets = repmat(config.taskStartArm, 1, config.numWaypoints);
jointTargets(1:2, :) = jointTargets(1:2, :) + deg2rad([-9, 9, -9, 9; -7, -7, 7, 7]);
targets = zeros(config.numWaypoints, 3);
for wp = 1:config.numWaypoints
    assert(pandaSafety(jointTargets(:, wp), config));
    targets(wp, :) = pandaPosition(jointTargets(:, wp), config)';
end
end

function trace = validateInterruptedHold(targets, config)
qReference = config.taskStartArm;
targets(1, :) = pandaPosition(qReference, config)';
action = zeros(config.numActions, 1);
action(1) = 1;
jointStep = action .* config.maxJointIncrement;

% Find two safe configurations on opposite sides
% of the waypoint's 2 cm tolerance boundary.

found = false;

for n = 2:100

    qOutside = qReference + n * jointStep;
    qInside = qOutside - jointStep;

    % Both configurations must be safe
    if ~pandaSafety(qInside, config) || ...
       ~pandaSafety(qOutside, config)
        continue;
    end

    distanceInside = norm( ...
        pandaPosition(qInside, config) - targets(1, :)');

    distanceOutside = norm( ...
        pandaPosition(qOutside, config) - targets(1, :)');

    if distanceInside <= config.positionTolerance && ...
       distanceOutside > config.positionTolerance

        found = true;
        break;

    end
end

assert(found, ...
    'Could not find safe inside/outside configurations.');

fprintf('Inside distance: %.4f m\n', distanceInside);
fprintf('Outside distance: %.4f m\n', distanceOutside);

holdSteps = config.requiredDwellSteps;
zeroAction = zeros(config.numActions, 1);
commands = [-action, repmat(zeroAction, 1, holdSteps - 2), action, ...
    -action, repmat(zeroAction, 1, holdSteps - 1)];
phases = [repmat("First hold", holdSteps - 1, 1); "Exit tolerance"; ...
    repmat("Fresh hold", holdSteps, 1)];
state = pandaInitialState(qOutside, targets, config);
trace = table();
for j = 1:size(commands, 2)
    [state, row, done] = recordStep(commands(:, j), state, phases(j), 1, config);
    assert(~done);
    trace = appendRow(trace, row);
end
assert(isequal(trace.DwellStepsScored', [1:holdSteps-1, 0, 1:holdSteps]));
assert(all(trace.CompletedWaypoints(1:end-1) == 0) && trace.CompletedWaypoints(end) == 1);
assert(trace.NextWaypoint(end) == 2 && trace.NextDwellSteps(end) == 0);
assert(abs(trace.Reward(3) - ...
    (config.rewardDwell - config.rewardTimePenalty)) < 1e-9);
assert(abs(trace.Reward(end) - ...
    (config.rewardWaypoint + config.rewardDwell ...
    - config.rewardTimePenalty)) < 1e-9);
end

function trace = validateOrderedCompletion(jointTargets, targets, config)
state = pandaInitialState(config.taskStartArm, targets, config);
trace = table();
phase = "Out-of-order waypoint 3";
[state, trace] = moveTo(jointTargets(:, 3), state, trace, phase, 3, config);
zeroAction = zeros(config.numActions, 1);
assert(norm(targets(3, :)' - state.currentPosition) < 1e-12);
for i = 1:config.requiredDwellSteps
    [state, row, done] = recordStep(zeroAction, state, phase, 3, config);
    assert(~done && state.waypointIndex == 1 && state.completedWaypoints == 0);
    trace = appendRow(trace, row);
end
assert(all(trace.CompletedWaypoints == 0));

for wp = 1:config.numWaypoints
    assert(state.waypointIndex == wp);
    phase = "Waypoint " + wp;
    [state, trace] = moveTo(jointTargets(:, wp), state, trace, phase, wp, config);
    assert(norm(targets(wp, :)' - state.currentPosition) < 1e-12);
    while state.completedWaypoints < wp
        [state, row, done] = recordStep(zeroAction, state, phase, wp, config);
        assert(~done || wp == config.numWaypoints && state.isSuccess);
        trace = appendRow(trace, row);
    end
end
completionRows = trace.WaypointCompleted;
assert(isequal(trace.WaypointScored(completionRows)', 1:config.numWaypoints));
assert(all(trace.DwellStepsScored(completionRows) == config.requiredDwellSteps));
assert(sum(trace.IsDone) == 1 && trace.IsDone(end) && state.isSuccess);
assert(abs(trace.Reward(end) - ...
    (config.rewardWaypoint + config.rewardSuccess + ...
    config.rewardDwell - config.rewardTimePenalty)) < 1e-9);
end

function [state, trace] = moveTo(qGoal, state, trace, phase, commandedWaypoint, config)
deltaQ = qGoal - state.q;
steps = ceil(max(abs(deltaQ) ./ config.maxJointIncrement));
if steps == 0
    return
end
action = deltaQ ./ (steps * config.maxJointIncrement);
for i = 1:steps
    [state, row, done] = recordStep(action, state, phase, commandedWaypoint, config);
    assert(~done && ~state.waypointCompleted, "Waypoint fixture switched too early.");
    trace = appendRow(trace, row);
end
end

function [state, row, done] = recordStep(action, state, phase, commandedWaypoint, config)
[~, reward, done, state] = pandaStep(action, state, config);
dwellScored = state.dwellSteps;
if state.waypointCompleted
    dwellScored = config.requiredDwellSteps;
end
commandedDistance = norm(state.waypoints(commandedWaypoint, :)' - state.currentPosition);
row = table(state.stepCount, phase, commandedWaypoint, commandedDistance, ...
    state.evaluatedWaypointIndex, state.distanceToWaypoint, dwellScored, ...
    state.waypointIndex, state.dwellSteps, state.waypointCompleted, ...
    state.completedWaypoints, reward, done, state.terminationReason, ...
    'VariableNames', ["Step", "Phase", "CommandedWaypoint", "CommandedError_m", ...
    "WaypointScored", "PositionError_m", "DwellStepsScored", "NextWaypoint", ...
    "NextDwellSteps", "WaypointCompleted", "CompletedWaypoints", "Reward", ...
    "IsDone", "TerminationReason"]);
end

function trace = appendRow(trace, row)
if isempty(trace)
    trace = row;
else
    trace = [trace; row];
end
end

function saveSequence(trace, fileStem, plotTitle, outputDirectory, config)
writetable(trace, fullfile(outputDirectory, fileStem + "_trace.csv"));
fig = figure("Visible", "off", "Color", "white", "Position", [100 100 900 740]);
closeFigure = onCleanup(@() close(fig));
layout = tiledlayout(fig, 4, 1, "TileSpacing", "compact", "Padding", "compact");
title(layout, plotTitle, "FontWeight", "bold");
xlabel(layout, "Simulation step");

errorAxes = nexttile(layout);
scoredError = plot(errorAxes, trace.Step, 100 * trace.PositionError_m, "LineWidth", 1.5);
hold(errorAxes, "on");
tolerance = yline(errorAxes, 100 * config.positionTolerance, "--");
if any(trace.CommandedWaypoint ~= trace.WaypointScored)
    commandedError = plot(errorAxes, trace.Step, 100 * trace.CommandedError_m, ":", "LineWidth", 1.4);
    legend(errorAxes, [scoredError, commandedError, tolerance], ...
        ["Active target", "Commanded target", "Tolerance"], "Location", "northoutside", ...
        "Orientation", "horizontal");
end
ylabel(errorAxes, "Error (cm)");

stairsSteps = [trace.Step; trace.Step(end) + 1];
dwellAxes = nexttile(layout);
yyaxis(dwellAxes, "left");
stairs(dwellAxes, stairsSteps, [trace.DwellStepsScored; trace.DwellStepsScored(end)], "LineWidth", 1.5);
ylabel(dwellAxes, "Dwell steps");
ylim(dwellAxes, [-0.5, config.requiredDwellSteps + 0.5]);
yyaxis(dwellAxes, "right");
stairs(dwellAxes, stairsSteps, [trace.NextWaypoint; trace.NextWaypoint(end)], "LineWidth", 1.3);
ylabel(dwellAxes, "Active after step");
ylim(dwellAxes, [0.5, config.numWaypoints + 0.5]);
yticks(dwellAxes, 1:config.numWaypoints);

rewardAxes = nexttile(layout);
stem(rewardAxes, trace.Step, trace.Reward, ".", "LineWidth", 1.3);
ylabel(rewardAxes, "Reward");

doneAxes = nexttile(layout);
yyaxis(doneAxes, "left");
stairs(doneAxes, stairsSteps, double([trace.IsDone; trace.IsDone(end)]), "LineWidth", 1.5);
ylabel(doneAxes, "Done");
ylim(doneAxes, [-0.1, 1.1]);
yticks(doneAxes, [0, 1]);
yyaxis(doneAxes, "right");
stairs(doneAxes, stairsSteps, [trace.CompletedWaypoints; trace.CompletedWaypoints(end)], "LineWidth", 1.3);
ylabel(doneAxes, "Holds complete");
ylim(doneAxes, [-0.2, config.numWaypoints + 0.2]);
yticks(doneAxes, 0:config.numWaypoints);
axesList = [errorAxes, dwellAxes, rewardAxes, doneAxes];
linkaxes(axesList, "x");
xlim(doneAxes, [1, height(trace) + 1]);
for ax = axesList
    grid(ax, "on");
end
exportgraphics(fig, fullfile(outputDirectory, fileStem + ".png"), "Resolution", 140);
end
