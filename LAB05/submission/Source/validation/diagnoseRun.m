function diagnoseRun(id)
l=load("results/training_history/"+id+".mat");t=l.t;
d=table;
for j=1:4
 ix=(j-1)*5000+(1:5000);r=t(ix,:);within=r.Error<=.02;
 d=[d;table(id,ix(end),mean(within),mean(r.Error)*100,max(r.Dwell),sum(diff([false;within])==1),nnz(r{:,24:30}~=r{:,57:63}),mean(abs(r{:,31:37}),'all'),max(abs(r{:,31:37}),[],'all'),VariableNames=["Agent","Through","FractionInTolerance","Mean_cm","PeakDwell","Entries","Clips","MeanAbs_rad","MaxAbs_rad"])];
end
disp(d);writetable(d,"results/tables/"+id+"_motion.csv");
fprintf('%s first 4 completed returns, last 4 completed returns\n',id);disp(l.E([1:4 end-3:end],:))
end
