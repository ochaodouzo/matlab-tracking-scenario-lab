function sequence = example_crossing()
%EXAMPLE_CROSSING Two sources with identical true positions at scan 41.
%   S = example_crossing() returns seed 42 without plotting. Calling
%   without output plots it. Generation or graphics errors propagate.
sequence = showPreset("crossing", 42, nargout == 0);
end
