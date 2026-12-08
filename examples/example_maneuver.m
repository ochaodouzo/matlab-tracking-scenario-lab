function sequence = example_maneuver()
%EXAMPLE_MANEUVER Piecewise acceleration commands with process noise, seed 17.
%   S = example_maneuver() returns the sequence. Call without output to
%   plot the change of course. Generation or graphics errors propagate.
sequence = showPreset("maneuver", 17, nargout == 0);
end
