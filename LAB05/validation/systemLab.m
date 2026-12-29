function systemLab
disp(version);disp(matlabroot);disp(computer)
for x=["rl","robotics","nnet","parallel"]
 disp(ver(char(x)))
end
for x=["MATLAB","Robotics_System_Toolbox","Neural_Network_Toolbox","Distrib_Computing_Toolbox"]
 fprintf('License test %s %d\n',x,license('test',char(x)))
end
fprintf('Detected GPU count %d. Both agents run on CPU.\n',gpuDeviceCount);
l=license('inuse');disp({l.feature});
end
