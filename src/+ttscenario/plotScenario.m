function ax = plotScenario(sequence, ax)
%PLOTSCENARIO Plot projected truth, detections and clutter in measurement space.
%   AX = ttscenario.plotScenario(S) creates a figure. With (S,AX) the
%   supplied axes are replaced. Oracle IDs identify clutter for evaluation.
%   Unsupported sequences or invalid axes raise an error.

ttscenario.validateSequence(sequence);
if nargin < 2
    ax = axes('Parent', figure('Color','white'));
elseif ~isscalar(ax) || ~isgraphics(ax,'axes')
    error('ttscenario:InvalidAxes', 'Provide one axes handle.');
end
H = [eye(2) zeros(2)];
if isfield(sequence,'sensor')
    H = sequence.sensor.H;
end
name = "Point targets";
if isfield(sequence.meta,'config') && isfield(sequence.meta.config,'name')
    name = replace(string(sequence.meta.config.name),'_',' ');
    name = upper(extractBefore(name,2)) + extractAfter(name,1);
end
cla(ax, 'reset');
hold(ax, 'on');
Z = [sequence.measurements{:}];
sources = [sequence.oracle{:}];
plot(ax, Z(1,sources==0), Z(2,sources==0), '.', 'Color', [0.63 0.67 0.70], ...
    'MarkerSize', 6, 'DisplayName', 'Clutter');
plot(ax, Z(1,sources>0), Z(2,sources>0), 'o', 'Color', [0.26 0.37 0.41], ...
    'LineStyle', 'none', 'MarkerSize', 3.8, 'DisplayName', 'Detections');
truth = [sequence.truth{:}];
ids = unique([truth.id], 'stable');
palette = [0.03 0.35 0.63; 0.84 0.33 0.10; 0.10 0.51 0.37; 0.52 0.29 0.64; ...
           0.66 0.46 0.08; 0.12 0.52 0.60; 0.64 0.28 0.39; 0.33 0.41 0.23];
for j = 1:numel(ids)
    samples = truth([truth.id] == ids(j));
    path = H*[samples.x];
    color = palette(mod(j-1,size(palette,1))+1,:);
    plot(ax, path(1,:), path(2,:), '-', 'Color', color, 'LineWidth', 1.8, ...
        'DisplayName', sprintf('Truth %d', ids(j)));
    plot(ax, path(1,end), path(2,end), '.', 'Color', color, 'MarkerSize', 12, ...
        'HandleVisibility','off');
end
axis(ax, 'equal');
grid(ax, 'on');
box(ax, 'off');
ax.Color = 'white';
ax.GridAlpha = 0.12;
ax.FontSize = 10;
ax.TickDir = 'out';
ax.Toolbar.Visible = 'off';
if isequal(H, [eye(2) zeros(2)])
    xlabel(ax, 'x (m)');
    ylabel(ax, 'y (m)');
else
    xlabel(ax, 'Measurement coordinate 1 (m)');
    ylabel(ax, 'Measurement coordinate 2 (m)');
end
title(ax, name, 'Interpreter', 'none');
subtitle(ax, sprintf('%d scans   |   t = %g to %g s', ...
    numel(sequence.time), sequence.time(1), sequence.time(end)));
lgd = legend(ax, 'show', 'Location', 'southoutside', 'Orientation', 'horizontal');
lgd.NumColumns = min(4, numel(ids)+2);
lgd.Box = 'off';
hold(ax, 'off');
end
