function agentPanels(c)
s=envSpecs(c);L=load('results/task1/architecture.mat');t=L.tab;
for i=1:2
 id=t.Agent(i);z=load("results/checkpoints/"+id+"_fresh.mat");a=z.a;crit=getCritic(a);o=a.AgentOptions;
 net=getModel(getActor(a));width=size(net.Learnables.Value{1},1);D=["Property","Actor","Critic (each)";"Mapping",t.Actor(i),"Q(s,a)";"Hidden width",string(width),string(width);"Inputs",string(t.Features(i)),t.Features(i)+" + 7";"Weights",string(t.ActorW(i)),string(t.EachQW(i));"Biases",string(t.ActorB(i)),string(t.EachQB(i));"Rate",string(o.ActorOptimizerOptions.LearnRate),string(o.CriticOptimizerOptions(1).LearnRate);"Network count","1",string(numel(crit))];
 labTable(id+"   /   Fresh agent",string(class(a))+"     •     Replay length "+a.ExperienceBuffer.Length+"     •     "+t.Exploration(i),D,"T1_0"+i+"_"+id+"_Agent_Construction","task1")
end
D=["Environment","Observation","Action";"Dimension",string(s.obs.Dimension(1)),string(s.act.Dimension(1));"Joint channels","7 angles","7 increments";"Cartesian input","3 errors","None";"Task state","Index + dwell","None";"Previous action","7 values","None";"Bounds","Raw state","["+s.act.LowerLimit(1)+", "+s.act.UpperLimit(1)+"]";"Step interval",c.sampleTime+" s",c.sampleTime+" s"];
labTable("Shared environment specifications","panda_hand    /    "+c.positionTolerance+" m tolerance    /    "+c.requiredDwellSteps+" consecutive steps    /    "+c.maxEpisodeSteps+" steps",D,"T1_03_Environment_Specifications","task1")
D=["Learnable elements","TD3","SAC";"Actor weights",string(t.ActorW');"Actor biases",string(t.ActorB');"Actor total",string(t.ActorTotal');"One critic weights",string(t.EachQW');"One critic biases",string(t.EachQB');"One critic total",string(t.EachQTotal');"Two critics",string(t.BothQ');"Actor + critics",string(t.Total')];
labTable("Parameter counts","MATLAB dlnetwork.Learnables    /    Sum of tensor sizes, excluding target copies and optimizer state",D,"T1_04_Parameter_Counts","task1")
end

