function sequence = showPreset(name, seed, draw)
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src'));
sequence = ttscenario.generate(trackingScenarioConfig(name), seed);
if draw
    ttscenario.plotScenario(sequence);
end
end
