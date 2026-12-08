function model = makeMotionModelCV(dt, accelStd)
%MAKEMOTIONMODELCV Build a discrete constant-velocity model for [px;py;vx;vy].
%   M = ttscenario.makeMotionModelCV(DT,SIGMA) returns F, G, Q, accelStd.
%   DT is in seconds. SIGMA is a scalar or a 2-by-1 vector in m/s^2.
%   Invalid dimensions, values or unrepresentable matrices raise an error.

validateattributes(dt, {'double'}, {'real','finite','nonsparse','scalar','positive'});
validateattributes(accelStd, {'double'}, {'real','finite','nonsparse','nonnegative'});
if isscalar(accelStd)
    accelStd = repmat(accelStd, 2, 1);
elseif ~isequal(size(accelStd), [2 1])
    error('ttscenario:InvalidMotion', 'accelStd must be a scalar or a 2-by-1 vector.');
end
model.F = [eye(2), dt*eye(2); zeros(2), eye(2)];
model.G = [0.5*dt^2*eye(2); dt*eye(2)];
model.accelStd = accelStd;
noise = model.G*diag(accelStd);
model.Q = noise*noise.';
if any(~isfinite(model.Q), 'all') || any(~isfinite(model.G), 'all')
    error('ttscenario:InvalidMotion', 'Motion matrices exceed the finite numeric range.');
end
end
