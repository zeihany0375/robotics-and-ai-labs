function robotEvidence(c)
B=load('cases/shared.mat');b=B.first;
robotPlot(c,b,[],"T3_01_Initial_Robot_Configuration","Initial configuration","task3");
for id=["TD3","SAC"]
 l=load("results/task3/"+id+".mat");if id=="TD3",num="06";else,num="10";end
 robotPlot(c,b,l.t,"T3_"+num+"_"+id+"_Final_Robot_Configuration",id+"   /   Final configuration","task3")
end
for id=["TD3","SAC"]
 l=load("results/task3/"+id+".mat");movieLab(c,id,l.t,b,"Untrained");
end
end
