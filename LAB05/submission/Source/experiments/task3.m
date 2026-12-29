function task3(c)
B=load('cases/shared.mat');
for id=["TD3","SAC"]
 a=makeAgent(id,envSpecs(c),c);f=load("results/checkpoints/"+id+"_fresh.mat","w");assert(isequal(params(a),f.w))
 rollout(id,a,c,B.first,B.firstObs,true,"results/task3/"+id);
 assert(a.ExperienceBuffer.Length==0 && isequal(params(a),f.w));
end
end
