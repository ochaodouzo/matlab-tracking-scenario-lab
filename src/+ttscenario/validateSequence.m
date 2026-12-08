function validateSequence(s)
%VALIDATESEQUENCE Validate a Cartesian TrackingSequence-v1 evaluation sequence.
%   ttscenario.validateSequence(S) checks time, units, set shapes and that
%   every positive oracle ID represents one detection of a live target.
%   Invalid or unsupported input raises ttscenario:InvalidSequence.

check(isstruct(s) && isscalar(s) && all(isfield(s, ...
    {'meta','time','measurements','truth','oracle'})), 'Missing sequence fields.');
m = s.meta;
check(isstruct(m) && isscalar(m) && all(isfield(m, ...
    {'schemaVersion','frame','stateLayout','units'})), 'Missing metadata.');
check(textEquals(m.schemaVersion, "1.0") && textEquals(m.frame, "Cartesian2D") && ...
    textEquals(m.stateLayout, "[px; py; vx; vy]"), 'Unsupported schema, frame or state layout.');
check(isstruct(m.units) && isscalar(m.units) && all(isfield(m.units, {'position','time'})) && ...
    textEquals(m.units.position,"m") && textEquals(m.units.time,"s"), 'Expected metres and seconds.');
if isfield(m, 'measurementDimension')
    check(isequal(m.measurementDimension, 2), 'Expected 2-D measurements.');
end
if isfield(s, 'sensor')
    check(isstruct(s.sensor) && isscalar(s.sensor) && isfield(s.sensor,'H') && ...
        finiteArray(s.sensor.H) && isequal(size(s.sensor.H),[2 4]), 'Expected a 2-by-4 sensor.H.');
end
check(finiteArray(s.time) && isrow(s.time) && ~isempty(s.time) && ...
    all(diff(s.time) > 0), 'Time must be a finite, strictly increasing row.');
K = numel(s.time);
for name = {'measurements','truth','oracle'}
    frames = s.(name{1});
    check(iscell(frames) && isequal(size(frames),[1 K]), '%s must be a 1-by-K cell.', name{1});
end
for k = 1:K
    Z = s.measurements{k};
    sources = s.oracle{k};
    truth = s.truth{k};
    check(finiteArray(Z) && ismatrix(Z) && size(Z,1)==2, 'Invalid measurements at scan %d.', k);
    check(finiteArray(sources) && isequal(size(sources),[1 size(Z,2)]) && ...
        all(sources >= 0 & sources <= flintmax & sources == fix(sources)), ...
        'Invalid oracle row at scan %d.', k);
    check(isstruct(truth) && isrow(truth) && all(isfield(truth,{'id','x'})), ...
        'Invalid truth struct row at scan %d.', k);
    for j = 1:numel(truth)
        id = truth(j).id;
        check(finiteArray(id) && isscalar(id) && id >= 1 && id <= flintmax && id == fix(id) && ...
            finiteArray(truth(j).x) && isequal(size(truth(j).x),[4 1]), ...
            'Invalid truth ID or state at scan %d.', k);
    end
    ids = [truth.id];
    hits = sources(sources > 0);
    check(numel(unique(ids)) == numel(ids) && numel(unique(hits)) == numel(hits) && ...
        all(ismember(hits,ids)), 'Duplicate or unknown source at scan %d.', k);
end
end

function yes = finiteArray(x)
yes = isa(x,'double') && isreal(x) && ~issparse(x) && all(isfinite(x(:)));
end

function yes = textEquals(x, expected)
yes = ((isStringScalar(x) && ~ismissing(x)) || (ischar(x) && isrow(x))) && string(x) == expected;
end

function check(condition, message, varargin)
if ~condition
    error('ttscenario:InvalidSequence', message, varargin{:});
end
end
