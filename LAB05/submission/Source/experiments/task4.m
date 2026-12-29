function task4(id,c)
B=load('cases/shared.mat');N=c.budget;prefix="results/checkpoints/"+id+"_";
noise=RandStream('mt19937ar','Seed',c.explore);fig=[];base=0;start=0;
for k=N:-2000:2000
 file=prefix+compose('%05d',k)+".mat";
 if isfile(file)
  load(file,'a','n','o','b','rs','ns','X','R','ep','ret','updates','seconds','fixed');
  assert(n==k && a.ExperienceBuffer.Length==k && isequal(fixed,B.half.waypoints));
  base=seconds;start=n;rng(rs);noise.State=ns;fprintf('Restored %s at %d\n',id,n);break
 end
end
if start==0
 a=makeAgent(id,envSpecs(c),c);
 F=load(prefix+"fresh.mat","w");assert(isequal(F.w,params(a)));
 X=zeros(N,63);R=strings(N,1);ep=0;updates=0;fixed=B.half.waypoints;rng(c.learn,'twister');
end
clock=tic;net=getModel(getActor(a));
for n=start+1:N
 if n==1||X(n-1,56)
  ep=ep+1;ret=0;o=B.halfObs;b=B.half;
 end
 [u,raw]=labAction(id,net,o,noise,n-1,true);
 [on,b,X(n,:)]=transitionLab(c,b,o,u,raw,n,ep);R(n)=b.terminationReason;
 r=X(n,55);ret=ret+r;
 append(a.ExperienceBuffer,struct('Observation',{{o}},'Action',{{u}},'Reward',r,'NextObservation',{{on}},'IsDone',logical(X(n,56))));
 o=on;
 if n>c.warm
  learnFromExperiencesInMemory(a);updates=updates+1;
  net=getModel(getActor(a));
 end
 if mod(n,100)==0 || X(n,56)
  seconds=base+toc(clock);E=episodeStats(X(1:n,:),R(1:n));
  fprintf('%s %d/%d ep=%d len=%d return=%.3f avg10=%.3f WP=%d wins=%.2f%% unsafe=%d timeout=%d updates=%d elapsed=%.1f ETA=%.1fs %s\n',id,n,N,ep,b.stepCount,ret,mean(E.Return(max(1,end-9):end)),b.completedWaypoints,100*mean(E.Success),sum(E.Safety),sum(E.Timeout),updates,seconds,(N-n)*seconds/n,R(n));
  if mod(n,500)==0 || n==100
   guard=rng;fig=liveProgress(fig,id,n,E,ret,b.stepCount,b.completedWaypoints,seconds,updates);rng(guard);
  end
 end
 if mod(n,2000)==0
  rs=rng;ns=noise.State;seconds=base+toc(clock);file=prefix+compose('%05d',n)+".mat";
  assert(a.ExperienceBuffer.Length==n && ~isfile(file))
  save(file+".pending.mat",'a','n','o','b','rs','ns','X','R','ep','ret','updates','seconds','fixed','-v7.3');
  movefile(file+".pending.mat",file);fprintf('Saved %s\n',file);rng(rs)
 end
end
if ~isempty(fig),close(fig);end
assert(n==N && a.ExperienceBuffer.Length==N && updates==N-c.warm);
t=historyTable(X,R);E=episodeStats(X,R);partial=N-sum(E.Length);
file="results/training_history/"+id;save(file+".mat","t","E","seconds","updates","partial");
writetable(t,"results/raw_data/"+id+".csv");writetable(E,file+".csv");
fprintf('COMPLETE %s measured environment steps = %d | learning calls %d | complete episodes %d | budget-cut steps %d | elapsed %.3f s\n',id,n,updates,height(E),partial,seconds);
end

