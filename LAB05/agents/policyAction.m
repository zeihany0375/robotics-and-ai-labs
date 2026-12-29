function a = policyAction(net,obs,explore)
%POLICYACTION The policy's action in [-1,1], identical here and on workers.
%   MATLAB R2024a policy objects lose their final tanh when sent to a parallel
%   worker, so the action is computed from the actor network directly.
%   explore=true adds the actor's own Gaussian noise (current random stream).
[mu,sd] = predict(net,dlarray(single(obs(:)),'CB'),Outputs=["action_mean","action_std"]);
u = double(extractdata(mu));
if nargin>2 && explore
    u = u+double(extractdata(sd)).*randn(7,1);
end
a = tanh(u);
end
