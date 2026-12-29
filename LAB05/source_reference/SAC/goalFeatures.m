function y = goalFeatures(x,mid,halfRange,coarse,fine,indexMask,handFeature)
%GOALFEATURES Fixed network-input encoding of the unchanged 19-value observation.
%   Position error is presented at a coarse and a fine scale.
q = x(1:7,:);
err = x(8:10,:);
y = cat(1,(q-mid)./halfRange, sin(q), cos(q), err./coarse, tanh(err./fine), ...
    indexMask.*x(11,:), x(12,:), x(13:19,:));
if handFeature
    y = cat(1,y,pandaHandFK(q));      % where the hand is, from the joints
end
end
