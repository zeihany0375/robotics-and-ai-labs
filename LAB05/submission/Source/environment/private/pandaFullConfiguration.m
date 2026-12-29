function jointPositions = pandaFullConfiguration(q, config)
%PANDAFULLCONFIGURATION Map arm angles and fixed fingers into model order.

jointPositions = config.homeJointPositions;
jointPositions(config.armIndices) = q(:);
jointPositions(config.fingerIndices) = config.fingerPosition;
end
