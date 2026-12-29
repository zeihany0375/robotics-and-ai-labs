function plot4Lab
ids=["TD3","SAC"];cols=[.02 .40 .56;.85 .30 .12];stats=table;
D=["Training measure";"Environment steps";"Update calls";"Complete episodes";"Budget cut (steps)";"Successes";"Safety / timeout";"Mean return";"Mean length";"Mean final error (cm)";"Mean WP held";"Training time (s)"];
for i=1:2
 id=ids(i);l=load("results/training_history/"+id+".mat");t=l.t;e=l.E;E{i}=e;
 D(:,i+1)=[id;string(height(t));string(l.updates);string(height(e));string(l.partial);string(sum(e.Success));sum(e.Safety)+" / "+sum(e.Timeout);compose("%.3f",[mean(e.Return);mean(e.Length);mean(e.Error)*100;mean(e.Waypoints);l.seconds])];
 for k=1:4
  ix=(k-1)*5000+(1:5000);v=e(e.EndStep>ix(1)-1 & e.EndStep<=ix(end),:);
  r=table(id,ix(1),ix(end),height(v),sum(v.Success),sum(v.Timeout),sum(v.Safety),mean(v.Return),std(v.Return),mean(v.Length),mean(v.PerStep),mean(t.Reward(ix)),mean(v.Error)*100,mean(t.Error(ix))*100,mean(v.Waypoints),mean(abs(t{ix,24:30}),'all'),VariableNames=["Agent","Start","End","Episodes","Wins","Timeout","Unsafe","Return","ReturnSD","Length","MeanEpisodeRate","RewardPerStep","Final_cm","AllSteps_cm","WP","MeanAbsAction"]);
  stats=[stats;r];
 end
 fprintf('%s | raw returns, duration correlation: %.4f\n',id,corrcoefEntry(e.Return,e.Length))
 disp(groupsummary(e,'Reason','mean',{'Length','Return','PerStep','Error','Waypoints'}));
end
disp(stats);disp(D);writetable(stats,'results/tables/intervals.csv');writematrix(D,'results/tables/final.csv');save('results/tables/summary.mat','stats','E','D')
keys=["Return","Return","Return","Length","Success","PerStep","Error","Waypoints"];
labels=["Average episode reward","Average episode reward","Average episode reward","Episode length (steps)","Success rate (%)","Episode reward per step","Final active-target error (cm)","Waypoints completed"];
stems=["TD3_Learning_Curve","SAC_Learning_Curve","Combined_Average_Episode_Reward","Episode_Length_Comparison","Success_Rate_Comparison","Reward_Per_Step_Comparison","Position_Error_Comparison","Waypoint_Completion_Comparison"];
titles=["TD3   /   Episode reward","SAC   /   Episode reward","Average episode reward","Episode length","Successful completions","Reward per step","Final active-target error","Completed waypoints"];
for j=1:8
 [f,a]=canvas(titles(j),"Trailing mean of up to 10 complete episodes    /    Points at observed end steps    /    Budget cuts excluded");
 for i=1:2
  if j<3 && j~=i,continue;end
  e=E{i};y=double(e.(keys(j)));if j==5||j==7,y=y*100;end
  if j<=3,plot(a,e.EndStep,y,'.-','Color',.7+.3*cols(i,:),'MarkerSize',10,'HandleVisibility','off');end
  st={'-o','--s'};plot(a,e.EndStep,movmean(y,[9 0]),st{i},'Color',cols(i,:),'DisplayName',ids(i),'MarkerSize',4,'LineWidth',2);
 end
 xlim(a,[0 20000]);xticks(a,0:2500:20000);a.XAxis.Exponent=0;
 if j==5,ylim(a,[-3 103]);elseif j==8,ylim(a,[-.1 4.1]);end
 xlabel(a,'Cumulative environment steps');ylabel(a,labels(j));legend(a,'Location','best','Box','off');
 publishFig(f,"T4_0"+j+"_"+stems(j),"task4")
end
[f,a]=canvas("How episodes ended","Counts include a separate category for unfinished episodes at the budget boundary.");
why=["Success","Timeout","Joint limit violation","Self-collision","Uncertified motion","Budget cut"];M=zeros(6,2);
for i=1:2
 for j=1:5,M(j,i)=sum(E{i}.Reason==why(j));end
 M(6,i)=sum(E{i}.Length)<20000;
end
b=bar(a,M);xticks(a,1:6);xticklabels(a,why);xtickangle(a,16);a.Position=[.09 .2 .87 .59];ylabel(a,'Episode records');legend(a,ids,'Box','off');ylim(a,[0 max(M(:))*1.18]);
for i=1:2,text(a,b(i).XEndPoints,b(i).YEndPoints,string(M(:,i)),'HorizontalAlignment','center','VerticalAlignment','bottom');end
publishFig(f,"T4_09_Termination_Reason_Comparison","task4")
labTable("Training summary","Fixed case    /    Episode statistics exclude the last unfinished segment",D,"T4_10_Final_Training_Statistics","task4")
end
function r=corrcoefEntry(x,y)
C=corrcoef(x,y);r=C(1,2);
end
