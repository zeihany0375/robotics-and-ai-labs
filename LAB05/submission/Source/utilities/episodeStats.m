function E=episodeStats(X,R)
last=find(X(:,56)>0);start=[1;last+1];start=start(1:numel(last));
E=table((1:numel(last))',last,last-start+1,zeros(size(last)),X(last,51),X(last,54),R(last),VariableNames=["Episode","EndStep","Length","Return","Error","Waypoints","Reason"]);
v=[0;cumsum(X(:,55))];E.Return=v(last+1)-v(start);E.PerStep=E.Return./E.Length;E.Success=E.Reason=="Success";
E.Timeout=E.Reason=="Timeout";E.Safety=~E.Timeout & ~E.Success;
end
