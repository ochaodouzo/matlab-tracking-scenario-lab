function report = checkStatistics()
%CHECKSTATISTICS Audit a fixed-seed, stationary-target calibration experiment.
%   REPORT = ttscenario.checkStatistics() returns metadata and a table of
%   observed values against predeclared five-standard-error tolerances.
%   A failed comparison is recorded in Passed. An unusable sample raises
%   ttscenario:InsufficientSample. No GUI or optional toolbox is used.

cfg = trackingScenarioConfig("straight");
cfg.numSteps = 5000;
cfg.targets.x0 = [300; 200; 0; 0];
cfg.Pd = 0.72;
cfg.R = [16 3; 3 9];
cfg.clutterRate = 4;
seed = 271828;
s = ttscenario.generate(cfg, seed);
Z = [s.measurements{:}];
sources = [s.oracle{:}];
counts = cellfun(@(ids) nnz(ids == 0), s.oracle);
residual = Z(:,sources>0) - cfg.H*cfg.targets.x0;
clutter = Z(:,sources==0);
K = cfg.numSteps;
M = size(residual,2);
C = size(clutter,2);
if M < 2 || C == 0
    error('ttscenario:InsufficientSample', 'Expected at least two detections and some clutter.');
end
lambda = cfg.clutterRate;
p0 = exp(-lambda);
% Four count checks, four quadrants, two means and three covariance entries.
rows = repmat(comparison("",0,0,0,0),13,1);
rows(1:4) = [comparison("Detection probability",K,cfg.Pd,M/K,sqrt(cfg.Pd*(1-cfg.Pd)/K)); ...
    comparison("Clutter count mean",K,lambda,mean(counts),sqrt(lambda/K)); ...
    comparison("Clutter count variance",K,lambda,var(counts),sqrt(lambda/K+2*lambda^2/(K-1))); ...
    comparison("Empty clutter fraction",K,p0,mean(counts==0),sqrt(p0*(1-p0)/K))];
center = (cfg.clutterBounds([1 3]) + cfg.clutterBounds([2 4]))/2;
quadrant = 1 + (clutter(1,:) >= center(1)) + 2*(clutter(2,:) >= center(2));
for q = 1:4
    rows(4+q) = comparison("Clutter quadrant " + q, C, 0.25, mean(quadrant==q), sqrt(0.25*0.75/C));
end
sampleCov = cov(residual.');
next = 9;
for i = 1:2
    rows(next) = comparison("Noise mean " + i + " (m)",M,0,mean(residual(i,:)),sqrt(cfg.R(i,i)/M));
    next = next + 1;
    for j = i:2
        se = sqrt((cfg.R(i,i)*cfg.R(j,j)+cfg.R(i,j)^2)/(M-1));
        rows(next) = comparison(sprintf('Noise covariance %d,%d (m^2)',i,j), ...
            M,cfg.R(i,j),sampleCov(i,j),se);
        next = next + 1;
    end
end
report.seed = seed;
report.config = cfg;
report.numDetections = M;
report.numClutter = C;
report.sigmaMultiplier = 5;
report.checks = struct2table(rows(:));
end

function row = comparison(name, n, expected, observed, standardError)
tolerance = 5*standardError;
row = struct('Check',string(name),'N',n,'Expected',expected,'Observed',observed, ...
    'Tolerance',tolerance,'Passed',abs(observed-expected) <= tolerance);
end
