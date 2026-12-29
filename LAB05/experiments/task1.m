function task1(c)
for f=["pandaReset","pandaStep","pandaReward","pandaConfig","makeAgent","envSpecs","goalFeatures","policyAction"]
 disp(which(f,'-all'));assert(startsWith(which(f),pwd))
end
disp(version);disp([ver('rl'),ver('robotics'),ver('nnet'),ver('parallel')]);
s=envSpecs(c);disp(s.obs);disp(s.act);
B=load('cases/shared.mat');tab=table;
for id=["TD3","SAC"]
 a=makeAgent(id,s,c);disp(a);disp(a.AgentOptions);disp(getActor(a));disp(getCritic(a));disp(a.AgentOptions.InfoToSave);
 [w,t]=params(a);disp(t);counts=[];
 for i=0:2
  counts=[counts sum(t.Elements(t.Network==i & t.Type=="Weights")) sum(t.Elements(t.Network==i & t.Type=="Bias"))];
 end
 if id=="TD3"
  disp(a.AgentOptions.ExplorationModel);kind="Deterministic";ex="Gaussian SD 0.10 to 0.02, clipped";features=19;expected=[19975 20097];
 else
  disp(a.AgentOptions.EntropyWeightOptions);kind="Gaussian";ex="Automatic entropy, initial 0.05, target -7";features=39;expected=[79630 78081];
  net=getModel(getActor(a)); g=getGreedyPolicy(a);z=getAction(g,{B.firstObs});
  assert(max(abs(double(z{1})-policyAction(net,B.firstObs)))<1e-5)
 end
 assert(isequal(counts(3:4),counts(5:6)) && isequal([sum(counts(1:2)),sum(counts(3:4))],expected));
 tab=[tab;table(id,kind,19,features,7,2,"Q(s,a)",counts(1),counts(2),expected(1),counts(3),counts(4),expected(2),2*expected(2),numel(w),"Off-policy",ex,VariableNames=["Agent","Actor","Raw","Features","Actions","Critics","Type","ActorW","ActorB","ActorTotal","EachQW","EachQB","EachQTotal","BothQ","Total","Learning","Exploration"])];
 writetable(t,"results/task1/"+id+"_layers.csv");save("results/checkpoints/"+id+"_fresh.mat","a","w","t")
end
disp(tab);writetable(tab,'results/task1/architecture.csv');save('results/task1/architecture.mat','tab');
end
