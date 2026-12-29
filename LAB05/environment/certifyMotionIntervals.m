function [safe,reason,diagnostic] = certifyMotionIntervals(query,speedBound,margin,maxDepth,maxQueries)
%CERTIFYMOTIONINTERVALS Conservative branch and bound on alpha in [0,1].
% query(alpha) returns [safe,reason,distanceVector]. speedBound is a
% global upper bound on the rate each pair can close per unit alpha.
% Every accepted interval has distance(mid)-speedBound*halfWidth > margin.
% A budget/depth limit is rejection, NEVER a sampled-only acceptance.
safe = false; reason = "Uncertified motion";
diagnostic = struct('queries',0,'certifiedIntervals',0,'coveredFraction',0, ...
    'minimumCertifiedClearance',Inf,'failureAlpha',NaN,'detail',"");
speedBound = speedBound(:);
assert(all(isfinite(speedBound) & speedBound>=0) && isfinite(margin) && margin>=0);
% Explicit endpoints ensure known joint-limit/collision failures keep their reason.
for a = [0,1]
    [ok,why,d] = query(a); diagnostic.queries = diagnostic.queries+1;
    if ~ok
        reason = why; diagnostic.failureAlpha = a; return
    end
    if numel(d)~=numel(speedBound) || any(~isfinite(d(:)) | d(:)<0)
        diagnostic.detail = "Missing or invalid endpoint distances"; return
    end
end
stack = [0,1,0];
while ~isempty(stack)
    interval = stack(end,:); stack(end,:) = [];
    a = interval(1); b = interval(2); depth = interval(3);
    m = (a+b)/2;
    if diagnostic.queries>=maxQueries
        diagnostic.detail = "Query budget exhausted"; diagnostic.failureAlpha=m; return
    end
    [ok,why,d] = query(m); diagnostic.queries = diagnostic.queries+1;
    if ~ok
        reason = why; diagnostic.failureAlpha = m; return
    end
    if numel(d)~=numel(speedBound) || any(~isfinite(d(:)) | d(:)<0)
        diagnostic.detail = "Missing or invalid midpoint distances"; diagnostic.failureAlpha=m; return
    end
    clearance = min(d(:)-speedBound*((b-a)/2));
    if clearance>margin
        diagnostic.certifiedIntervals=diagnostic.certifiedIntervals+1;
        diagnostic.coveredFraction=diagnostic.coveredFraction+b-a;
        diagnostic.minimumCertifiedClearance=min(diagnostic.minimumCertifiedClearance,clearance);
    elseif depth>=maxDepth || m==a || m==b
        diagnostic.detail="Unable to certify positive clearance";
        diagnostic.failureAlpha=m; return
    else
        stack(end+1,:)=[m,b,depth+1];
        stack(end+1,:)=[a,m,depth+1];
    end
end
assert(diagnostic.coveredFraction==1,'Incomplete motion certificate.');
safe=true; reason="";
end
