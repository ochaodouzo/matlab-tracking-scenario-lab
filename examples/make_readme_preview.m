function make_readme_preview(filename)
%MAKE_README_PREVIEW Export sixteen snapshots of the bundled crossing demo.
%   make_readme_preview(FILE) writes a GIF. With no input the path is
%   outputs/crossing.gif. Graphics and filesystem errors propagate.

root = fileparts(fileparts(mfilename('fullpath')));
if nargin == 0
    filename = fullfile(root,'outputs','crossing.gif');
end
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src'));
s = ttscenario.generate(trackingScenarioConfig("crossing"), 42);
folder = fileparts(filename);
if ~isempty(folder) && ~isfolder(folder)
    mkdir(folder);
end
fig = figure('Visible','off','Color','white','Position',[50 50 700 480]);
closeFigure = onCleanup(@() close(fig));
ax = axes('Parent',fig);
for k = 5:5:numel(s.time)
    view = s;
    view.time = s.time(1:k);
    view.measurements = s.measurements(1:k);
    view.truth = s.truth(1:k);
    view.oracle = s.oracle(1:k);
    ttscenario.plotScenario(view, ax);
    axis(ax, [-10 610 -10 410]);
    exportgraphics(ax, filename, 'Append', k > 5, 'Resolution', 90, 'BackgroundColor','white');
end
end
