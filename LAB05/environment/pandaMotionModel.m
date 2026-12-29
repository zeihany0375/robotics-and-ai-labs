
function model = pandaMotionModel(config)
% Global per-joint displacement bounds for collision meshes.

robot = config.collisionRobot;
bodies = [robot.Bodies(:); {robot.Base}];
n = numel(bodies);

names = string(cellfun(@(b) b.Name, bodies, ...
    'UniformOutput', false));

model.names = names(:);
model.radius = zeros(n, config.numJoints);
model.ancestors = false(n, config.numJoints);
model.hasGeometry = false(n, 1);

bodyRadius = zeros(n, 1);
needExport = false;

for i = 1:n
    geom = bodies{i}.Collisions;
    model.hasGeometry(i) = ~isempty(geom);

    for k = 1:numel(geom)
        g = geom{k};

        if ischar(g) || isstring(g)
            needExport = true;
        else
            bodyRadius(i) = max(bodyRadius(i), objectRadius(g));
        end
    end
end

if needExport
    bodyRadius = max(bodyRadius, ...
        exportedRadii(robot, bodies, model.hasGeometry));
end

% Additional conservative geometry padding.
bodyRadius(model.hasGeometry) = ...
    bodyRadius(model.hasGeometry) + 0.001;

model.bodyRadius = bodyRadius;

for i = 1:n-1

    body = bodies{i};
    r = bodyRadius(i);

    while ~strcmp(body.Name, robot.BaseName)

        j = body.Joint;
        C = j.ChildToJointTransform;
        P = j.JointToParentTransform;

        r = r + norm(C(1:3,4));

        [arm, k] = ismember(string(j.Name), ...
            config.jointNames);

        if arm

            assert(strcmp(j.Type, 'revolute'), ...
                'Expected revolute arm joints.');

            model.ancestors(i,k) = true;
            model.radius(i,k) = r;

        elseif strcmp(j.Type, 'prismatic')

            assert(any(string(j.Name) == ...
                ["panda_finger_joint1", ...
                 "panda_finger_joint2"]), ...
                'Unsupported moving joint in motion bound.');

            r = r + abs(config.fingerPosition) ...
                * norm(j.JointAxis);

        else

            assert(strcmp(j.Type, 'fixed'), ...
                'Unsupported joint in motion bound.');

        end

        r = r + norm(P(1:3,4));
        body = body.Parent;

        assert(~isempty(body), ...
            'Broken robot parent chain.');

    end
end

% Shared joints cannot change the relative separation
% of two bodies.

model.pairs = zeros(0,2);
model.pairRadius = zeros(0, config.numJoints);

for i = 1:n
    for j = i+1:n

        if ~model.hasGeometry(i) || ~model.hasGeometry(j)
            continue;
        end

        skip = any( ...
            (string(config.skippedBodyPairs(:,1)) == names(i) & ...
             string(config.skippedBodyPairs(:,2)) == names(j)) | ...
            (string(config.skippedBodyPairs(:,1)) == names(j) & ...
             string(config.skippedBodyPairs(:,2)) == names(i)));

        if skip
            continue;
        end

        b = model.radius(i,:) + model.radius(j,:);

        b(model.ancestors(i,:) & ...
          model.ancestors(j,:)) = 0;

        model.pairs(end+1,:) = [i,j];
        model.pairRadius(end+1,:) = b;

    end
end

assert(~isempty(model.pairs) && ...
    all(isfinite(model.pairRadius(:))), ...
    'No valid collision-pair motion bounds.');

end


function r = objectRadius(g)

% Enclosing sphere centered at the body origin.

T = g.Pose;

switch class(g)

    case 'collisionMesh'
        r = max(vecnorm(double(g.Vertices),2,2));

    case 'collisionBox'
        r = norm([g.X g.Y g.Z])/2;

    case 'collisionSphere'
        r = g.Radius;

    case 'collisionCylinder'
        r = hypot(g.Radius, g.Length/2);

    case 'collisionCapsule'
        r = g.Radius + g.Length/2;

    otherwise
        error('Panda:UnknownGeometry', ...
            'Unsupported collision geometry: %s', class(g));

end

r = double(r) + norm(double(T(1:3,4)));

assert(isscalar(r) && isfinite(r) && r >= 0, ...
    'Invalid collision geometry radius.');

end


function radii = exportedRadii(robot, bodies, hasGeometry)

% Export and read actual robot collision geometry.

root = tempname;
mkdir(root);

cleanup = onCleanup(@() rmdir(root,'s')); %#ok<NASGU>

% MATLAB R2024a requires a filename without a path
% when ExportMesh is enabled.

exportToFolder(robot, root);

% Extract exported mesh packages.

zips = dir(fullfile(root,'**','*.zip'));

for k = 1:numel(zips)

    unzip(fullfile(zips(k).folder, ...
        zips(k).name), root);

end

urdfs = dir(fullfile(root,'**','*.urdf'));

assert(~isempty(urdfs), ...
    'Export did not produce a URDF.');

radii = zeros(numel(bodies),1);
lastError = [];

for u = 1:numel(urdfs)

    try

        path = fullfile(urdfs(u).folder, ...
            urdfs(u).name);

        doc = xmlread(path);
        links = doc.getElementsByTagName('link');

        for i = 1:numel(bodies)

            r = 0;
            count = 0;

            for j = 0:links.getLength-1

                link = links.item(j);

                if ~strcmp(char(link.getAttribute('name')), ...
                        bodies{i}.Name)
                    continue;
                end

                collisions = ...
                    link.getElementsByTagName('collision');

                count = collisions.getLength;

                for k = 0:count-1

                    col = collisions.item(k);

                    origin = ...
                        col.getElementsByTagName('origin');

                    offset = 0;

                    if origin.getLength > 0
                        offset = norm(attrVector( ...
                            origin.item(0),'xyz',[0 0 0]));
                    end

                    geo = col.getElementsByTagName('geometry');

                    assert(geo.getLength == 1, ...
                        'Invalid collision geometry tag.');

                    g = geo.item(0);

                    mesh = g.getElementsByTagName('mesh');
                    box = g.getElementsByTagName('box');
                    sphere = g.getElementsByTagName('sphere');
                    cyl = g.getElementsByTagName('cylinder');

                    if mesh.getLength == 1

                        m = mesh.item(0);

                        scale = attrVector(m,'scale',[1 1 1]);

                        filename = char( ...
                            m.getAttribute('filename'));

                        file = resolveMesh(filename, ...
                            urdfs(u).folder, root);

                        [~,~,ext] = fileparts(file);

                        if strcmpi(ext,'.stl')

                            tr = stlread(file);
                            v = tr.Points;

                        elseif strcmpi(ext,'.obj')

                            lines = readlines(file);
                            lines = strtrim(lines);

                            lines = lines( ...
                                startsWith(lines,"v ") | ...
                                startsWith(lines,"v"+char(9)));

                            v = zeros(numel(lines),3);

                            for a = 1:numel(lines)

                                xyz = sscanf(char( ...
                                    extractAfter(lines(a),1)), ...
                                    '%f');

                                assert(numel(xyz)==3, ...
                                    'Unsupported OBJ vertex.');

                                v(a,:) = xyz(:)';

                            end

                        else

                            error('Panda:MeshFormat', ...
                                'Unsupported exported mesh format: %s', ...
                                ext);

                        end

                        assert(~isempty(v) && ...
                            size(v,2)==3 && ...
                            all(isfinite(v(:))), ...
                            'Invalid exported collision mesh.');

                        local = max(vecnorm( ...
                            double(v).*scale,2,2));

                    elseif box.getLength == 1

                        local = norm(attrVector( ...
                            box.item(0),'size',[]))/2;

                    elseif sphere.getLength == 1

                        local = str2double(char( ...
                            sphere.item(0).getAttribute('radius')));

                    elseif cyl.getLength == 1

                        local = hypot( ...
                            str2double(char( ...
                            cyl.item(0).getAttribute('radius'))), ...
                            str2double(char( ...
                            cyl.item(0).getAttribute('length')))/2);

                    else

                        error('Panda:Geometry', ...
                            'Unsupported exported collision geometry.');

                    end

                    assert(isfinite(local) && local >= 0, ...
                        'Invalid exported geometry.');

                    r = max(r, local + offset);

                end

                break;

            end

            assert((count>0)==hasGeometry(i) && ...
                count==numel(bodies{i}.Collisions), ...
                ['Exported collision geometry count does not ' ...
                 'match loaded body: %s'], bodies{i}.Name);

            radii(i) = r;

        end

        return;

    catch err

        lastError = err;

    end
end

rethrow(lastError);

end


function exportToFolder(robot, root)

% Export in the temporary directory and automatically
% restore the original MATLAB working directory.

oldFolder = pwd;

restoreFolder = onCleanup(@() cd(oldFolder)); %#ok<NASGU>

cd(root);

exportrobot(robot, ...
    'OutputFileName','panda.urdf', ...
    'ExportMesh',true);

end


function v = attrVector(node, key, default)

s = char(node.getAttribute(key));

if isempty(s)
    v = default;
else
    v = sscanf(s,'%f')';
end

assert(numel(v)==3 && all(isfinite(v)), ...
    'Invalid URDF vector: %s', key);

end


function file = resolveMesh(name, folder, root)

name = strrep(name,'\','/');
name = regexprep(name,'^file://','');

file = name;

if isfile(file)
    return;
end

file = fullfile(folder,name);

if isfile(file)
    return;
end

[~,stem,ext] = fileparts(name);

matches = dir(fullfile(root,'**',[stem ext]));

if ~isempty(matches)
    paths = string(fullfile({matches.folder}, {matches.name}));
    paths = replace(paths, char(92), "/");
    requested = replace(string(name), char(92), "/");
    matches = matches(endsWith(paths, "/" + requested, 'IgnoreCase', ispc));
end
assert(numel(matches)==1, ...
    'Cannot uniquely resolve exported mesh: %s', name);

file = fullfile(matches(1).folder, matches(1).name);

end
