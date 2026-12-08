function sequence = example_straight()
%EXAMPLE_STRAIGHT One target with a constant known velocity, seed 7.
%   S = example_straight() returns all frames without opening a figure.
%   Call without output to plot. Generation or graphics errors propagate.
sequence = showPreset("straight", 7, nargout == 0);
end
