function [u,raw]=labAction(id,net,o,noise,step,explore)
x=dlarray(single(o),'CB');
if id=="TD3"
 raw=double(extractdata(predict(net,x)));
 assert(all(abs(raw)<=.250001))
 if explore,raw=raw+max(.02,.1*(1-1e-5)^step)*randn(noise,7,1);end
else
 [mu,sd]=predict(net,x,Outputs=["action_mean","action_std"]);
 raw=double(extractdata(mu)); d=double(extractdata(sd));assert(all(d>0));
 if explore,raw=raw+d.*randn(noise,7,1);end
 raw=tanh(raw);
end
u=max(-1,min(1,raw));assert(isequal(size(u),[7 1])&&all(isfinite(u)));
end
