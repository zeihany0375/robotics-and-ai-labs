
clc;
close all;

config = pandaConfig();

folder = fullfile(pwd, 'progress2_results', 'validation');
T = readtable(fullfile(folder, 'reset_validation.csv'));

assert(height(T) == 20, 'Expected 20 reset cases.');

% Collect all 20 starting joint configurations
startQ = zeros(20, 7);
for j = 1:7
    startQ(:,j) = T.(sprintf('StartQ%d_rad',j));
end

% Convert starting joint configurations to XYZ using FK
startXYZ = zeros(20,3);
for i = 1:20
    startXYZ(i,:) = pandaPosition(startQ(i,:)',config)';
end

% Collect 80 waypoint coordinates
waypointXYZ = zeros(80,3);
waypointQ = zeros(80,7);

for w = 1:4
    rows = (w-1)*20 + (1:20);

    for axis = 1:3
        names = {'X','Y','Z'};
        waypointXYZ(rows,axis) = ...
            T.(sprintf('W%d_%s_m',w,names{axis}));
    end

    for j = 1:7
        waypointQ(rows,j) = ...
            T.(sprintf('W%d_Q%d_rad',w,j));
    end
end

% Validate stored safety flags
assert(all(T.StartSafe == 1));
assert(all(T.AllWaypointWitnessesSafe == 1));
assert(all(T.MinimumSeparation_m >= 0.04 - 1e-9));

% Check sampling ranges against nominal joint angles
nominalQ = config.taskStartArm(:)';

startDeviation = abs(startQ - nominalQ);
waypointDeviation = abs(waypointQ - nominalQ);

startLimit = deg2rad(5);
waypointLimit = deg2rad(10);

assert(all(startDeviation(:) <= startLimit + 1e-9));
assert(all(waypointDeviation(:) <= waypointLimit + 1e-9));

% ============================================
% FIGURE 1: 3D Reset Distribution
% ============================================
f1 = figure('Color','w','Position',[100 100 1100 750]);

scatter3(startXYZ(:,1), startXYZ(:,2), startXYZ(:,3), ...
    85, 'b', 'filled');
hold on;

scatter3(waypointXYZ(:,1), waypointXYZ(:,2), ...
    waypointXYZ(:,3), 35, 'r', 'filled');

xlabel('X (m)');
ylabel('Y (m)');
zlabel('Z (m)');
title('20 Randomized Resets: Start and Waypoint Positions');

legend('20 starting positions', '80 waypoint positions', ...
    'Location','best');

grid on;
daspect([1 1 1]);
view(35,25);

exportgraphics(f1, ...
    fullfile(folder,'reset_distribution_3d.png'), ...
    'Resolution',300);

% ============================================
% FIGURE 2: Safety and Sampling Validation
% ============================================
f2 = figure('Color','w','Position',[100 100 1100 650]);

subplot(2,1,1);

bar(T.Case, ...
    [double(T.StartSafe), double(T.AllWaypointWitnessesSafe)], ...
    'grouped');

xlabel('Reset Case');
ylabel('Safety Check');
title('Safety Validation for 20 Randomized Resets');
legend('Safe start','Safe waypoint witnesses', ...
    'Location','best');
ylim([0 1.2]);
yticks([0 1]);
grid on;

subplot(2,1,2);

bar(T.Case, 100*T.MinimumSeparation_m);
hold on;
yline(4,'r--','Minimum 4 cm','LineWidth',1.5);

xlabel('Reset Case');
ylabel('Minimum Separation (cm)');
title('Minimum Cartesian Separation per Reset');
grid on;

exportgraphics(f2, ...
    fullfile(folder,'reset_safety_validation.png'), ...
    'Resolution',300);

% ============================================
% PRINT SUMMARY
% ============================================
fprintf('\n===== RESET VALIDATION SUMMARY =====\n');
fprintf('Total resets: %d\n',height(T));
fprintf('Safe starts: %d/20\n',sum(T.StartSafe));
fprintf('Safe waypoint witnesses: %d/20\n', ...
    sum(T.AllWaypointWitnessesSafe));
fprintf('Maximum start deviation: %.3f deg\n', ...
    rad2deg(max(startDeviation(:))));
fprintf('Maximum waypoint deviation: %.3f deg\n', ...
    rad2deg(max(waypointDeviation(:))));
fprintf('Minimum recorded separation: %.3f cm\n', ...
    100*min(T.MinimumSeparation_m));

disp('Reset validation figures saved successfully.');
