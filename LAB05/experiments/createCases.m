function createCases(c)
rng(c.trainSeed,'twister');
for k=1:500
 [o,b]=pandaReset(c); p=[b.currentPosition';b.waypoints];
 if k==1, first=b;firstObs=o;end
 q=p(1,:)+.5*(p-p(1,:)); gap=Inf;
 for i=1:4,gap=min(gap,min(vecnorm(q(i+1:end,:)-q(i,:),2,2)));end
 if gap<.04,continue;end
 % Offline reachability certificates only. Neither policy receives witnesses.
 prev=b.q; W=zeros(7,4);valid=true;
 for i=1:4
  x=b.q; r=c.homeJointPositions;r(c.fingerIndices)=c.fingerPosition;
  for j=1:30
   r(c.armIndices)=x; T=getTransform(c.collisionRobot,r,c.endEffector);
   e=q(i+1,:)'-T(1:3,4);if norm(e)<1e-8,break;end
   J=geometricJacobian(c.collisionRobot,r,c.endEffector);
   x=x+pinv(J(4:6,c.armIndices))*e;
  end
  if j==30 || ~pandaSafety(x,c) || ~pandaContinuousSafety(prev,x,c),valid=false;break;end
  W(:,i)=x;prev=x;
 end
 if valid && sum(ceil(max(abs(diff([b.q W],1,2)))/.01))+40<=600,break;end
end
assert(k<500 && valid && pandaSafety(first.q,c) && pandaSafety(b.q,c));
half=b;half.waypoints=q(2:end,:);half.waypointJointConfigurations=W;
halfObs=o;halfObs(8:10)=o(8:10)/2;half.distanceToWaypoint=norm(halfObs(8:10));
distances=table((1:4)',vecnorm(diff(p),2,2),vecnorm(diff(q),2,2),VariableNames=["Leg","Original_m","Half_m"]);
assert(max(abs(distances.Original_m/2-distances.Half_m))<1e-10);
disp(k);disp(gap);disp(distances);disp(first.waypoints);disp(half.waypoints);
writetable(distances,'cases/distances.csv'); seed=c.trainSeed;
save('cases/shared.mat','seed','first','firstObs','half','halfObs','b','k','gap','distances')
end
