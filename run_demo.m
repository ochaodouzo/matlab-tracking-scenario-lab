function sequence = run_demo(outputDir)
%RUN_DEMO Generate a crossing sequence and export its MAT file and PNG.
%   S = RUN_DEMO() writes to outputs/ next to this file. S = RUN_DEMO(DIR)
%   writes to DIR. A filesystem or graphics error is propagated to the caller.

root = fileparts(mfilename('fullpath'));
if nargin == 0
    outputDir = fullfile(root, 'outputs');
end
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root, 'src'));
cfg = trackingScenarioConfig("crossing");
sequence = ttscenario.generate(cfg, 42);
if ~isfolder(outputDir)
    [ok, msg] = mkdir(outputDir);
    assert(ok, 'ttscenario:OutputDirectory', '%s', msg);
end
save(fullfile(outputDir, 'demo_sequence.mat'), 'sequence', '-v7');
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [50 50 900 600]);
closeFigure = onCleanup(@() close(fig));
ax = axes('Parent', fig);
ttscenario.plotScenario(sequence, ax);
exportgraphics(ax, fullfile(outputDir, 'crossing.png'), ...
    'Resolution', 140, 'BackgroundColor', 'white');
fprintf('Generated %d scans. MAT file and PNG saved in %s\n', ...
    numel(sequence.time), outputDir);
end
