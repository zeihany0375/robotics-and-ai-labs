function consoleEvidence(part)
% Print a compact summary directly from the preserved data.

if part==1
 s=load('results/task1/architecture.mat');t=s.tab;
 fprintf('MCT464    LAB 05    |    ACTOR AND CRITIC INSPECTION\n\n')
 for i=1:2
  id=t.Agent(i);z=load("results/checkpoints/"+id+"_fresh.mat");[v,l]=params(z.a);
  fprintf('%s   %s   |   %s\n',id,class(z.a),t.Actor(i))
  fprintf('  Observation 19 -> %d features, actions 7 in [-1,1]\n',t.Features(i))
  fprintf('  Actor %d   Each Q(s,a) %d   Twin critics   Total %d\n',t.ActorTotal(i),t.EachQTotal(i),numel(v))
  fprintf('  %s, %s. Replay = %d\n\n',t.Learning(i),t.Exploration(i),z.a.ExperienceBuffer.Length)
 end
elseif part==2
 fprintf('MCT464    LAB 05    |    UNTRAINED EPISODES\n\n')
 for id=["TD3","SAC"]
  z=load("results/task3/"+id+".mat");t=z.t;
  fprintf('%s   %s   |   %d steps   |   %.2f s simulated\n',id,t.Reason(end),height(t),t.Time(end))
  fprintf('  Completed %d of 4    Return %.4f    Wall %.2f s\n',t.Completed(end),sum(t.Reward),z.secs)
  fprintf('  Minimum %.3f cm   Final %.3f cm\n\n',100*min(t.Error),100*t.Error(end))
 end
else
 fprintf('MCT464    LAB 05    |    MEASURED TRAINING\n\n')
 for id=["TD3","SAC"]
  z=load("results/training_history/"+id+".mat");t=z.t;
  checkpoints=dir("results/checkpoints/"+id+"_?????.mat");
  assert(height(t)==20000 && numel(checkpoints)==11)
  fprintf('%s    COMPLETE    measured environment steps = %d\n',id,height(t))
  fprintf('  Learning calls %d   Completed episodes %d   Wins %d\n',z.updates,height(z.E),sum(z.E.Success))
  fprintf('  Timeouts %d   Unsafe %d   Partial steps %d\n',sum(z.E.Timeout),sum(z.E.Safety),z.partial)
  fprintf('  10 checkpoints saved   Training time %.2f s\n\n',z.seconds)
 end
end
end

