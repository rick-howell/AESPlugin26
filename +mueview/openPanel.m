function [figureHandle, parts] = openPanel(plugin)
%OPENPANEL Opens MUE's panel: the plug-in's own window in MATLAB.
%   [figureHandle, parts] = mueview.openPanel(plugin) opens a tall window
%   for one MUE object and keeps it up to date while audio runs through
%   the plug-in. Every control on it sets the plug-in directly.
%
%   The panel from top to bottom:
%     - the title row, with the Bypass switch in the upper right
%     - the band graph: spectrum, bands, Thresholds, Floor and crossovers,
%       all moved with the mouse on the graph (mueview.BandGraph); a click
%       on a band's name solos it. These controls have no knob on the panel.
%     - the main knobs: Upward, Downward, Attack, Release, Output
%     - the analog strip: Saturation, Part Variation, L/R Mismatch, Temp Comp
%     - the Advanced button, which shows or hides the advanced section:
%       Gain per band, crossover resonances, Xover Type, Weighting,
%       Auto Gain, Mute per band and ML Floor
%
%   Input:
%     plugin         MUE object
%
%   Outputs:
%     figureHandle   handle of the window
%     parts          struct for tests and scripts:
%                      graph            the mueview.BandGraph
%                      mainWidgets      cell array of the controls that are always shown
%                      advancedWidgets  cell array of the controls of the advanced section
%                      setAdvanced      function handle; setAdvanced(true) shows
%                                       the advanced section, setAdvanced(false) hides it
%
%   The window exists only in MATLAB (Audio Test Bench, parameterTuner or
%   the command line). A generated VST or Audio Unit shows the control
%   grid of MUE.m instead: MATLAB's generated plug-in window can hold only
%   its stock controls on a grid.
%
%   See also MUE, mueview.BandGraph, mueview.Knob, mueview.BoxSwitch,
%   mueview.Selector, mueview.panelStyle.

style = mueview.panelStyle();
layout = panelLayout();
isAdvanced = false;
activeWidget = [];      % the control that the mouse is dragging, or empty

figureHandle = figure('Name', 'MUE', 'NumberTitle', 'off', 'MenuBar', 'none', ...
    'ToolBar', 'none', 'Resize', 'off', 'Color', style.faceColor, 'Tag', 'MuePanel', ...
    'Units', 'pixels', 'Position', figurePosition(layout, layout.mainHeight));
canvas = axes(figureHandle, 'Units', 'pixels', 'Visible', 'off', 'YDir', 'reverse', ...
    'XLim', [0 layout.width]);
hold(canvas, 'on');
sizeCanvas(layout.mainHeight);

drawFace(canvas, style, layout);
advancedButton = drawAdvancedButton(canvas, style, layout);
graph = mueview.BandGraph(figureHandle, plugin, style, graphPosition(layout, layout.mainHeight));
mainWidgets = createWidgets(canvas, plugin, style, mainSpecs(layout, style));
advancedWidgets = createWidgets(canvas, plugin, style, advancedSpecs(layout));
advancedFrame = drawAdvancedFrame(canvas, style, layout);
showAdvanced(false);

parts.graph = graph;
parts.mainWidgets = mainWidgets;
parts.advancedWidgets = advancedWidgets;
parts.setAdvanced = @showAdvanced;

refreshTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', style.refreshPeriodS, ...
    'TimerFcn', @(~, ~) refreshAll(), 'Name', 'MuePanelTimer');
figureHandle.WindowButtonDownFcn = @(~, ~) pressMouse();
figureHandle.WindowButtonMotionFcn = @(~, ~) moveMouse();
figureHandle.WindowButtonUpFcn = @(~, ~) releaseMouse();
figureHandle.DeleteFcn = @(~, ~) stopRefreshing();
start(refreshTimer);

    function refreshAll()
        % Redraws the graph and every control from the plug-in's present state.
        if ~isvalid(figureHandle) || ~isvalid(plugin)
            stopRefreshing();
            return
        end
        refresh(graph);
        cellfun(@refresh, shownWidgets());
        drawnow limitrate
    end

    function widgets = shownWidgets()
        if isAdvanced
            widgets = [mainWidgets, advancedWidgets];
        else
            widgets = mainWidgets;
        end
    end

    function pressMouse()
        % Finds the control under the mouse and hands the press to it.
        point = canvas.CurrentPoint(1, 1:2);
        isDoubleClick = strcmp(figureHandle.SelectionType, 'open');
        if isInside(point, layout.advancedButton)
            showAdvanced(~isAdvanced);
            return
        end
        candidates = [{graph}, shownWidgets()];
        for k = 1:numel(candidates)
            if isHit(candidates{k}, point)
                activeWidget = candidates{k};
                press(activeWidget, point, isDoubleClick);
                return
            end
        end
    end

    function moveMouse()
        if ~isempty(activeWidget)
            drag(activeWidget, canvas.CurrentPoint(1, 1:2));
        end
    end

    function releaseMouse()
        if ~isempty(activeWidget)
            release(activeWidget);
            activeWidget = [];
        end
    end

    function showAdvanced(isShown)
        % Shows or hides the advanced section. The window grows downward,
        % so its upper edge stays where it is on the screen.
        isAdvanced = isShown;
        if isShown
            height = layout.advancedHeight;
            advancedButton.String = 'ADVANCED  -';
        else
            height = layout.mainHeight;
            advancedButton.String = 'ADVANCED  +';
        end
        upperEdge = figureHandle.Position(2) + figureHandle.Position(4);
        figureHandle.Position = [figureHandle.Position(1), upperEdge - height, layout.width, height];
        sizeCanvas(height);
        setPosition(graph, graphPosition(layout, height));
        cellfun(@(widget) setVisible(widget, isShown), advancedWidgets);
        set(advancedFrame, 'Visible', matlab.lang.OnOffSwitchState(isShown));
        cellfun(@refresh, advancedWidgets);
    end

    function sizeCanvas(height)
        % The canvas covers the whole window, one unit per pixel, y downward.
        canvas.Position = [0 0 layout.width height];
        canvas.YLim = [0 height];
    end

    function stopRefreshing()
        % Called when the window closes, so that no timer is left running.
        if isvalid(refreshTimer)
            stop(refreshTimer);
            delete(refreshTimer);
        end
    end
end

function layout = panelLayout()
%PANELLAYOUT Positions on the panel, in pixels; y is counted from the upper edge.
layout.width          = 540;
layout.mainHeight     = 624;    % height without the advanced section
layout.advancedHeight = 872;    % height with it
layout.margin         = 16;
layout.titleY         = 32;
layout.bypassX        = 436;    % left edge of the Bypass switch, upper right
layout.graph          = [64 70 452 250];      % [left, top, width, height]
layout.hintY          = 356;
layout.knobX          = 66 + 102 * (0:4);     % centers of the five knob columns
layout.knobRadius     = 26;
layout.mainKnobY      = 432;
layout.analog         = [16 498 508 74];      % [left, top, width, height] of the strip
layout.analogSwitchY  = 540;
layout.analogSwitchX  = [34 152 292 416];
layout.advancedButton = [200 584 140 26];     % [left, top, width, height]
layout.advancedFrame  = [16 624 508 232];
layout.advancedKnobY  = 700;
layout.selectorY      = 782;
layout.selectorHeight = 26;
layout.muteY          = 826;
end

function position = figurePosition(layout, height)
%FIGUREPOSITION Window position that puts the panel near the top of the screen.
screen = get(groot, 'ScreenSize');
topGap = 80;        % pixels between the upper edge of the screen and the window
left = max(1, round((screen(3) - layout.width) / 2));
position = [left, screen(4) - topGap - height, layout.width, height];
end

function position = graphPosition(layout, height)
%GRAPHPOSITION Position of the graph's axes for a window of the given height.
%   Figures count y from the lower edge, the layout from the upper edge.
graph = layout.graph;
position = [graph(1), height - graph(2) - graph(4), graph(3), graph(4)];
end

function tf = isInside(point, rect)
%ISINSIDE True when the point is inside rect = [left, top, width, height].
tf = point(1) >= rect(1) && point(1) <= rect(1) + rect(3) && ...
    point(2) >= rect(2) && point(2) <= rect(2) + rect(4);
end

function drawFace(canvas, style, layout)
%DRAWFACE Draws the fixed lettering of the panel and the analog strip.
text(canvas, layout.margin + 8, layout.titleY, 'MUE', 'Color', style.inkColor, ...
    'FontName', style.fontName, 'FontSize', style.titleFontSize, 'FontWeight', 'bold', ...
    'VerticalAlignment', 'middle', 'HitTest', 'off');
text(canvas, layout.bypassX - 16, layout.titleY, ...
    'MULTIBAND UP / DOWN FEEDBACK COMPRESSOR', 'Color', style.dimInkColor, ...
    'FontName', style.fontName, 'FontSize', style.labelFontSize, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', 'HitTest', 'off');
text(canvas, layout.width / 2, layout.hintY, ...
    'drag in a band: threshold  -  click a band''s name: solo  -  drag a line: crossover  -  dashed: floor', ...
    'Color', style.dimInkColor, 'FontName', style.fontName, ...
    'FontSize', style.labelFontSize - 1, 'HorizontalAlignment', 'center', 'HitTest', 'off');

% Analog strip: rust-brown plate with brass lettering and a rivet in each corner.
strip = layout.analog;
rectangle(canvas, 'Position', strip, 'Curvature', 0.08, ...
    'FaceColor', style.analogFaceColor, 'EdgeColor', style.rivetColor, 'LineWidth', 1.5);
text(canvas, strip(1) + 18, strip(2) + 18, 'ANALOG', 'Color', style.analogInkColor, ...
    'FontName', style.fontName, 'FontSize', style.labelFontSize + 1, 'FontWeight', 'bold', ...
    'VerticalAlignment', 'middle', 'HitTest', 'off');
rivetInset = 9;
rivetX = [strip(1) + rivetInset, strip(1) + strip(3) - rivetInset];
rivetY = [strip(2) + rivetInset, strip(2) + strip(4) - rivetInset];
[allX, allY] = meshgrid(rivetX, rivetY);
line(canvas, allX(:), allY(:), 'LineStyle', 'none', 'Marker', 'o', 'MarkerSize', 4, ...
    'MarkerFaceColor', style.rivetColor, 'MarkerEdgeColor', style.analogOffColor);
end

function button = drawAdvancedButton(canvas, style, layout)
%DRAWADVANCEDBUTTON Draws the button that shows and hides the advanced section.
%   button   handle of its text, whose String the panel changes
rect = layout.advancedButton;
rectangle(canvas, 'Position', rect, 'Curvature', 0.4, ...
    'FaceColor', 'none', 'EdgeColor', style.inkColor, 'LineWidth', 1.2);
button = text(canvas, rect(1) + rect(3) / 2, rect(2) + rect(4) / 2, '', ...
    'Color', style.inkColor, 'FontName', style.fontName, 'FontSize', style.labelFontSize, ...
    'FontWeight', 'bold', 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
    'HitTest', 'off');
end

function frame = drawAdvancedFrame(canvas, style, layout)
%DRAWADVANCEDFRAME Thin frame around the advanced section.
frame = rectangle(canvas, 'Position', layout.advancedFrame, 'Curvature', 0.04, ...
    'FaceColor', 'none', 'EdgeColor', style.frameColor, 'LineWidth', 1);
end

function widgets = createWidgets(canvas, plugin, style, specs)
%CREATEWIDGETS Creates one control per spec.
%   specs     cell array of structs; the field kind is "knob", "switch" or "selector"
%   widgets   cell array of mueview.Knob, mueview.BoxSwitch and mueview.Selector
widgets = cell(1, numel(specs));
for k = 1:numel(specs)
    switch specs{k}.kind
        case "knob"
            widgets{k} = mueview.Knob(canvas, plugin, style, specs{k});
        case "switch"
            widgets{k} = mueview.BoxSwitch(canvas, plugin, style, specs{k});
        case "selector"
            widgets{k} = mueview.Selector(canvas, plugin, style, specs{k});
    end
end
end

function specs = mainSpecs(layout, style)
%MAINSPECS The controls that are always shown: main knobs and analog switches.
%   Ranges and scales repeat those of the same controls in MUE.m
%   (PluginInterface) and must be changed together with them.
y = layout.mainKnobY;
x = layout.knobX;
r = layout.knobRadius;
specs = { ...
    knobSpec("UpwardRatio",   "Upward",   ":1", [1 10],    "int", [x(1) y], r), ...
    knobSpec("DownwardRatio", "Downward", ":1", [1 20],    "int", [x(2) y], r), ...
    knobSpec("AttackMs",      "Attack",   "ms", [0.1 200], "log", [x(3) y], r), ...
    knobSpec("ReleaseMs",     "Release",  "ms", [0.1 2000], "log", [x(4) y], r), ...
    knobSpec("OutputGainDb",  "Output",   "dB", [-24 24],  "lin", [x(5) y], r)};

specs{end + 1} = struct('kind', "switch", 'property', "Bypass", 'label', "Bypass", ...
    'corner', [layout.bypassX, layout.titleY - style.boxSize / 2], 'width', 92, ...
    'inkColor', style.inkColor, 'litColor', style.accentColor, 'offColor', style.boxOffColor);

names = ["Saturation", "ComponentVariation", "LRMismatch", "TempComp"];
labels = ["Saturation", "Part Variation", "L/R Mismatch", "Temp Comp"];
for k = 1:numel(names)
    specs{end + 1} = struct('kind', "switch", 'property', names(k), 'label', labels(k), ...
        'corner', [layout.analogSwitchX(k), layout.analogSwitchY], 'width', 112, ...
        'inkColor', style.analogInkColor, 'litColor', style.analogLitColor, ...
        'offColor', style.analogOffColor); %#ok<AGROW>
end
end

function specs = advancedSpecs(layout)
%ADVANCEDSPECS The controls of the advanced section.
%   Ranges and scales repeat those of the same controls in MUE.m.
style = mueview.panelStyle();
y = layout.advancedKnobY;
x = layout.knobX;
r = layout.knobRadius;
specs = { ...
    knobSpec("LowGainDb",  "Low Gain",  "dB", [-24 12], "lin", [x(1) y], r), ...
    knobSpec("MidGainDb",  "Mid Gain",  "dB", [-24 12], "lin", [x(2) y], r), ...
    knobSpec("HighGainDb", "High Gain", "dB", [-24 12], "lin", [x(3) y], r), ...
    knobSpec("XoverP1",    "P1 Res (SVF)", "Q",  [0.5 4],  "log", [x(4) y], r), ...
    knobSpec("XoverP2",    "P2 Res (SVF)", "Q",  [0.5 4],  "log", [x(5) y], r), ...
    struct('kind', "selector", 'property', "XoverType", 'label', "Xover Type", ...
        'values', [MueXoverType.LinkwitzRiley24, MueXoverType.StateVariable12], ...
        'names', ["LR 24 dB/oct", "SVF 12 dB/oct"], ...
        'position', [34 layout.selectorY 150 layout.selectorHeight]), ...
    struct('kind', "selector", 'property', "Weighting", 'label', "Weighting", ...
        'values', [MueWeighting.KWeighted, MueWeighting.FlatRMS], ...
        'names', ["K-weighted", "flat RMS"], ...
        'position', [204 layout.selectorY 130 layout.selectorHeight])};

names = ["AutoGain", "LowMute", "MidMute", "HighMute", "MlFloor"];
labels = ["Auto Gain", "Low Mute", "Mid Mute", "High Mute", "ML Floor"];
corners = [372 layout.selectorY + 5; 34 layout.muteY; 160 layout.muteY; 286 layout.muteY; ...
    412 layout.muteY];
for k = 1:numel(names)
    specs{end + 1} = struct('kind', "switch", 'property', names(k), 'label', labels(k), ...
        'corner', corners(k, :), 'width', 112, 'inkColor', style.inkColor, ...
        'litColor', style.accentColor, 'offColor', style.boxOffColor); %#ok<AGROW>
end
end

function spec = knobSpec(property, label, unit, range, scale, center, radius)
%KNOBSPEC Spec struct of one knob (see mueview.Knob).
spec = struct('kind', "knob", 'property', property, 'label', label, 'unit', unit, ...
    'range', range, 'scale', scale, 'center', center, 'radius', radius);
end
