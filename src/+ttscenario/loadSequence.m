function sequence = loadSequence(filename)
%LOADSEQUENCE Import an evaluation sequence from a MAT file.
%   S = ttscenario.loadSequence(FILE) reads only the variable sequence and
%   checks schema, dimensions, finite values and per-scan oracle consistency.
%   Malformed or unsupported input raises an error. See TrackingSequence-v1.

if ~(isStringScalar(filename) || (ischar(filename) && isrow(filename))) || ~isfile(filename)
    error('ttscenario:InputFile', 'Provide the path of an existing MAT file.');
end
variables = whos('-file', filename);
if ~ismember('sequence', {variables.name})
    error('ttscenario:InputFile', 'The MAT file must contain a variable named sequence.');
end
data = load(filename, 'sequence');
sequence = data.sequence;
ttscenario.validateSequence(sequence);
end
