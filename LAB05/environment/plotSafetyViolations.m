
clc;
close all;

config = pandaConfig();

folder = fullfile(pwd, 'progress2_results', 'validation');
T = readtable(fullfile(folder, 'safety_commands.csv'));

% Read the actual recorded joint configurations and actions
qColumns = compose("StartQ%d_rad", 1:7);
aColumns = compose("Action%d", 1:7);

figure('Color','w','Position',[100 100 1000 600]);

for k = 1:height(T)

    qStart = T{k, cellstr(qColumns)}';
    action = T{k, cellstr(aColumns)}';

    % Construct waypoint targets from the current robot position.
    % The target positions do not determine the safety failure.
    pStart = pandaPosition(qStart, config);

    targets = repmat(pStart', 4, 1);

    % Build an environment state using the existing helper.
    state = pandaInitialState(qStart, targets, config);

    % Execute recorded safety-violation action
    [~, reward, isDone, nextState] = ...
        pandaStep(action, state, config);

    fprintf('\nTest: %s\n', string(T.Check{k}));
    fprintf('Reward: %.3f\n', reward);
    fprintf('IsDone: %d\n', isDone);

    % Show the actual recorded result
    subplot(2,2,2*k-1);
    stem(1, reward, 'filled');
    title(string(T.Check{k}) + " - Reward");
    xlabel('Simulation Step');
    ylabel('Reward');
    xlim([0 2]);
    grid on;

    subplot(2,2,2*k);
    stem(1, double(isDone), 'filled');
    title(string(T.Check{k}) + " - IsDone");
    xlabel('Simulation Step');
    ylabel('IsDone');
    xlim([0 2]);
    ylim([0 1.2]);
    grid on;

    assert(isDone, ...
        "Safety test did not terminate as expected.");
end

sgtitle('Safety Violation Tests - Reward and IsDone');

exportgraphics(gcf, ...
    fullfile(folder, 'safety_violation.png'), ...
    'Resolution', 300);

disp('Safety violation figure saved successfully.');
