function [motion, noiseRoot] = validateScenarioConfig(cfg)
%VALIDATESCENARIOCONFIG Check a v0.1.0 config and prepare its numeric factors.
%   ttscenario.validateScenarioConfig(CFG) checks all sensor, motion and
%   lifecycle fields. Optional outputs are the CV model and L with L*L'=R
%   to floating-point tolerance. Invalid input raises a descriptive error.

required = {'configVersion','name','numSteps','dt','accelStd','Pd','H', ...
    'R','fov','clutterBounds','clutterRate','targets'};
require(isstruct(cfg) && isscalar(cfg) && all(isfield(cfg, required)), ...
    'The configuration must be a scalar struct with all fields in docs/spec.md.');
require(textScalar(cfg.configVersion) && string(cfg.configVersion) == "0.1.0", ...
    'Unsupported configVersion. Expected 0.1.0.');
require(textScalar(cfg.name), 'name must be nonempty text.');
require(positiveIndex(cfg.numSteps), 'numSteps must be a positive integer.');
motion = ttscenario.makeMotionModelCV(cfg.dt, cfg.accelStd);
require(isfinite((cfg.numSteps-1)*cfg.dt), 'The time horizon must be finite.');
require(probability(cfg.Pd), 'Pd must be in [0,1].');
require(finiteDouble(cfg.H) && isequal(size(cfg.H), [2 4]), 'H must be finite 2-by-4.');
noiseRoot = covarianceRoot(cfg.R);
rectangleArea(cfg.fov, 'fov');
area = rectangleArea(cfg.clutterBounds, 'clutterBounds');
require(finiteDouble(cfg.clutterRate) && isscalar(cfg.clutterRate) && ...
    cfg.clutterRate >= 0 && isfinite(cfg.clutterRate/area), ...
    'clutterRate and the resulting uniform intensity must be finite and nonnegative.');
[~, maxElements] = computer;
require(cfg.clutterRate <= floor(maxElements/2), ...
    'The expected 2-by-N clutter array exceeds the platform array size limit.');

targets = cfg.targets;
require(isstruct(targets) && (isvector(targets) || isempty(targets)), ...
    'targets must be a vector of candidate structs or an empty struct array.');
if isempty(targets)
    return
end
fields = {'id','x0','birthStep','deathStep','birthProbability', ...
    'survivalProbability','Pd','accelerationSchedule'};
require(all(isfield(targets, fields)), 'A candidate is missing a lifecycle or motion field.');
for j = 1:numel(targets)
    t = targets(j);
    require(positiveIndex(t.id), 'targets(%d).id must be a positive integer.', j);
    require(finiteDouble(t.x0) && isequal(size(t.x0), [4 1]), ...
        'targets(%d).x0 must be a finite 4-by-1 state.', j);
    require(positiveIndex(t.birthStep), 'targets(%d).birthStep must be a positive integer.', j);
    require(isequal(t.deathStep, []) || ...
        (positiveIndex(t.deathStep) && t.deathStep >= t.birthStep), ...
        'targets(%d).deathStep must be empty or an integer at or after birth.', j);
    require(probability(t.birthProbability) && probability(t.survivalProbability), ...
        'targets(%d) has a birth or survival probability outside [0,1].', j);
    require(isequal(t.Pd, []) || probability(t.Pd), 'targets(%d).Pd must be empty or in [0,1].', j);
    commands = t.accelerationSchedule;
    require(finiteDouble(commands) && ismatrix(commands) && size(commands,2) == 3, ...
        'targets(%d).accelerationSchedule must have three finite columns.', j);
    steps = commands(:,1);
    require(all(steps >= 1 & steps <= flintmax & steps == fix(steps)) && all(diff(steps) > 0), ...
        'targets(%d) command scan numbers must be strictly increasing positive integers.', j);
end
require(numel(unique([targets.id])) == numel(targets), 'Target IDs must be unique.');
end

function L = covarianceRoot(R)
require(finiteDouble(R) && isequal(size(R), [2 2]), 'R must be finite 2-by-2.');
tol = 64*eps(max(abs(R(:))));
require(max(abs(R(:)-reshape(R.',[],1))) <= tol, 'R must be symmetric.');
R = R/2 + R.'/2;
[L, flag] = chol(R, 'lower');
if flag ~= 0
    [V, d] = eig(R, 'vector');
    require(all(d >= -tol), 'R must be positive semidefinite.');
    L = V*diag(sqrt(max(0,d)));
end
end

function area = rectangleArea(b, name)
require(finiteDouble(b) && isequal(size(b), [1 4]) && b(1) < b(2) && b(3) < b(4), ...
    '%s must be [xmin xmax ymin ymax] with positive side lengths.', name);
area = (b(2)-b(1)) * (b(4)-b(3));
require(isfinite(area) && area > 0, '%s must have positive, finite area.', name);
end

function tf = finiteDouble(x)
tf = isa(x, 'double') && isreal(x) && ~issparse(x) && all(isfinite(x(:)));
end

function tf = positiveIndex(x)
tf = finiteDouble(x) && isscalar(x) && x >= 1 && x <= flintmax && x == fix(x);
end

function tf = probability(x)
tf = finiteDouble(x) && isscalar(x) && x >= 0 && x <= 1;
end

function tf = textScalar(x)
tf = (isStringScalar(x) && ~ismissing(x) && strlength(x) > 0) || ...
    (ischar(x) && isrow(x) && ~isempty(x));
end

function require(ok, message, varargin)
if ~ok
    error('ttscenario:InvalidConfig', message, varargin{:});
end
end
