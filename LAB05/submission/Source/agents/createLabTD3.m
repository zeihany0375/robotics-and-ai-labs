function [agent, metadata] = createLabTD3(specs, config, settings)
%CREATEPANDATD3 Deterministic actor and two independently initialized critics.
observationInfo = specs.obs;
actionInfo = specs.act;
assert(isequal(observationInfo.Dimension, [19, 1]));
assert(isequal(actionInfo.Dimension, [7, 1]));

% Fixed, shared scaling inside each network; environment observations stay raw.
mid = mean(config.jointLimits, 2);
halfRange = diff(config.jointLimits, 1, 2) / 2;
scale = [1 ./ halfRange; ones(3, 1) / settings.positionErrorScale_m; ones(9, 1)];
offset = [-mid ./ halfRange; zeros(12, 1)];
actorNet = dlnetwork([
    featureInputLayer(19, Normalization="none", Name="observation")
    scalingLayer(Scale=scale, Bias=offset, Name="observation_scale")
    fullyConnectedLayer(settings.hiddenUnits, Name="actor_fc1")
    reluLayer(Name="actor_relu1")
    fullyConnectedLayer(settings.hiddenUnits, Name="actor_fc2")
    reluLayer(Name="actor_relu2")
    fullyConnectedLayer(7, WeightsInitializer="narrow-normal", Name="actor_output")
    tanhLayer(Name="bounded_action")
    scalingLayer(Scale=settings.actorOutputScale, Name="policy_action_scale")
]);
actor = rlContinuousDeterministicActor(actorNet, observationInfo, actionInfo, ...
    ObservationInputNames="observation", UseDevice=settings.useDevice);
critic1 = makeCritic(observationInfo, actionInfo, settings, scale, offset);
critic2 = makeCritic(observationInfo, actionInfo, settings, scale, offset);

options = rlTD3AgentOptions;
options.SampleTime = config.sampleTime;
options.DiscountFactor = settings.discountFactor;
options.MiniBatchSize = settings.miniBatchSize;
options.NumWarmStartSteps = settings.warmStartSteps;
options.ExperienceBufferLength = settings.bufferLength;
options.LearningFrequency = 1;
options.NumEpoch = 1;
options.MaxMiniBatchPerEpoch = 1;
options.PolicyUpdateFrequency = settings.policyUpdateFrequency;
options.CriticUpdateFrequency = 1;
options.TargetUpdateFrequency = 1;
options.TargetSmoothFactor = settings.targetSmoothFactor;
options.ResetExperienceBufferBeforeTraining = false;
options.ActorOptimizerOptions = rlOptimizerOptions( ...
    LearnRate=settings.actorLearnRate, GradientThreshold=5);
criticOptimizer = rlOptimizerOptions( ...
    LearnRate=settings.criticLearnRate, GradientThreshold=5);
options.CriticOptimizerOptions = [criticOptimizer, criticOptimizer];
options.ExplorationModel.StandardDeviation = settings.explorationStd;
options.ExplorationModel.StandardDeviationMin = settings.explorationMinStd;
options.ExplorationModel.StandardDeviationDecayRate = settings.explorationDecayRate;
options.TargetPolicySmoothModel.StandardDeviationMin = settings.targetNoiseStd;
options.TargetPolicySmoothModel.StandardDeviation = settings.targetNoiseStd;
options.TargetPolicySmoothModel.LowerLimit = -settings.targetNoiseClip;
options.TargetPolicySmoothModel.UpperLimit = settings.targetNoiseClip;
options.InfoToSave.Optimizer = true;
options.InfoToSave.Target = true;
options.InfoToSave.ExperienceBuffer = true;
agent = rlTD3Agent(actor, [critic1, critic2], options);
metadata.settings = settings;
metadata.observationScale = scale;
metadata.observationOffset = offset;
metadata.matlabVersion = version;
metadata.toolboxes = ver;
metadata.createdAt = char(datetime('now', Format='yyyy-MM-dd HH:mm:ss'));
end

function critic = makeCritic(observationInfo, actionInfo, settings, scale, offset)
net = dlnetwork;
net = addLayers(net, [
    featureInputLayer(19, Normalization="none", Name="observation")
    scalingLayer(Scale=scale, Bias=offset, Name="observation_scale")
]);
net = addLayers(net, featureInputLayer(7, Normalization="none", Name="action"));
net = addLayers(net, [
    concatenationLayer(1, 2, Name="state_action")
    fullyConnectedLayer(settings.hiddenUnits, Name="critic_fc1")
    reluLayer(Name="critic_relu1")
    fullyConnectedLayer(settings.hiddenUnits, Name="critic_fc2")
    reluLayer(Name="critic_relu2")
    fullyConnectedLayer(1, Name="q_value")
]);
net = connectLayers(net, "observation_scale", "state_action/in1");
net = connectLayers(net, "action", "state_action/in2");
critic = rlQValueFunction(net, observationInfo, actionInfo, ...
    ObservationInputNames="observation", ActionInputNames="action", ...
    UseDevice=settings.useDevice);
end

