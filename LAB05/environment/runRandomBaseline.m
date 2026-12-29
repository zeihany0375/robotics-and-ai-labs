function [cases, summary] = runRandomBaseline(outputDirectory, config)
%RUNRANDOMBASELINE Evaluate uniform random actions on 30 seeded cases.

if nargin < 1
    outputDirectory = fullfile(fileparts(mfilename("fullpath")), "progress2_results", "baseline");
end
if nargin < 2
    config = pandaConfig();
end
if ~isfolder(outputDirectory)
    mkdir(outputDirectory);
end

numCases = 30;
resetSeed = 2210;
actionSeed = 2211;
previousRng = rng;
restoreRng = onCleanup(@() rng(previousRng));
rng(resetSeed, "twister");
env = makePandaEnv(config);
rng(resetSeed, "twister");
actionStream = RandStream("mt19937ar", "Seed", actionSeed);

successes = false(numCases, 1);
returns = zeros(numCases, 1);
waypointsCompleted = zeros(numCases, 1);
stepCounts = zeros(numCases, 1);
reasons = strings(numCases, 1);
elapsed = zeros(numCases, 1);
for i = 1:numCases
    reset(env);
    episodeTimer = tic;
    for j = 1:config.maxEpisodeSteps
        action = config.actionLowerLimit + rand(actionStream, config.numActions, 1) .* ...
            (config.actionUpperLimit - config.actionLowerLimit);
        [~, reward, done, info] = step(env, action);
        returns(i) = returns(i) + reward;
        if done
            break
        end
    end
    elapsed(i) = toc(episodeTimer);
    assert(done && info.stepCount == j, "Episode did not terminate as expected.");
    successes(i) = info.isSuccess;
    waypointsCompleted(i) = info.completedWaypoints;
    stepCounts(i) = info.stepCount;
    reasons(i) = info.terminationReason;
end

cases = table((1:numCases)', successes, returns, waypointsCompleted, stepCounts, ...
    stepCounts * config.sampleTime, elapsed, reasons, ...
    'VariableNames', ["Case", "Success", "Return", "WaypointsCompleted", "Steps", ...
    "SimulatedTime_s", "WallTime_s", "TerminationReason"]);
summary = table(numCases, resetSeed, actionSeed, sum(successes), mean(successes), ...
    mean(returns), std(returns), min(returns), max(returns), mean(waypointsCompleted), ...
    sum(reasons == "Joint limit violation"), sum(reasons == "Self-collision"), ...
    sum(reasons == "Uncertified motion"), sum(reasons == "Timeout"), sum(elapsed), ...
    'VariableNames', ["Cases", "ResetSeed", "ActionSeed", "Successes", "SuccessRate", ...
    "MeanReturn", "StdReturn", "MinReturn", "MaxReturn", "MeanWaypointsCompleted", ...
    "JointLimitTerminations", "SelfCollisionTerminations", "UncertifiedMotionTerminations", "Timeouts", "TotalWallTime_s"]);

writetable(cases, fullfile(outputDirectory, "random_baseline_cases.csv"));
writetable(summary, fullfile(outputDirectory, "random_baseline_summary.csv"));
% Regenerate baseline plots for this exact implementation.
f = figure('Name','Random policy returns','Color','w');
bar(1:numCases,returns); hold on; yline(mean(returns),'--');
xlabel('Episode'); ylabel('Return'); title('Random policy returns'); grid on;
exportgraphics(f,fullfile(outputDirectory,'baseline_returns.png'),'Resolution',160);
f = figure('Name','Random policy terminations','Color','w');
categories = ["Success","Joint limit violation","Self-collision","Uncertified motion","Timeout"];
counts = arrayfun(@(k) sum(reasons==categories(k)),1:numel(categories));
bar(counts); xticks(1:numel(categories)); xticklabels(categories); xtickangle(25);
ylabel('Episodes'); title('Random policy terminations'); grid on;
exportgraphics(f,fullfile(outputDirectory,'baseline_terminations.png'),'Resolution',160);
f = figure('Name','Random policy episode lengths','Color','w');
bar(1:numCases,stepCounts); xlabel('Episode'); ylabel('Steps'); title('Episode lengths'); grid on;
exportgraphics(f,fullfile(outputDirectory,'baseline_episode_lengths.png'),'Resolution',160);

fprintf("Random baseline: %d/%d successful, return %.3f +/- %.3f.\n", ...
    sum(successes), numCases, mean(returns), std(returns));
end
