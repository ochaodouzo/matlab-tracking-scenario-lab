function sequence = example_dense_birth()
%EXAMPLE_DENSE_BIRTH Eight Bernoulli birth opportunities, seed 73.
%   S = example_dense_birth() returns the full sequence. Call without
%   output to plot. Generation or graphics errors propagate.
sequence = showPreset("dense_birth", 73, nargout == 0);
end
