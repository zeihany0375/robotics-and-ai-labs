function verifyPlant(root,logs)
% Check the continuous equation independently over each recorded interval.
w=get_param('Lab4Pendulum','ModelWorkspace');
vars=whos(w);
fid=fopen(fullfile(root,'results','checks.txt'),'w');
guard=onCleanup(@() fclose(fid));
fprintf(fid,'MATLAB %s\n',version);
for i=1:numel(vars)
    name=vars(i).name;
    fprintf(fid,'%s = %.16g\n',name,getVariable(w,name))
end
m=getVariable(w,'mass'); L=getVariable(w,'L'); g=getVariable(w,'g'); c=getVariable(w,'c');
h=.005;
for i=1:5
    data=logs(:,:,i); u=data(1:end-1,6);
    x=[deg2rad(data(1:end-1,5)) data(1:end-1,4)];
    f=@(y) [y(:,2) (u+m*g*L*sin(y(:,1))-c*y(:,2))/(m*L^2)];
    for j=1:10
        p=f(x); q=f(x+h*p/2); r=f(x+h*q/2); z=f(x+h*r);
        x=x+h*(p+2*q+2*r+z)/6;
    end
    err=max(abs([sin(x(:,1)) cos(x(:,1)) x(:,2)]-data(2:end,2:4)),[],'all');
    assert(err<1e-7)
    fprintf(fid,'E%d | max component error %.3g | counts (-2,0,+2) %d %d %d\n',i,err,sum(u==-2),sum(u==0),sum(u==2));
end
end
