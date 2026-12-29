function [safe,reason,diagnostic] = pandaContinuousSafety(qStart,qEnd,config)
%PANDACONTINUOUSSAFETY Certify all configurations on the linear joint path.
qStart=qStart(:); qEnd=qEnd(:);
assert(numel(qStart)==config.numJoints && numel(qEnd)==config.numJoints);
% Linear interpolation remains in the box of joint limits iff endpoints do.
model=config.motionModel;
delta=qEnd-qStart;
speedBound=model.pairRadius*abs(delta);
[safe,reason,diagnostic]=certifyMotionIntervals(@query,speedBound, ...
    config.ccdClearanceMargin,config.ccdMaxDepth,config.ccdMaxQueries);
    function [ok,why,d]=query(alpha)
        q=qStart+alpha*delta;
        % Use exact passed endpoints rather than recomputing them by addition.
        if alpha==0, q=qStart; elseif alpha==1, q=qEnd; end
        d=[]; ok=false; why="Uncertified motion";
        if any(~isfinite(q) | q<config.jointLimits(:,1) | q>config.jointLimits(:,2))
            why="Joint limit violation"; return
        end
        [collision,D]=checkCollision(config.collisionRobot,pandaFullConfiguration(q,config), ...
            'SkippedSelfCollisions',config.skippedBodyPairs,'Exhaustive','on');
        if any(collision(:)) || any(isnan(D(:)))
            why="Self-collision"; return
        end
        n=numel(model.names);
        if ~isequal(size(D),[n,n]), return; end
        % Verify no finite non-diagonal distance was omitted from the pair model.
        % Both symmetric entries are handled; skipped/body-without-geometry = Inf.
        expected=false(n);
        i=model.pairs(:,1); j=model.pairs(:,2);
        ij=sub2ind([n,n],i,j); ji=sub2ind([n,n],j,i);
        expected(ij)=true; expected(ji)=true;
        if any(isfinite(D(~expected & ~eye(n)))), return; end
        d=min(D(ij),D(ji));
        if any(~isfinite(d) | d<0), return; end
        ok=true; why="";
    end
end
