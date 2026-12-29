function results = validateContinuousCollision(outputDirectory)
%VALIDATECONTINUOUSCOLLISION Deterministic tests and evidence for CCD.
% No random search is required to demonstrate safe-endpoint/interior collision.
if nargin<1
    outputDirectory=fullfile(fileparts(mfilename('fullpath')),'progress2_results','continuous');
end
if ~isfolder(outputDirectory), mkdir(outputDirectory); end

% A real MATLAB collision-geometry fixture: a rotating sphere crosses a
% stationary sphere at alpha=0.5. Endpoints are clear; motion is 0.01 rad.
robot=rigidBodyTree('DataFormat','row');
rotor=rigidBody('rotor');
j=rigidBodyJoint('test_joint','revolute'); j.JointAxis=[0 0 1];
rotor.Joint=j;
T=eye(4); T(1,4)=1;
addCollision(rotor,collisionSphere(0.0005),T);
addBody(robot,rotor,robot.BaseName);
fixed=rigidBody('obstacle');
addCollision(fixed,collisionSphere(0.0005),T);
addBody(robot,fixed,robot.BaseName);
c=struct(); c.collisionRobot=robot; c.numJoints=1;
c.jointNames="test_joint"; c.jointLimits=[-pi pi];
c.armIndices=1; c.fingerIndices=[]; c.homeJointPositions=0;
c.fingerPosition=0; c.skippedBodyPairs={robot.BaseName,'rotor';robot.BaseName,'obstacle'};
c.ccdClearanceMargin=1e-4; c.ccdMaxDepth=24; c.ccdMaxQueries=4096;
c.motionModel=pandaMotionModel(c);
q0=-0.005; q1=0.005;
assert(pandaSafety(q0,c) && pandaSafety(q1,c),'Fixture endpoints must both be safe.');
assert(~pandaSafety(0,c),'Fixture midpoint must collide.');
[safe,reason,diag]=pandaContinuousSafety(q0,q1,c);
assert(~safe && reason=="Self-collision" && diag.failureAlpha==0.5);
fprintf('PASS: both endpoints safe; real collision at alpha %.2f; movement rejected.\n',diag.failureAlpha);

% A close but safe motion that needs subdivisions. The callback models a
% constant separation exactly, and the deliberately loose speed bound
% forces multiple certificates (tests the algorithm rather than the robot).
[ok,~,sub]=certifyMotionIntervals(@constantClearance,0.01,1e-4,24,4096);
assert(ok && sub.coveredFraction==1 && sub.certifiedIntervals>1);
[ok,reason,budget]=certifyMotionIntervals(@constantClearance,0.01,1e-4,0,4096);
assert(~ok && reason=="Uncertified motion");
fprintf('PASS: adaptive subdivision covers the entire interval; insufficient budget rejects motion.\n');

% Panda integration: actual environment step accepts only certified paths.
config=pandaConfig();
q=config.taskStartArm;
[~,state]=pandaReset(config);
state=pandaInitialState(q,state.waypoints,config);
act=zeros(config.numJoints,1); act(1)=1;
[~,~,done,after]=pandaStep(act,state,config);
assert(~done && after.motionCertificate.coveredFraction==1 && ...
    after.motionCertificate.minimumCertifiedClearance>config.ccdClearanceMargin && ...
    abs(after.q(1)-q(1)-config.maxJointIncrement)<1e-12, ...
    'Panda nominal motion did not pass continuous certification.');
assert(after.motionCertificate.queries>=3);
fprintf('PASS: Panda full movement certified; minimum lower clearance %.9f m.\n', ...
    after.motionCertificate.minimumCertifiedClearance);

% Force uncertainty to verify fail-closed behavior in the real pandaStep.
strict=config; strict.ccdClearanceMargin=10; strict.ccdMaxDepth=0;
[~,reward,done,afterReject]=pandaStep(act,state,strict);
assert(done && afterReject.terminationReason=="Uncertified motion" && ...
    isequal(afterReject.q,state.q) && ~any(afterReject.appliedJointIncrement));
expected=config.rewardFailure-config.rewardTimePenalty- ...
    (config.rewardActionWeight+config.rewardActionChangeWeight)*mean(act.^2);
assert(abs(reward-expected)<1e-9);
fprintf('PASS: uncertified Panda motion rejected; no joint movement; penalty and termination verified.\n');

names=["Safe endpoints, colliding middle (geometry fixture)";"Adaptive subdivision"; ...
    "Insufficient depth rejects";"Panda accepted movement";"Panda uncertified movement rejected"];
diagnostics=[diag;sub;budget;after.motionCertificate;afterReject.motionCertificate];
results=table(names,true(5,1),[diagnostics.queries]',[diagnostics.certifiedIntervals]', ...
    [diagnostics.coveredFraction]',[diagnostics.minimumCertifiedClearance]', ...
    [diagnostics.failureAlpha]','VariableNames',{'Test','Passed','Queries','CertifiedIntervals', ...
    'CoveredFraction','MinimumCertifiedClearance_m','FailureAlpha'});
writetable(results,fullfile(outputDirectory,'continuous_collision_tests.csv'));
model=config.motionModel;
pairTable=table(model.names(model.pairs(:,1)),model.names(model.pairs(:,2)), ...
    'VariableNames',{'BodyA','BodyB'});
pairTable=[pairTable,array2table(model.pairRadius,'VariableNames',cellstr("Joint"+(1:config.numJoints)+"Radius_m"))];
writetable(pairTable,fullfile(outputDirectory,'pair_motion_bounds.csv'));
% Actual collision geometry clearance along the deterministic test motion.
alpha=linspace(0,1,101)'; separation=zeros(size(alpha));
for k=1:numel(alpha)
    [coll,D]=checkCollision(robot,q0+alpha(k)*(q1-q0), ...
        'SkippedSelfCollisions',c.skippedBodyPairs,'Exhaustive','on');
    if any(coll(:)), separation(k)=0; else, separation(k)=min(D(isfinite(D) & ~eye(size(D)))); end
end
writetable(table(alpha,separation),fullfile(outputDirectory,'fixture_clearance.csv'));
f=figure('Name','Continuous collision validation','Color','w');
plot(alpha,separation*1000,'LineWidth',1.5); hold on; xline(0.5,'--r','Detected collision');
xlabel('Fraction of motion'); ylabel('Separation (mm; 0 = collision)');
title('Collision between two safe endpoints (geometry fixture)'); grid on;
exportgraphics(f,fullfile(outputDirectory,'continuous_collision_fixture.png'),'Resolution',180);
disp(results); disp('CONTINUOUS COLLISION VALIDATION PASSED');
end

function [ok,reason,d]=constantClearance(~)
ok=true; reason=""; d=0.002;
end
