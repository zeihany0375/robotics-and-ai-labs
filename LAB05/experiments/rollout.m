function t=rollout(id,a,c,b,o,explore,file)
clock=tic;noise=RandStream('mt19937ar','Seed',c.explore);net=getModel(getActor(a));X=zeros(600,63);reasons=strings(600,1);
for n=1:600
 [u,raw]=labAction(id,net,o,noise,n-1,explore);
 [o,b,X(n,:)]=transitionLab(c,b,o,u,raw,n,1);
 if strlength(b.terminationReason)>0,break;end
end
secs=toc(clock);reasons(n)=b.terminationReason;assert(strlength(reasons(n))>0)
t=historyTable(X(1:n,:),reasons(1:n));save(file+".mat","t","secs","b");writetable(t,file+".csv");
fprintf('%s %s %d steps, %s, %d WP, return %.5f error %.5fm, %.2fs wall\n',file,id,n,reasons(n),b.completedWaypoints,sum(t.Reward),t.Error(end),secs)
end
