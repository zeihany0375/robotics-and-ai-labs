function runLab4(rebuild)
if nargin<1,rebuild=false;end
root=fileparts(mfilename('fullpath'));
addpath(fullfile(root,'models'),fullfile(root,'scripts'))
m='Lab4Pendulum';
id='23p0076'; s=str2double(id(end-3:end)); a=floor(mod(s,100)/10); b=mod(s,10);
N=200+20*a; Ts=.05; Tf=20;
old=rng;clean=onCleanup(@() rng(old));
rng(s,'twister'); angles=(10+b)*(2*rand(5,1)-1);
obs=rlNumericSpec([3 1],'Name','observations');
act=rlFiniteSetSpec([-2 0 2],'Name','torque');
labAgent=UniformTorque(obs,act,Ts);
assignin('base','labAgent',labAgent)
if rebuild || ~isfile(fullfile(root,'models',[m '.slx']))
    buildLab(root,deg2rad(angles(1)))
end
load_system(m)
env=rlSimulinkEnv(m,[m '/RL Agent'],obs,act);
env.UseFastRestart='off';
opts=rlSimulationOptions('MaxSteps',N);
out=fullfile(root,'results');
for j=0:5
    k=max(1,j);
    theta=deg2rad(angles(k));
    env.ResetFcn=@(in) in.setVariable('theta0',theta,'Workspace',m);
    rng(s+k,'twister')
    ep=sim(labAgent,env,opts);
    fprintf('Run %d finished\n',j)
    if j==0
        demo=ep;
        save(fullfile(out,'demo.mat'),'demo')
    else
        episodes{j}=ep;
    end
end
save(fullfile(out,'runs.mat'),'episodes','angles','id','s','a','b','N','Ts','Tf')
analyseLab(root)
captureLab(root)
end
