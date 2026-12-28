function buildLab(root,theta)
% Copy the course agent block. The new plant is a damped point mass.
m='Lab4Pendulum';
if bdIsLoaded(m),assert(strcmp(get_param(m,'Dirty'),'off'));close_system(m,0);end
load_system(fullfile(root,'reference','targetDice.slx'))
new_system(m)
set_param(m,'HideAutomaticNames','off','Solver','ode4','FixedStep','0.005','StopTime','20')
w=get_param(m,'ModelWorkspace');
params=struct('mass',1,'L',1,'g',9.81,'c',0.1,'theta0',theta,'omega0',0,'Ts',0.05,'Tf',20);
for key=fieldnames(params)',assignin(w,key{1},params.(key{1}));end
add_block('targetDice/RL die chooser',[m '/RL Agent'],'Position',[155 160 300 290],'Agent','labAgent','ShowName','on')
put(m,'Saturate','Action saturation',[395 204 455 246],'LowerLimit','-2','UpperLimit','2')
put(m,'SubSystem','Pendulum dynamics',[550 180 715 270])
put(m,'SubSystem','Observations',[805 180 965 270])
put(m,'Constant','isdone',[30 254 80 286],'Value','false','OutDataTypeStr','boolean','SampleTime','Ts')
put(m,'Fcn','Reward',[390 76 620 116],'Orientation','left','Expr','2*u(2)-0.05*u(3)^2+0.5*(u(2)>cos(5*pi/180))/(1+u(3)^2)')
d=[m '/Pendulum dynamics'];
put(d,'Inport','Torque',[30 123 60 137])
put(d,'Sum','Net torque',[180 110 215 205],'Inputs','++-')
put(d,'Gain','Inverse inertia',[270 135 365 180],'Gain','1/(mass*L^2)')
put(d,'Integrator','Angular velocity',[445 138 485 178],'InitialCondition','omega0')
put(d,'Integrator','Angle',[610 138 650 178],'InitialCondition','theta0')
put(d,'Gain','Damping',[315 243 380 281],'Gain','c','Orientation','left')
put(d,'Trigonometry','Sine',[525 35 570 75],'Operator','sin','Orientation','left')
put(d,'Gain','Gravity',[295 35 390 75],'Gain','mass*g*L','Orientation','left')
put(d,'Outport','theta',[765 151 795 165])
put(d,'Outport','omega',[765 255 795 269])
wire(d,{'Torque/1','Net torque/1';'Net torque/1','Inverse inertia/1';'Inverse inertia/1','Angular velocity/1';'Angular velocity/1','Angle/1';'Angle/1','theta/1';'Angular velocity/1','omega/1';'Angle/1','Sine/1';'Sine/1','Gravity/1';'Gravity/1','Net torque/2';'Angular velocity/1','Damping/1';'Damping/1','Net torque/3'})
d=[m '/Observations'];
put(d,'Inport','theta',[40 65 70 79])
put(d,'Inport','omega',[40 195 70 209])
put(d,'Trigonometry','Sin',[140 52 190 92],'Operator','sin')
put(d,'Trigonometry','Cos',[140 117 190 157],'Operator','cos')
put(d,'Mux','Stack',[265 40 270 235],'Inputs','3')
put(d,'ZeroOrderHold','Sample',[320 118 370 158],'SampleTime','Ts')
put(d,'Outport','observations',[445 131 475 145])
wire(d,{'theta/1','Sin/1';'theta/1','Cos/1';'Sin/1','Stack/1';'Cos/1','Stack/2';'omega/1','Stack/3';'Stack/1','Sample/1';'Sample/1','observations/1'})
wire(m,{'RL Agent/1','Action saturation/1';'Action saturation/1','Pendulum dynamics/1';'Pendulum dynamics/1','Observations/1';'Pendulum dynamics/2','Observations/2';'isdone/1','RL Agent/3';'Observations/1','RL Agent/1';'Observations/1','Reward/1';'Reward/1','RL Agent/2'})
set_param(get_param([m '/RL Agent'],'LineHandles').Outport,'Name','torque')
save_system(m,fullfile(root,'models',[m '.slx']))
end
function put(sys,t,n,pos,varargin)
add_block(['built-in/' t],[sys '/' n],'Position',pos,varargin{:})
end
function wire(sys,pairs)
for j=1:size(pairs,1),add_line(sys,pairs{j,1},pairs{j,2},'autorouting','on');end
end
