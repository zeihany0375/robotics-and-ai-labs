function [numsteps,win] = playdice(agent,slEnv)
% define dice sides
d = [1 1 1 5 5 8;2 2 3 3 6 6;1 4 4 4 5 7;2 2 6 6 7 8;3 4 5 7 8 8];
% preallocate output
numsteps = zeros(5,1);
win = true(5,1);
% turn off "helpful" beep
s = beep;
beep("off");
% run simulations
for k = 1:5
    out = sim(agent,slEnv,rlSimulationOptions("MaxSteps",20));
    % get target values and actions
    t = squeeze(out.Observation.obs1.Data);
    n = numel(t)-1;    % number of steps
    act = squeeze(out.Action.act1.Data);
    sides = d(act,:);  % dice for the chosen actions
    % reverse-engineer dice roll
    % find index of which die element could produce the next target
    [~,idx] = max(abs(t(1:n) - sides) == t(2:n+1),[],2);
    idx = sub2ind(size(sides),(1:n)',idx);
    % collect game info into one matrix
    game = [t(1:n),act,sides,sides(idx)]';
    % display results
    disp("Target   Die       Sides       Roll")
    fprintf(1,"  %2d      %d     "+repmat('%d ',1,6)+"    %d\n",game);
    if t(n+1)
        disp("Game terminated after "+n+" steps")
        win(k) = false;
    else
        disp("   0      -     - - - - - -     -")
        disp("Target reached in "+n+" steps")
    end
    disp(" ")
    numsteps(k) = n;
end
% put beep setting back
beep(s);
end
