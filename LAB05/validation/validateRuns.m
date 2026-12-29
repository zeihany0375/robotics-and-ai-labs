function validateRuns(c)
B=load('cases/shared.mat');assert(B.seed==c.trainSeed && B.gap>=.04)
rng(c.trainSeed,'twister');[o,b]=pandaReset(c);assert(isequal(o,B.firstObs)&&isequal(b.waypoints,B.first.waypoints));
for id=["TD3","SAC"]
 f=load("results/checkpoints/"+id+"_fresh.mat");assert(f.a.ExperienceBuffer.Length==0)
 z=load("results/task3/"+id+".mat");assert(isequal(z.t{1,5:23}',o)&&z.t.Done(end)&&sum(z.t.Done)==1);
 prev=f.w;
 for k=2000:2000:20000
  p=load("results/checkpoints/"+id+"_"+compose('%05d',k)+".mat");
  assert(p.n==k&&p.updates==k-512&&p.a.ExperienceBuffer.Length==k&&isequal(p.fixed,B.half.waypoints));
  [w,tbl]=params(p.a);idx=repelem(tbl.Network,tbl.Elements);dv=zeros(1,3);
  for j=0:2,dv(j+1)=norm(w(idx==j)-prev(idx==j));end
  assert(all(dv>0)&&all(isfinite(w)));prev=w;
  fprintf('%s checkpoint %d: replay %d, updates %d, actor/Q1/Q2 change %.6g %.6g %.6g\n',id,k,p.a.ExperienceBuffer.Length,p.updates,dv)
 end
 l=load("results/training_history/"+id+".mat");t=l.t;
 assert(isequal(t.Step,(1:20000)') && all(t.LocalStep<=600) && isequal(t{:,1:63},p.X));
 assert(all(isfinite(t{:,1:63}),'all') && all(abs(t{:,24:30})<=1,'all') && max(abs(t{:,31:37}),[],'all')<=.01);
 assert(all(abs(t{:,38:44}-t{:,5:11}-t{:,31:37})<1e-10,'all'));
 assert(all(abs(t.Error-vecnorm(t{:,45:47}-t{:,48:50},2,2))<1e-10));
 assert(all(t{t.LocalStep==1,5:23}==B.halfObs','all') && all(t{:,48:50}==B.half.waypoints(t.Waypoint,:),'all'));
 assert(isequal(find(t.LocalStep==1),[1;find(t.Done(1:end-1))+1]));
 assert(sum(l.E.Length)+l.partial==20000 && sum(t.Done)==height(l.E));
 for k=1:height(l.E)
  v=t(t.Episode==k,:);assert(abs(sum(v.Reward)-l.E.Return(k))<1e-8 && v.Reason(end)==l.E.Reason(k));
 end
 fprintf('PASS %s: %d steps, %d completed, %d partial, %d clipped elements, %.3fs wall\n',id,height(t),height(l.E),l.partial,nnz(t{:,24:30}~=t{:,57:63}),l.seconds)
 disp(p.a.AgentOptions.InfoToSave)
end
end
