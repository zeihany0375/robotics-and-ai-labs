function [config,settings] = goalSetup(variant,options)
%GOALSETUP Verify the protected environment and build one training variant.
%   variant "S": the reward shared with TD3 (protected pandaReward, dense_potential_v1).
%   variant "L": learner reward where each completed waypoint ends the leg.
%   variant "M": one decision held for 4 protected steps, progress reward and a
%   hand-position network feature.
arguments
    variant (1,1) string {mustBeMember(variant,["S","L","M"])}
    options.Seed (1,1) double = 3101
    options.MaxEpisodeSteps (1,1) double = 600
end
pilot = pandaPilotSettings("safe-hold-limit-projection");
config = pandaPilotSetup(pilot);              % checks all protected hashes
config.rewardVersion = "dense_potential_v1";  % default branch of pandaReward

settings = struct("Variant",variant,"AgentSeed",options.Seed, ...
    "ResetSeed",options.Seed+1,"HiddenUnits",256,"BatchSize",256, ...
    "ReplayCapacity",1e6,"WarmupSteps",10000,"ActorRate",1e-4, ...
    "CriticRate",3e-4,"Discount",0.99,"TargetSmoothing",0.005, ...
    "InitialEntropyWeight",0.1,"EntropyRate",3e-4,"TargetEntropy",-7, ...
    "UpdatesPerStep",1,"RelabelCopies",4,"EvalInterval",10000, ...
    "CoarseScale_m",0.5,"FineScale_m",0.02,"ActionRepeat",1,"HandFeature",false, ...
    "Targets","leg","FineRewardWeight",0);
if variant=="M"
    settings.ActionRepeat = 4;
    settings.HandFeature = true;
    settings.UpdatesPerStep = 0.5;      % two updates per decision
    settings.WarmupSteps = 5000;
    settings.InitialEntropyWeight = 0.05;
end
config.maxEpisodeSteps = options.MaxEpisodeSteps;
config.goalActionRepeat = settings.ActionRepeat;
config.goalFineReward = settings.FineRewardWeight;
end
