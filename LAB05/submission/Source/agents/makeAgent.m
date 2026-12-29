function a=makeAgent(id,s,c)
rng(c.init,'twister');
if id=="TD3"
 a=createLabTD3(s,c,td3Settings);
else
 assert(id=="SAC");
 t=struct('Variant',"M",'CoarseScale_m',.5,'FineScale_m',.02,'HandFeature',true,'HiddenUnits',256,'Discount',.99,'BatchSize',256,'ReplayCapacity',1e6,'TargetSmoothing',.005,'ActorRate',3e-4,'CriticRate',.001,'InitialEntropyWeight',.05,'EntropyRate',.0003,'TargetEntropy',-7);
 a=createLabSAC(s,c,t);
end
a.AgentOptions.NumWarmStartSteps=c.warm;
a.AgentOptions.InfoToSave.PolicyState=true;
assert(a.ExperienceBuffer.Length==0);
end
