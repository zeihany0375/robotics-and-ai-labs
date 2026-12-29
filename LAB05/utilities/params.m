function [v,t]=params(a)
crit=getCritic(a); v=[];t=table;
for i=0:2
 if i==0,n=getActor(a);else,n=crit(i);end
 net=getModel(n);l=net.Learnables;sz=cellfun(@numel,l.Value);
 t=[t;table(i*ones(height(l),1),l.Layer,l.Parameter,sz,VariableNames=["Network","Layer","Type","Elements"])];
 for j=1:height(l),u=extractdata(l.Value{j});v=[v;u(:)];end
end
end
