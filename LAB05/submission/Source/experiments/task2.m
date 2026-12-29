function task2
z=load('results/task1/architecture.mat');t=z.tab;
pair=@(x) string(x(:)');
D=["Agent","TD3","SAC";"Actor",pair(t.Actor);"Observations / encoded","19 / 19","19 / 39";"Actions","7","7 (7 means, 7 SDs)";"Hidden layers","128, 128 ReLU","256, 256 ReLU";"Critics","2 x Q(s,a)","2 x Q(s,a)";"Actor weights / biases",pair(t.ActorW)+" / "+pair(t.ActorB);"Actor parameters",pair(t.ActorTotal);"Each critic weights / biases",pair(t.EachQW)+" / "+pair(t.EachQB);"Each critic parameters",pair(t.EachQTotal);"Both critics",pair(t.BothQ);"Total parameters",pair(t.Total);"Learning","Off-policy","Off-policy";"Exploration","Gaussian SD 0.10 to 0.02","Entropy 0.05, target -7";"Action bounds","0.25 tanh + noise, clip","Sample then tanh"];
labTable("Two agents for sequential reaching","MCT464   /   Lab 05     •     Counts extracted from the fresh MATLAB networks",D,"T1_05_Architecture_Comparison","task1")
for i=1:2
 id=t.Agent(i);L=load("results/checkpoints/"+id+"_fresh.mat");C=getCritic(L.a);
 for j=1:2
  if j==1,net=getModel(getActor(L.a));who="Actor";else,net=getModel(C(1));who="Critic";end
  layers=net.Layers;disp(net.Connections);w=net.Learnables;
  width=size(w.Value{1},1);input=size(w.Value{1},2);assert(input==t.Features(i)+7*(j-1))
  [f,a]=canvas(id+"   /   "+who,"MCT464    •    "+numel(layers)+" layers in the MATLAB network    /    "+sum(cellfun(@numel,w.Value))+" trainable parameters");
  a.Position=[.025 .065 .95 .73];axis(a,[0 1 0 1]);axis(a,'off');
  if i==1,feat="Joint scaling + error / 0.02";else,feat="Angles, error scales + FK";end
  enc=feat+newline+t.Features(i)+" features";
  if j==2
   box(.18,.87,"Observation   /   19"+newline+enc,1);
   box(.82,.87,"Action   /   7"+newline+"Normalized command",1);
   edge(.18,.77,.46,.68);edge(.82,.77,.54,.68)
   box(.5,.59,"Concatenate   /   "+input,2)
   edge(.5,.505,.5,.44);box(.5,.35,"FC "+width+"   +   ReLU"+newline+"FC "+width+"   +   ReLU",2)
   edge(.5,.255,.5,.19);box(.5,.10,"Linear   /   1"+newline+"Q(s,a)",3)
  else
   box(.5,.90,"Observation   /   19",1);edge(.5,.81,.5,.76)
   box(.5,.67,enc,2);edge(.5,.58,.5,.53)
   box(.5,.44,"Shared FC "+width+"   +   ReLU"+newline+"FC "+width+"   +   ReLU",2);
   if i==1
    edge(.5,.35,.5,.28);box(.5,.19,"Linear   /   7"+newline+"tanh   x   0.25",3)
    text(a,.5,.035,'7 deterministic actions   •   exploration noise added separately','HorizontalAlignment','center','FontSize',13);
   else
    edge(.46,.35,.26,.28);edge(.54,.35,.74,.28);
    box(.26,.19,"Mean   /   7"+newline+"Linear",3);box(.74,.19,"Standard deviation   /   7"+newline+"Linear + softplus",3);
    text(a,.5,.035,'Gaussian sample followed by tanh   •   7 normalized actions','HorizontalAlignment','center','FontSize',13)
   end
  end
  publishFig(f,"T2_0"+(2*i+j-2)+"_"+id+"_"+who,"task2")
 end
end
function box(x,y,label,k)
 colors=[.06 .20 .33;.035 .39 .46;.74 .29 .115];
 rectangle(a,'Position',[x-.166 y-.083 .332 .166],'Curvature',.13,'FaceColor',colors(k,:),'EdgeColor','none');
 text(a,x,y,label,'HorizontalAlignment','center','Color','w','FontWeight','bold','FontSize',13,'Interpreter','none');
end
function edge(x,y,u,v)
 quiver(a,x,y,u-x,v-y,0,'Color',[.25 .36 .45],'LineWidth',2,'MaxHeadSize',.85);
end
end
