function z = sampleMeasurement(states, H, noiseRoot, stream)
% One independent Gaussian draw per detected source, also for singular R.
z = H*states + noiseRoot*randn(stream,2,size(states,2));
if any(~isfinite(z), 'all')
    error('ttscenario:NumericRange', 'The sensor map or noise exceeded the finite numeric range.');
end
end
