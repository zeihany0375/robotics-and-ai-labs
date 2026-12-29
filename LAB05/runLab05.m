function runLab05(mode)
% Use a clean copy without results or cases for a new experiment.
if nargin==0,mode="verify";end
for d=["cache","cases"],if ~isfolder(d),mkdir(d);end,end
mode=string(mode);c=setupLab05;maxNumCompThreads(4);
for d=["task1","task2","task3","task4","training_history","screenshots","matlab_figures","checkpoints","verification","supplementary","raw_data","matlab_logs","tables"]
 if ~isfolder("results/"+d),mkdir("results/"+d);end
end
diary("results/matlab_logs/"+mode+"_"+string(datetime("now",Format="yyyyMMdd_HHmmss"))+".txt");guard=onCleanup(@()diary('off'));
switch mode
 case "new"
  assert(~isfile('cases/shared.mat') && isempty(dir('results/checkpoints/*.mat')),'Use an empty experiment copy.')
  createCases(c);task1(c);agentPanels(c);task2;task3(c);plot3Lab(c);smoke(c);
  task4("TD3",c);task4("SAC",c);validateRuns(c);plot4Lab;demos(c);
 case "resume"
  for id=["TD3","SAC"]
   if ~isfile("results/training_history/"+id+".mat"),task4(id,c);end
  end
  validateRuns(c)
 case "figures"
  agentPanels(c);task2;plot3Lab(c);plot4Lab
 case "verify"
  validateRuns(c);checkPlots
 case "demos"
  demos(c)
 case "movies"
  robotEvidence(c);
  for id=["TD3","SAC"]
   B=load('cases/shared.mat');l=load("results/supplementary/"+id+"_20000.mat");movieLab(c,id,l.t,B.half,"Trained")
  end
 otherwise,error('Unknown mode')
end
end

