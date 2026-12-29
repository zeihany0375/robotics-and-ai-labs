function smoke(c)
B=load('cases/shared.mat');
for id=["TD3","SAC"]
 c.warm=512;c.init=8001;a=makeAgent(id,envSpecs(c),c);
 a.AgentOptions.MiniBatchSize=32;a.AgentOptions.NumWarmStartSteps=32;
 noise=RandStream('mt19937ar','Seed',9001);
 w=params(a); crit=getCritic(a);net=getModel(getActor(a));
 for n=1:40
  if n==1||n==21,b=B.half;o=B.halfObs;end
  [u,raw]=labAction(id,net,o,noise,n-1,true);
  [on,b,row]=transitionLab(c,b,o,u,raw,n,1);
  for j=1:2,q=getValue(crit(j),{o},{u});assert(isfinite(q));end
  append(a.ExperienceBuffer,struct('Observation',{{o}},'Action',{{u}},'Reward',row(55),'NextObservation',{{on}},'IsDone',logical(row(56))));
  if n>32,learnFromExperiencesInMemory(a);end
  o=on;
 end
 assert(a.ExperienceBuffer.Length==40 && norm(params(a)-w)>0)
 rs=rng;ns=noise.State;file="results/verification/"+id+"_smoke3.mat";save(file,"a","rs","ns","o","b","n","-v7.3");
 l=load(file);assert(l.a.ExperienceBuffer.Length==40 && isequal(params(a),params(l.a)) && isequal(l.ns,noise.State) && isequal(l.o,o));
 rng(rs);learnFromExperiencesInMemory(a);rng(l.rs);learnFromExperiencesInMemory(l.a);
 fprintf('%s disposable reload next update diff %.8g, total change %.8g\n',id,norm(params(a)-params(l.a)),norm(params(a)-w));
 assert(norm(params(a)-params(l.a))<1e-4)
end
disp('SMOKE PASS');
end


