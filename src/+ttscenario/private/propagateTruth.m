function x = propagateTruth(x, model, schedule, interval, stream)
% The command indexed by interval k acts between scans k and k+1.
acceleration = model.accelStd .* randn(stream,2,1);
row = find(schedule(:,1) <= interval, 1, 'last');
if ~isempty(row)
    acceleration = acceleration + schedule(row,2:3).';
end
x = model.F*x + model.G*acceleration;
if any(~isfinite(x))
    error('ttscenario:NumericRange', 'State propagation exceeded the finite numeric range.');
end
end
