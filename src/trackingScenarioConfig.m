function cfg = trackingScenarioConfig(preset)
%TRACKINGSCENARIOCONFIG Editable 2-D point-target scenario configuration.
%   CFG = TRACKINGSCENARIOCONFIG(NAME) accepts straight, crossing, maneuver,
%   or dense_birth. With no input the default is crossing. An unknown name
%   raises ttscenario:UnknownScenario. See docs/spec.md for units and timing.

if nargin == 0
    preset = "crossing";
end
if ~(isStringScalar(preset) || (ischar(preset) && isrow(preset)))
    error('ttscenario:UnknownScenario', 'Provide one scenario name.');
end
preset = string(preset);
cfg.configVersion = "0.1.0";
cfg.name = preset;
cfg.numSteps = 80;
cfg.dt = 1;
cfg.accelStd = 0;
cfg.Pd = 0.9;
cfg.H = [eye(2) zeros(2)];
cfg.R = [16 2; 2 9];
cfg.fov = [0 600 0 400];
cfg.clutterBounds = cfg.fov;
cfg.clutterRate = 4;

switch preset
    case "straight"
        cfg.targets = candidate(1, [65; 90; 5; 1.7], 1, []);
    case "crossing"
        cfg.targets = [candidate(1, [60; 80; 6; 3], 1, []), ...
                       candidate(2, [540; 80; -6; 3], 1, [])];
    case "maneuver"
        cfg.targets = candidate(1, [55; 65; 5; 0], 1, []);
        cfg.targets.accelerationSchedule = [17 0 0.45; 32 -0.22 0; ...
                                            44 0 -0.45; 61 0 0];
        cfg.accelStd = [0.04; 0.06];
    case "dense_birth"
        births = [1 1 10 16 28 32 39 48];
        last = {48, 65, 61, 75, 70, [], [], []};
        states = [35 565 50 545 120 400 70 530; ...
                  65 320 310 90 45 350 190 220; ...
                  5 -5 4 -4 4 -3 5 -5; ...
                  2 -2 -2 2 3 -3 0 -1];
        for j = 1:numel(births)
            cfg.targets(j) = candidate(j, states(:,j), births(j), last{j});
            cfg.targets(j).birthProbability = 0.9;
            cfg.targets(j).survivalProbability = 0.99;
        end
        cfg.targets(1).birthProbability = 1;
        cfg.targets(1).Pd = 0.65;
        cfg.accelStd = 0.06;
        cfg.clutterRate = 10;
    otherwise
        error('ttscenario:UnknownScenario', 'Unknown preset "%s".', preset);
end
end

function target = candidate(id, x0, birthStep, deathStep)
target = struct('id', id, 'x0', x0, 'birthStep', birthStep, ...
    'deathStep', deathStep, 'birthProbability', 1, 'survivalProbability', 1, ...
    'Pd', [], 'accelerationSchedule', zeros(0,3));
end
