function p = pandaHandFK(q)
%PANDAHANDFK Panda hand position from joint angles (7-by-B), modified DH.
%   Plain array arithmetic so it also runs inside a network on dlarray input.
%   Forward kinematics only. It is checked against the protected robot model in
%   the tests and is used as a network feature, never to command motion.
a = [0 0 0 0.0825 -0.0825 0 0.088];
d = [0.333 0 0.316 0 0.384 0 0];
alpha = [0 -pi/2 pi/2 pi/2 -pi/2 pi/2 pi/2];
x = zeros(1,size(q,2),'like',q);
y = x;
z = x+0.107;                          % flange; the hand frame shares its origin
for i = 7:-1:1
    z = z+d(i);
    c = cos(q(i,:));
    s = sin(q(i,:));
    [x,y] = deal(c.*x-s.*y+a(i), s.*x+c.*y);
    [y,z] = deal(cos(alpha(i))*y-sin(alpha(i))*z, sin(alpha(i))*y+cos(alpha(i))*z);
end
p = cat(1,x,y,z);
end
