function agent = createGoalSAC(config,settings)
%CREATEGOALSAC Native MATLAB SAC with two-scale error features.
obsInfo = rlNumericSpec([19 1],Name="PandaRawObservation");
actInfo = rlNumericSpec([7 1],LowerLimit=-ones(7,1),UpperLimit=ones(7,1), ...
    Name="PandaNormalizedIncrement");
mid = mean(config.jointLimits,2);
halfRange = diff(config.jointLimits,1,2)/2;
indexMask = double(settings.Variant=="S");
features = @(x) goalFeatures(x,mid,halfRange,settings.CoarseScale_m, ...
    settings.FineScale_m,indexMask,settings.HandFeature);
n = settings.HiddenUnits;

actorNet = dlnetwork;
actorNet = addLayers(actorNet,[
    featureInputLayer(19,Name="observation")
    functionLayer(features,Name="features")
    fullyConnectedLayer(n,Name="actor_fc1")
    reluLayer(Name="actor_relu1")
    fullyConnectedLayer(n,Name="actor_fc2")
    reluLayer(Name="actor_common")]);
actorNet = addLayers(actorNet, ...
    fullyConnectedLayer(7,WeightsInitializer="narrow-normal",Name="action_mean"));
actorNet = addLayers(actorNet,[
    fullyConnectedLayer(7,Name="action_std_fc")
    softplusLayer(Name="action_std")]);
actorNet = connectLayers(actorNet,"actor_common","action_mean");
actorNet = connectLayers(actorNet,"actor_common","action_std_fc");
actor = rlContinuousGaussianActor(actorNet,obsInfo,actInfo, ...
    ObservationInputNames="observation",ActionMeanOutputNames="action_mean", ...
    ActionStandardDeviationOutputNames="action_std",UseDevice="cpu");

critics = [makeCritic(obsInfo,actInfo,features,n), ...
    makeCritic(obsInfo,actInfo,features,n)];

opts = rlSACAgentOptions;
opts.SampleTime = config.sampleTime;
opts.DiscountFactor = settings.Discount;
opts.MiniBatchSize = settings.BatchSize;
opts.ExperienceBufferLength = settings.ReplayCapacity;
opts.NumWarmStartSteps = settings.BatchSize;
opts.TargetSmoothFactor = settings.TargetSmoothing;
opts.ResetExperienceBufferBeforeTraining = false;
opts.ActorOptimizerOptions = rlOptimizerOptions( ...
    LearnRate=settings.ActorRate,GradientThreshold=5);
criticOpt = rlOptimizerOptions(LearnRate=settings.CriticRate,GradientThreshold=5);
opts.CriticOptimizerOptions = [criticOpt criticOpt];
opts.EntropyWeightOptions.EntropyWeight = settings.InitialEntropyWeight;
opts.EntropyWeightOptions.LearnRate = settings.EntropyRate;
opts.EntropyWeightOptions.TargetEntropy = settings.TargetEntropy;
opts.InfoToSave.Optimizer = true;
opts.InfoToSave.Target = true;
opts.InfoToSave.PolicyState = true;
opts.InfoToSave.ExperienceBuffer = false;   % replay is rebuilt from episodes
agent = rlSACAgent(actor,critics,opts);
end

function critic = makeCritic(obsInfo,actInfo,features,n)
net = dlnetwork;
net = addLayers(net,[
    featureInputLayer(19,Name="observation")
    functionLayer(features,Name="features")]);
net = addLayers(net,featureInputLayer(7,Name="action"));
net = addLayers(net,[
    concatenationLayer(1,2,Name="state_action")
    fullyConnectedLayer(n,Name="critic_fc1")
    reluLayer(Name="critic_relu1")
    fullyConnectedLayer(n,Name="critic_fc2")
    reluLayer(Name="critic_relu2")
    fullyConnectedLayer(1,Name="q_value")]);
net = connectLayers(net,"features","state_action/in1");
net = connectLayers(net,"action","state_action/in2");
critic = rlQValueFunction(net,obsInfo,actInfo, ...
    ObservationInputNames="observation",ActionInputNames="action",UseDevice="cpu");
end
