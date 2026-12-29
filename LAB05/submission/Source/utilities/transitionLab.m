function [o2,b2,row]=transitionLab(c,b,o,u,raw,n,ep)
[o2,r,d,b2]=pandaStep(u,b,c);
assert(isfinite(r)&&all(isfinite(o2))&&max(abs(b2.appliedJointIncrement))<=.01000001);
row=[n ep b2.stepCount b2.stepCount*c.sampleTime o' u' b2.appliedJointIncrement' b2.q' b2.currentPosition' b.waypoints(b.waypointIndex,:) b2.distanceToWaypoint b.waypointIndex b2.dwellSteps b2.completedWaypoints r d raw'];
end
