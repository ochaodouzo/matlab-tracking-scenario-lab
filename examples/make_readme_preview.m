function make_readme_preview(filename, preset)
%MAKE_README_PREVIEW Export a crossing or maneuver demo as an animated GIF.
%   make_readme_preview(FILE) writes the crossing demo to FILE.
%   make_readme_preview(FILE, "maneuver") uses the maneuver example.
%   With no filename or an empty string, the GIF is saved under outputs/
%   using the preset name. Graphics and filesystem errors propagate.

arguments
    filename (1,1) string = ""
    preset (1,1) string {mustBeMember(preset, ["crossing", "maneuver"])} = "crossing"
end

root = fileparts(fileparts(mfilename('fullpath')));
if filename == ""
    filename = fullfile(root, 'outputs', preset + ".gif");
end
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src'));
if preset == "maneuver"
    s = example_maneuver();
else
    s = example_crossing();
end
folder = fileparts(filename);
if strlength(folder) > 0 && ~isfolder(folder)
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
