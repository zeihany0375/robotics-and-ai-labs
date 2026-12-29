
%% Franka Panda - Progress 2 Validation Animation
% Manually constructed validation sequence, not a trained RL policy.
clearvars; clc; close all;
config = pandaConfig();
numWaypoints = config.numWaypoints;
numJoints = config.numJoints;

%% 1. Recreate validation waypoints
qTargets = repmat(config.taskStartArm,1,numWaypoints);
qTargets(1:2,:) = qTargets(1:2,:) + ...
    deg2rad([-9 9 -9 9; -7 -7 7 7]);
waypoints = zeros(numWaypoints,3);

for i = 1:numWaypoints
    assert(pandaSafety(qTargets(:,i),config),"Unsafe waypoint.");
    qFull = config.homeJointPositions;
    qFull(config.armIndices) = qTargets(:,i);
    qFull(config.fingerIndices) = config.fingerPosition;
    T = getTransform(config.collisionRobot,qFull,config.endEffector);
    waypoints(i,:) = T(1:3,4)';
end

%% 2. Initialize validation state
qStart = config.taskStartArm;
qFull = config.homeJointPositions;
qFull(config.armIndices) = qStart;
qFull(config.fingerIndices) = config.fingerPosition;
T = getTransform(config.collisionRobot,qFull,config.endEffector);

state.q = qStart;
state.waypoints = waypoints;
state.waypointIndex = 1;
state.dwellSteps = 0;
state.stepCount = 0;
state.previousAction = zeros(numJoints,1);
state.currentPosition = T(1:3,4);
state.evaluatedWaypointIndex = 1;
state.distanceToWaypoint = norm(waypoints(1,:)' - state.currentPosition);
state.completedWaypoints = 0;
state.waypointCompleted = false;
state.isSuccess = false;
state.failureReason = "";
state.terminationReason = "";
state.attemptedJointIncrement = zeros(numJoints,1);
state.appliedJointIncrement = zeros(numJoints,1);

%% 3. Initialize recording arrays
jointHistory = state.q';
indexHistory = state.waypointIndex;
dwellHistory = state.dwellSteps;
completedHistory = state.completedWaypoints;
rewardHistory = 0;
doneHistory = false;
phaseHistory = "Initial pose";

%% 4. Record the validation sequence
% Visit W3 first, then complete W1, W2, W3, W4.
visitOrder = [3 1 2 3 4];

for phase = 1:numel(visitOrder)
    targetNumber = visitOrder(phase);
    qGoal = qTargets(:,targetNumber);
    deltaQ = qGoal - state.q;
    steps = ceil(max(abs(deltaQ)./config.maxJointIncrement));

    if steps > 0
        action = deltaQ./(steps*config.maxJointIncrement);
        for k = 1:steps
            [~,reward,done,state] = pandaStep(action,state,config);
            assert(~done && ~state.waypointCompleted, ...
                "Unexpected termination or waypoint completion.");
            jointHistory(end+1,:) = state.q';
            indexHistory(end+1) = state.waypointIndex;
            dwellHistory(end+1) = state.dwellSteps;
            completedHistory(end+1) = state.completedWaypoints;
            rewardHistory(end+1) = reward;
            doneHistory(end+1) = done;
            phaseHistory(end+1) = "Moving to W"+targetNumber;
        end
    end

    qFull = config.homeJointPositions;
    qFull(config.armIndices) = state.q;
    qFull(config.fingerIndices) = config.fingerPosition;
    T = getTransform(config.collisionRobot,qFull,config.endEffector);
    assert(norm(T(1:3,4)-waypoints(targetNumber,:)')<1e-10, ...
        "Validation target not reached.");

    if phase == 1
        % W3 is visited while W1 is active: no credit.
        for k = 1:config.requiredDwellSteps
            [~,reward,done,state] = pandaStep(zeros(numJoints,1),state,config);
            assert(~done && state.waypointIndex==1 && ...
                state.completedWaypoints==0,"Out-of-order visit was counted.");
            jointHistory(end+1,:) = state.q';
            indexHistory(end+1) = state.waypointIndex;
            dwellHistory(end+1) = state.dwellSteps;
            completedHistory(end+1) = state.completedWaypoints;
            rewardHistory(end+1) = reward;
            doneHistory(end+1) = done;
            phaseHistory(end+1) = "Out-of-order visit to W3";
        end
    else
        % Count dwell already accumulated during the approach.
        while state.completedWaypoints < targetNumber
            [~,reward,done,state] = pandaStep(zeros(numJoints,1),state,config);
            assert(~done || (targetNumber==numWaypoints && state.isSuccess), ...
                "Unexpected episode termination.");
            jointHistory(end+1,:) = state.q';
            indexHistory(end+1) = state.waypointIndex;
            dwellHistory(end+1) = state.dwellSteps;
            completedHistory(end+1) = state.completedWaypoints;
            rewardHistory(end+1) = reward;
            doneHistory(end+1) = done;
            phaseHistory(end+1) = "Holding W"+targetNumber;
        end
    end
end

%% 5. Verify sequence
fprintf("\n===== VALIDATION SEQUENCE =====\n");
fprintf("Total steps: %d\n",state.stepCount);
fprintf("Completed waypoints: %d/%d\n",state.completedWaypoints,numWaypoints);
fprintf("Final reward: %.3f\n",rewardHistory(end));
fprintf("Success: %d\n",state.isSuccess);

assert(state.isSuccess && state.completedWaypoints==4,"Validation failed.");
assert(state.stepCount==161,"Expected 161 simulation steps.");
assert(size(jointHistory,1)==state.stepCount+1,"Joint history mismatch.");
fprintf("PASS: Sequence matches the 161-step validation.\n");

%% 6. Create 3D animation and dashboard
fig = figure('Color','w','Position',[100 100 1350 800], ...
    'Name','Franka Panda - Progress 2 Validation','NumberTitle','off');
ax = axes('Parent',fig,'Position',[0.04 0.12 0.64 0.80]);

panel = uipanel('Parent',fig,'Title','LIVE ENVIRONMENT STATUS', ...
    'FontSize',14,'FontWeight','bold','Units','normalized', ...
    'Position',[0.71 0.10 0.27 0.83], ...
    'BackgroundColor',[0.97 0.97 0.97]);

makeLabel = @(y,txt) uicontrol('Parent',panel,'Style','text', ...
    'String',txt,'Units','normalized','Position',[0.07 y 0.86 0.045], ...
    'FontSize',11,'HorizontalAlignment','left', ...
    'BackgroundColor',[0.97 0.97 0.97]);

makeValue = @(y) uicontrol('Parent',panel,'Style','text', ...
    'String','-','Units','normalized','Position',[0.07 y 0.86 0.065], ...
    'FontSize',17,'FontWeight','bold','HorizontalAlignment','left', ...
    'BackgroundColor',[0.97 0.97 0.97]);

makeLabel(0.90,'SIMULATION STEP');     stepText = makeValue(0.83);
makeLabel(0.74,'ACTIVE WAYPOINT');     targetText = makeValue(0.67);
makeLabel(0.58,'DWELL PROGRESS');      dwellText = makeValue(0.51);
makeLabel(0.42,'COMPLETED WAYPOINTS'); completedText = makeValue(0.35);
makeLabel(0.26,'CURRENT REWARD');      rewardText = makeValue(0.19);

statusText = uicontrol('Parent',panel,'Style','text','String','READY', ...
    'Units','normalized','Position',[0.07 0.07 0.86 0.065], ...
    'FontSize',13,'FontWeight','bold', ...
    'ForegroundColor',[0.1 0.3 0.7], ...
    'BackgroundColor',[0.97 0.97 0.97]);

%% 7. Animate recorded configurations
playbackDelay = 0.10;
totalFrames = size(jointHistory,1);

for frame = 1:totalFrames
    if ~isgraphics(fig), break; end
    simulationStep = frame-1;
    q = jointHistory(frame,:)';
    qFull = config.homeJointPositions;
    qFull(config.armIndices) = q;
    qFull(config.fingerIndices) = config.fingerPosition;

    show(config.collisionRobot,qFull,'Parent',ax, ...
        'PreservePlot',false,'Frames','off');
    hold(ax,'on');

    for w = 1:numWaypoints
        if w <= completedHistory(frame)
            markerColor = [0 0.65 0];       % Completed: green
        elseif w == indexHistory(frame)
            markerColor = [1 0.5 0];        % Active: orange
        else
            markerColor = [1 0 0];          % Pending: red
        end
        scatter3(ax,waypoints(w,1),waypoints(w,2),waypoints(w,3), ...
            190,markerColor,'filled','MarkerEdgeColor','k');
        text(ax,waypoints(w,1)+0.025,waypoints(w,2), ...
            waypoints(w,3)+0.025,sprintf('W%d',w), ...
            'FontSize',12,'FontWeight','bold');
    end

    T = getTransform(config.collisionRobot,qFull,config.endEffector);
    p = T(1:3,4);
    scatter3(ax,p(1),p(2),p(3),70,'b','filled');

    set(stepText,'String',sprintf('%d / %d',simulationStep,state.stepCount));
    set(targetText,'String',sprintf('Waypoint %d',indexHistory(frame)));
    set(dwellText,'String',sprintf('%d / %d steps', ...
        dwellHistory(frame),config.requiredDwellSteps));
    set(completedText,'String',sprintf('%d / %d', ...
        completedHistory(frame),numWaypoints));
    set(rewardText,'String',sprintf('%+.3f',rewardHistory(frame)));

    if doneHistory(frame) && completedHistory(frame)==numWaypoints
        status = 'SUCCESS'; statusColor = [0 0.55 0];
    elseif phaseHistory(frame)=="Out-of-order visit to W3"
        status = 'OUT-OF-ORDER VISIT'; statusColor = [0.85 0.3 0];
    elseif contains(phaseHistory(frame),"Holding")
        status = 'HOLDING TARGET'; statusColor = [0.85 0.5 0];
    elseif contains(phaseHistory(frame),"Moving")
        status = 'MOVING'; statusColor = [0.1 0.3 0.7];
    else
        status = 'READY'; statusColor = [0.1 0.3 0.7];
    end
    set(statusText,'String',status,'ForegroundColor',statusColor);

    title(ax,{'Franka Panda - Ordered Waypoint Validation', ...
        char(phaseHistory(frame))},'FontSize',12);
    xlabel(ax,'X (m)'); ylabel(ax,'Y (m)'); zlabel(ax,'Z (m)');
    xlim(ax,[-0.5 0.65]); ylim(ax,[-0.55 0.55]); zlim(ax,[0 1.1]);
    axis(ax,'equal'); grid(ax,'on'); view(ax,110,20);
    hold(ax,'off');
    drawnow;
    pause(playbackDelay);
end

%% 8. Print results
fprintf("\n===== ANIMATION FINISHED =====\n");
fprintf("Simulation steps: %d\n",state.stepCount);
fprintf("Completed waypoints: %d/%d\n",state.completedWaypoints,numWaypoints);
if state.isSuccess
    fprintf("SUCCESS: All four waypoints completed.\n");
end
