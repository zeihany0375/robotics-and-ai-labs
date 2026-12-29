function demos(c)
B=load('cases/shared.mat');b=B.half;
for id=["TD3","SAC"]
 for i=1:2
  if i==1,tag="fresh";else,tag="20000";end
  z=load("results/checkpoints/"+id+"_"+tag+".mat","a");w=params(z.a);
  T{i}=rollout(id,z.a,c,b,B.halfObs,false,"results/supplementary/"+id+"_"+tag);
  assert(isequal(w,params(z.a)))
 end
 [f,a]=canvas(id+"   /   Greedy hand paths","Same training case    •    No exploration or learning    /    Dots show the four targets");
 for j=1:2
  p=[b.currentPosition';T{j}{:,45:47}];plot3(a,p(:,1),p(:,2),p(:,3),'LineWidth',2);
 end
 w=b.waypoints;scatter3(a,w(:,1),w(:,2),w(:,3),60,'k','filled');text(a,w(:,1),w(:,2),w(:,3),"   W"+(1:4)','FontSize',12)
 view(a,35,25);xlabel(a,'X (m)');ylabel(a,'Y (m)');zlabel(a,'Z (m)');legend(a,'Before','After','Targets','Location','best');publishFig(f,id+"_Paths","supplementary")
 [f,a]=canvas(id+"   /   Greedy reaching error","Fixed training case only    •    A change in active waypoint can cause a jump in error");
 for j=1:2,plot(a,[0;T{j}.Time],100*[b.distanceToWaypoint;T{j}.Error],'LineWidth',1.8);end
 yline(a,2,'--','2 cm');xlabel(a,'Simulated seconds');ylabel(a,'Active-target distance (cm)');legend(a,'Before','After','Location','best');publishFig(f,id+"_Error","supplementary")
 robotPlot(c,b,T{2},id+"_Trained_Robot",id+"   /   Frozen training-case demonstration","supplementary")
end
end
