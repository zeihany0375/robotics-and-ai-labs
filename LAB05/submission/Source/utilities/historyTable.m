function t=historyTable(X,reasons)
names=["Step","Episode","LocalStep","Time","Obs"+(1:19),"A"+(1:7),"DQ"+(1:7),"Q"+(1:7),"X","Y","Z","GoalX","GoalY","GoalZ","Error","Waypoint","Dwell","Completed","Reward","Done","Requested"+(1:7)];
t=array2table(X,VariableNames=names);t.Reason=reasons;
t.Unsafe=ismember(reasons,["Self-collision","Joint limit violation","Uncertified motion"]);
end
