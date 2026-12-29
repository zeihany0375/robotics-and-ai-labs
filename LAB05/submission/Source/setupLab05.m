function cfg=setupLab05
root=fileparts(mfilename('fullpath')); cd(root);
for d=["config","environment","agents","experiments","utilities","validation"]
 addpath(fullfile(root,d),'-begin');
end
setenv('TEMP',fullfile(root,'cache'));setenv('TMP',fullfile(root,'cache'));
cfg=labConfig;
end
