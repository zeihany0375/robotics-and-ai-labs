classdef UniformTorque < rl.agent.CustomAgent
    % No network, state feedback, training or exploration schedule.
    properties
        Period
    end
    methods
        function obj=UniformTorque(obs,act,Ts)
            obj.ObservationInfo_=obs;
            obj.ActionInfo_=act;
            obj.Period=Ts;
        end
    end
    methods (Access=protected)
        function a=getActionImpl(obj,~)
            choices=obj.ActionInfo_.Elements;
            a={choices(randi(numel(choices)))};
        end
        function a=getActionWithExplorationImpl(obj,x)
            a=getActionImpl(obj,x);
        end
        function varargout=learnImpl(~,~)
            error('Simulation only')
        end
        function t=getSampleTime_(obj)
            t=obj.Period;
        end
        function obj=setSampleTime_(obj,t)
            obj.Period=t;
        end
    end
end
