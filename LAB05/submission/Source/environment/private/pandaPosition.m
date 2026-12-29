function position = pandaPosition(q, config)
%PANDAPOSITION End-effector XYZ in the robot base frame, in metres.

jointPositions = pandaFullConfiguration(q, config);
transform = getTransform(config.collisionRobot, jointPositions, config.endEffector);
position = transform(1:3, 4);
end
