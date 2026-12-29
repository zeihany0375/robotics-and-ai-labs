function plot3Lab(c)
B=load('cases/shared.mat');b=B.first;
robotPlot(c,b,[],"T3_01_Initial_Robot_Configuration","Initial configuration","task3");
[f,a]=canvas("First training case   /   four ordered targets","Seed 15002    •    Orange marks the first target. Dotted segments indicate order only.");path3(a,b,b.currentPosition',1,0);publishFig(f,"T3_02_Initial_Waypoints","task3")
D=["Untrained episode";"Termination";"Duration (s)";"Waypoints held";"Return";"Start error (cm)";"Minimum error (cm)";"Final error (cm)";"Path length (cm)";"Net movement (cm)";"Clipped action elements"];
for i=1:2
 ids=["TD3","SAC"];id=ids(i);l=load("results/task3/"+id+".mat");t=l.t;
 p=[b.currentPosition';t{:,45:47}];pre="T3_"+compose('%02d',4*i-1)+"_"+id;
 D(:,i+1)=[id;t.Reason(end);compose('%.3f',[t.Time(end);t.Completed(end);sum(t.Reward);100*b.distanceToWaypoint;100*min(t.Error);100*t.Error(end);100*sum(vecnorm(diff(p),2,2));100*norm(p(end,:)-p(1,:));nnz(t{:,24:30}~=t{:,57:63})])];
 sub="Untrained    /    "+t.Reason(end)+" after "+height(t)+" steps    •    "+t.Completed(end)+" of 4 targets held";
 for j=1:2
  if j==1,v=t{:,24:30};label="Normalized command";stem=pre+"_Untrained_Actions";else,v=t{:,31:37};label="Applied increment (rad)";stem="T3_"+(11+i)+"_"+id+"_Applied_Increments";end
  [f,a]=canvas(id+"   /   "+label,sub);plot(a,t.Time,v,'LineWidth',.82);xlabel(a,'Simulated time (s)');ylabel(a,label);legend(a,"J"+(1:7),'Location','northoutside','Orientation','horizontal','Box','off');publishFig(f,stem,"task3")
 end
 [f,a]=canvas(id+"   /   Position error",sub);plot(a,[0;t.Time],100*[b.distanceToWaypoint;t.Error],'LineWidth',1.65);yline(a,2,'--','2 cm tolerance','LineWidth',1.5,'Color',[.8 .25 .1]);ylim(a,[0 max(4,112*max(t.Error))]);xlabel(a,'Simulated time (s)');ylabel(a,'Distance to active target (cm)');publishFig(f,"T3_"+compose('%02d',4*i)+"_"+id+"_Untrained_Position_Error","task3")
 [f,a]=canvas(id+"   /   Untrained hand trajectory",sub);path3(a,b,p,t.Waypoint(end),t.Completed(end));publishFig(f,"T3_"+compose('%02d',4*i+1)+"_"+id+"_Untrained_Trajectory","task3")
 robotPlot(c,b,t,"T3_"+compose('%02d',4*i+2)+"_"+id+"_Final_Robot_Configuration",id+"   /   Final configuration","task3")
end
disp(D);writematrix(D,'results/tables/untrained.csv');labTable("Before training","Identical initial pose and targets    /    Exploratory actions, no learning",D,"T3_11_Untrained_Results_Comparison","task3")
end
