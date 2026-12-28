function r = rewardfun(state,action,madeit,collided)
% Reward of the warehouse robot, called by the "reward function" block of whrobot.slx.
% state  = [x; y; sin(theta); cos(theta); v; omega]  (observation after the action)
% action = [Ft; Fr]                                   (normalised forces in [-1, 1])
% madeit, collided: true when the robot reached the goal line or hit a shelf

x = state(1)/10;
y = state(2)/10;
omega = state(6);

r = 0.05*exp(-8*x^2) + 0.06*exp(-3*y) - 0.14 ...   % Task 4: shaping and time cost
    - 0.001*omega^2 ...                             % Task 5: spinning
    + 5*madeit - 2*collided ...                     % Task 6: goal and crash
    - 0.01*sum(action.^2);                          % Task 7: effort
end
