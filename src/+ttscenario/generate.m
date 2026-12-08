function sequence = generate(cfg, seed)
%GENERATE Simulate a reproducible TrackingSequence-v1 point-target sequence.
%   S = ttscenario.generate(CFG,SEED) accepts a trackingScenarioConfig
%   struct and an integer seed in [0,2^32-1]. S contains time, measurements,
%   truth, oracle, public sensor parameters and replay metadata. Invalid
%   configurations or seeds raise an error. The global RNG is untouched.

[motion, noiseRoot] = ttscenario.validateScenarioConfig(cfg);
if ~isa(seed,'double') || ~isreal(seed) || issparse(seed) || ~isscalar(seed) || ~isfinite(seed) || ...
        seed ~= fix(seed) || seed < 0 || seed > 2^32-1
    error('ttscenario:InvalidSeed', 'seed must be an integer double in [0,2^32-1].');
end
[streams, streamInfo] = makeStreams(seed);
b = cfg.clutterBounds;
sensor = struct('H', cfg.H, 'R', cfg.R, 'Pd', cfg.Pd, 'fov', cfg.fov, ...
    'clutterBounds', b, 'clutterRate', cfg.clutterRate, ...
    'clutterIntensity', cfg.clutterRate/((b(2)-b(1))*(b(4)-b(3))));
sequence.meta = struct('schemaVersion', "1.0", 'generatorVersion', "0.1.0", ...
    'frame', "Cartesian2D", 'stateLayout', "[px; py; vx; vy]", ...
    'units', struct('position',"m",'time',"s",'velocity',"m/s",'measurement',"m"), ...
    'measurementDimension', 2, 'seed', seed, 'randomStreams', streamInfo, 'config', cfg);
sequence.sensor = sensor;
sequence.time = (0:cfg.numSteps-1)*cfg.dt;
sequence.measurements = cell(1, cfg.numSteps);
sequence.truth = cell(1, cfg.numSteps);
sequence.oracle = cell(1, cfg.numSteps);

targets = cfg.targets;
n = numel(targets);
alive = false(1,n);
states = zeros(4,n);
ids = zeros(1,n);
pd = repmat(cfg.Pd, 1, n);
for j = 1:n
    ids(j) = targets(j).id;
    if ~isempty(targets(j).Pd)
        pd(j) = targets(j).Pd;
    end
end
record = struct('id', 0, 'x', zeros(4,1));
for k = 1:cfg.numSteps
    [alive, newborn] = sampleBirthDeath(targets, alive, k, streams.lifecycle);
    active = find(alive);
    truth = repmat(record, 1, numel(active));
    for i = 1:numel(active)
        j = active(i);
        if newborn(j)
            states(:,j) = targets(j).x0;
        else
            states(:,j) = propagateTruth(states(:,j), motion, ...
                targets(j).accelerationSchedule, k-1, streams.motion);
        end
        truth(i).id = ids(j);
        truth(i).x = states(:,j);
    end
    seen = sampleDetection(states(:,active), pd(active), cfg.fov, streams.detection);
    detected = active(seen);
    hits = sampleMeasurement(states(:,detected), cfg.H, noiseRoot, streams.measurement);
    clutter = samplePoissonClutter(cfg.clutterRate, b, streams.clutter);
    points = [hits, clutter];
    sources = [ids(detected), zeros(1,size(clutter,2))];
    order = randperm(streams.permutation, numel(sources));
    sequence.measurements{k} = points(:,order);
    sequence.oracle{k} = reshape(sources(order), 1, []);
    sequence.truth{k} = truth;
end
end

function [streams, info] = makeStreams(seed)
names = {'lifecycle','motion','detection','measurement','clutter','permutation'};
info.generator = "mrg32k3a";
info.normalTransform = "Inversion";
for j = 1:numel(names)
    s = RandStream('mrg32k3a', 'Seed', seed, 'NormalTransform', 'Inversion');
    s.Substream = j;
    streams.(names{j}) = s;
    info.substreams.(names{j}) = j;
end
end
