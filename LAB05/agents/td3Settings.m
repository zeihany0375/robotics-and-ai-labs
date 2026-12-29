function settings = td3Settings(mode)
%TD3SETTINGS Initial engineering choices, not a prescribed training budget.
if nargin < 1, mode = "training"; end
settings.mode = string(mode);
assert(any(settings.mode == ["training", "smoke"]));
settings.seed = 3101;
settings.hiddenUnits = 128;
settings.actorLearnRate = 1e-4;
settings.criticLearnRate = 3e-4;
settings.discountFactor = 0.99;
settings.miniBatchSize = 128;
settings.warmStartSteps = 512;
settings.bufferLength = 1e5;
settings.explorationStd = 0.10;
settings.explorationMinStd = 0.02;
settings.explorationDecayRate = 1e-5;
settings.targetNoiseStd = 0.05;
settings.targetNoiseClip = 0.5;
settings.targetSmoothFactor = 0.01;
settings.policyUpdateFrequency = 2;
settings.positionErrorScale_m = 0.02;
settings.actorOutputScale = 0.25;
settings.useDevice = "cpu";
if settings.mode == "smoke"
    settings.miniBatchSize = 16;
    settings.warmStartSteps = 16;
    settings.bufferLength = 1000;
    settings.maxEpisodes = 3;
    settings.maxStepsPerEpisode = 40;
end
end
