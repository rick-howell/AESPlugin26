function figureHandle = openBandDisplay(plugin)
%OPENBANDDISPLAY Opens MUE's band display: spectrum, bands, Thresholds and crossovers.
%   figureHandle = mueview.openBandDisplay(plugin) opens a window for one
%   MUE object and keeps it up to date while audio runs through the plug-in.
%
%   What the window shows, over a logarithmic frequency axis:
%     - the spectrum of the input (level in third-octave bands, dBFS)
%     - the three bands as coloured areas between the crossover frequencies
%     - per band, the Threshold (thick line), the band's level at its input
%       (dotted line) and its level after the gain element (filled area),
%       which the loop moves toward the Threshold
%     - the Floor (dashed line)
%
%   What the mouse does:
%     - drag inside a band, up or down: moves that band's Threshold
%     - drag a crossover line, left or right: moves that crossover. When it
%       comes within the minimum distance of the other crossover it pushes
%       the other one along; it is never stopped by it.
%     - drag the Floor line, up or down: moves the Floor
%
%   Input:
%     plugin         MUE object (the display reads and sets its controls)
%
%   Output:
%     figureHandle   handle of the window
%
%   The window exists only in MATLAB (Audio Test Bench, parameterTuner or
%   the command line). A generated VST or Audio Unit shows the standard
%   control grid instead, because MATLAB's generated plug-in window cannot
%   contain drawings.
%
%   See also MUE, mueview.smoothSpectrumDb, mue.spaceCrossovers.

style = displayStyle();
limits = controlLimits();
internal = config.internalValues();
thresholdNames = ["LowThresholdDb", "MidThresholdDb", "HighThresholdDb"];   % band 1 = low
numBands = numel(thresholdNames);

figureHandle = figure('Name', 'MUE: bands, Thresholds and crossovers', ...
    'NumberTitle', 'off', 'MenuBar', 'none', 'ToolBar', 'none', ...
    'Color', style.backgroundColor, 'Tag', 'MueBandDisplay');
axesHandle = createAxes(figureHandle, style, limits);
graphics = createGraphics(axesHandle, style, numBands);

% What the mouse is dragging at the moment. kind: "none", "threshold",
% "xover" or "floor"; index: band or crossover number; for a Threshold,
% the level under the mouse and the Threshold value when the drag began.
drag = struct('kind', "none", 'index', 0, 'startMouseDb', 0, 'startValueDb', 0);

refreshTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', style.refreshPeriodS, ...
    'TimerFcn', @(~, ~) refresh(), 'Name', 'MueBandDisplayTimer');
figureHandle.WindowButtonDownFcn = @(~, ~) startDrag();
figureHandle.WindowButtonMotionFcn = @(~, ~) continueDrag();
figureHandle.WindowButtonUpFcn = @(~, ~) endDrag();
figureHandle.DeleteFcn = @(~, ~) stopRefreshing();
refresh();
start(refreshTimer);

    function refresh()
        % Redraws everything from the plug-in's present controls and levels.
        if ~isvalid(figureHandle) || ~isvalid(plugin)
            stopRefreshing();
            return
        end
        data = getDisplayData(plugin);
        spectrumDb = mueview.smoothSpectrumDb(data.samples, data.fs, ...
            style.spectrumHz, style.spectrumWidthOct);
        set(graphics.spectrum, 'YData', max(spectrumDb, style.levelLimitsDb(1)));

        xoverHz = shownCrossovers();
        edgesHz = [limits.xoverHz(1); xoverHz; limits.xoverHz(2)];
        for b = 1:numBands
            thresholdDb = plugin.(thresholdNames(b));
            drawBand(graphics, b, edgesHz(b:b + 1), thresholdDb, ...
                data.inputLevelDb(b), data.outputLevelDb(b), style);
        end
        for k = 1:numel(xoverHz)
            drawCrossover(graphics, k, xoverHz(k), style);
        end
        drawFloor(graphics, plugin.FloorDb, limits.xoverHz, style);
        drawnow limitrate
    end

    function xoverHz = shownCrossovers()
        % The crossover frequencies as the signal path uses them: the lower
        % knob value first, and at least the minimum distance apart.
        xoverHz = mue.spaceCrossovers(sort([plugin.LowXoverHz; plugin.HighXoverHz]), 1, ...
            internal.minXoverSpacingOct, limits.xoverHz);
    end

    function startDrag()
        % Decides from the mouse position what the drag will move.
        [mouseHz, mouseDb, isInside] = readMouse(axesHandle);
        if ~isInside
            return
        end
        xoverHz = shownCrossovers();
        [distanceOct, nearestXover] = min(abs(log2(mouseHz ./ xoverHz)));
        if distanceOct < style.grabWidthOct
            drag.kind = "xover";
            drag.index = nearestXover;
        elseif abs(mouseDb - plugin.FloorDb) < style.grabHeightDb
            drag.kind = "floor";
        else
            edgesHz = [limits.xoverHz(1); xoverHz; limits.xoverHz(2)];
            drag.kind = "threshold";
            drag.index = find(mouseHz >= edgesHz(1:numBands), 1, 'last');
            drag.startMouseDb = mouseDb;
            drag.startValueDb = plugin.(thresholdNames(drag.index));
        end
    end

    function continueDrag()
        % Moves the dragged control to follow the mouse.
        if drag.kind == "none"
            return
        end
        [mouseHz, mouseDb] = readMouse(axesHandle);
        switch drag.kind
            case "xover"
                % The dragged crossover is held at the mouse; it pushes the
                % other one when they come within the minimum distance.
                xoverHz = shownCrossovers();
                xoverHz(drag.index) = mouseHz;
                xoverHz = mue.spaceCrossovers(xoverHz, drag.index, ...
                    internal.minXoverSpacingOct, limits.xoverHz);
                plugin.LowXoverHz = xoverHz(1);
                plugin.HighXoverHz = xoverHz(2);
            case "threshold"
                % The Threshold moves by as many dB as the mouse has moved.
                movedDb = mouseDb - drag.startMouseDb;
                plugin.(thresholdNames(drag.index)) = limitTo( ...
                    round(drag.startValueDb + movedDb, 1), limits.thresholdDb);
            case "floor"
                plugin.FloorDb = limitTo(round(mouseDb, 1), limits.floorDb);
        end
        refresh();
    end

    function endDrag()
        drag.kind = "none";
    end

    function stopRefreshing()
        % Called when the window closes, so that no timer is left running.
        if isvalid(refreshTimer)
            stop(refreshTimer);
            delete(refreshTimer);
        end
    end
end

function style = displayStyle()
%DISPLAYSTYLE Colours, sizes and timing of the band display.
style.backgroundColor = [0.10 0.10 0.11];
style.axesColor       = [0.14 0.14 0.15];
style.textColor       = [0.86 0.84 0.78];
style.gridColor       = [0.45 0.44 0.42];
style.spectrumColor   = [0.80 0.80 0.78];
style.floorColor      = [0.62 0.60 0.56];
style.xoverColor      = [0.93 0.90 0.82];
% One colour per band, low to high: copper, bone, steel blue.
style.bandColors      = [0.82 0.50 0.24; 0.84 0.80 0.66; 0.42 0.62 0.80];
style.bandAlpha       = 0.10;       % opacity of a band's area
style.levelAlpha      = 0.26;       % opacity of the filled level of a band
style.levelLimitsDb   = [-96 0];    % dBFS; range of the level axis
style.spectrumHz      = logspace(log10(20), log10(20000), 120);   % Hz; points of the spectrum line
style.spectrumWidthOct = 1/3;       % octaves; width of the band around each point
style.refreshPeriodS  = 0.05;       % s; time between two redraws
style.grabWidthOct    = 0.15;       % octaves; a click this close to a crossover line grabs it
style.grabHeightDb    = 1.5;        % dB; a click this close to the Floor line grabs it
style.labelOffsetDb   = 2.5;        % dB; distance of a label above its line
style.fontName        = 'FixedWidth';
style.fontSize        = 10;
end

function limits = controlLimits()
%CONTROLLIMITS Ranges of the controls that the display can move.
%   These repeat the ranges of the same controls in MUE.m (PluginInterface)
%   and must be changed together with them.
limits.xoverHz     = [20 20000];    % Hz
limits.thresholdDb = [-60 0];       % dB
limits.floorDb     = [-90 -20];     % dB
end

function axesHandle = createAxes(figureHandle, style, limits)
%CREATEAXES Axes with a logarithmic frequency axis and a level axis in dBFS.
tickHz = [20 50 100 200 500 1000 2000 5000 10000 20000];
tickLabels = ["20" "50" "100" "200" "500" "1k" "2k" "5k" "10k" "20k"];
axesHandle = axes(figureHandle, 'XScale', 'log', 'XLim', limits.xoverHz, ...
    'YLim', style.levelLimitsDb, 'Color', style.axesColor, ...
    'XColor', style.textColor, 'YColor', style.textColor, ...
    'GridColor', style.gridColor, 'XGrid', 'on', 'YGrid', 'on', ...
    'XMinorTick', 'off', 'XMinorGrid', 'off', 'Layer', 'top', ...
    'XTick', tickHz, 'XTickLabel', tickLabels, 'Box', 'on', ...
    'FontName', style.fontName, 'FontSize', style.fontSize);
hold(axesHandle, 'on');
xlabel(axesHandle, 'Frequency (Hz)');
ylabel(axesHandle, 'Level (dBFS)');
title(axesHandle, {'Drag inside a band: its Threshold.   Drag the dashed line: Floor.', ...
    'Drag a crossover line: it pushes the other one along.'}, 'Color', style.textColor, ...
    'FontName', style.fontName, 'FontSize', style.fontSize, 'FontWeight', 'normal');
end

function graphics = createGraphics(axesHandle, style, numBands)
%CREATEGRAPHICS Creates every drawn object once; refresh only moves them.
%   graphics   struct of handles: per band bandArea, levelArea, inputLine,
%              thresholdLine, bandLabel; per crossover xoverLine, xoverPeg,
%              xoverLabel; and spectrum, floorLine, floorLabel
bottomDb = style.levelLimitsDb(1);
topDb = style.levelLimitsDb(2);
textOptions = {'Color', style.textColor, 'FontName', style.fontName, ...
    'FontSize', style.fontSize, 'HitTest', 'off'};

for b = 1:numBands
    color = style.bandColors(b, :);
    graphics.bandArea(b) = patch(axesHandle, [1 1 1 1], [bottomDb bottomDb topDb topDb], ...
        color, 'FaceAlpha', style.bandAlpha, 'EdgeColor', 'none');
    graphics.levelArea(b) = patch(axesHandle, [1 1 1 1], bottomDb * [1 1 1 1], ...
        color, 'FaceAlpha', style.levelAlpha, 'EdgeColor', 'none');
    graphics.inputLine(b) = line(axesHandle, [1 1], [bottomDb bottomDb], ...
        'Color', color, 'LineStyle', ':', 'LineWidth', 1.5);
    graphics.thresholdLine(b) = line(axesHandle, [1 1], [bottomDb bottomDb], ...
        'Color', color, 'LineWidth', 3);
    graphics.bandLabel(b) = text(axesHandle, 1, bottomDb, '', textOptions{:}, ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end

graphics.spectrum = line(axesHandle, style.spectrumHz, bottomDb * ones(size(style.spectrumHz)), ...
    'Color', style.spectrumColor, 'LineWidth', 1.2);

for k = 1:numBands - 1
    graphics.xoverLine(k) = line(axesHandle, [1 1], [bottomDb topDb], ...
        'Color', style.xoverColor, 'LineWidth', 2);
    graphics.xoverPeg(k) = line(axesHandle, 1, topDb, 'Marker', 'v', 'MarkerSize', 11, ...
        'MarkerFaceColor', style.xoverColor, 'MarkerEdgeColor', style.xoverColor, ...
        'Clipping', 'off');
    graphics.xoverLabel(k) = text(axesHandle, 1, bottomDb, '', textOptions{:}, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
end

graphics.floorLine = line(axesHandle, [1 1], [bottomDb bottomDb], ...
    'Color', style.floorColor, 'LineStyle', '--', 'LineWidth', 1.5);
graphics.floorLabel = text(axesHandle, 1, bottomDb, '', textOptions{:}, ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
end

function drawBand(graphics, band, edgesHz, thresholdDb, inputLevelDb, outputLevelDb, style)
%DRAWBAND Moves the drawn objects of one band to its present values.
%   edgesHz         [lower, upper] edge of the band in Hz
%   thresholdDb     Threshold of the band, dB
%   inputLevelDb    level of the band at its input, dBFS
%   outputLevelDb   level of the band after its gain element, dBFS
bottomDb = style.levelLimitsDb(1);
bandNames = ["Low", "Mid", "High"];
shownOutputDb = max(outputLevelDb, bottomDb);
shownInputDb = max(inputLevelDb, bottomDb);
centerHz = sqrt(edgesHz(1) * edgesHz(2));       % middle of the band on a log axis

set(graphics.bandArea(band), 'XData', [edgesHz(1) edgesHz(2) edgesHz(2) edgesHz(1)]);
set(graphics.levelArea(band), 'XData', [edgesHz(1) edgesHz(2) edgesHz(2) edgesHz(1)], ...
    'YData', [bottomDb bottomDb shownOutputDb shownOutputDb]);
set(graphics.inputLine(band), 'XData', edgesHz, 'YData', [shownInputDb shownInputDb]);
set(graphics.thresholdLine(band), 'XData', edgesHz, 'YData', [thresholdDb thresholdDb]);
set(graphics.bandLabel(band), 'Position', [centerHz, thresholdDb + style.labelOffsetDb], ...
    'String', sprintf('%s  %.1f dB', bandNames(band), thresholdDb));
end

function drawCrossover(graphics, index, xoverHz, style)
%DRAWCROSSOVER Moves the line, peg and label of one crossover to xoverHz.
bottomDb = style.levelLimitsDb(1);
set(graphics.xoverLine(index), 'XData', [xoverHz xoverHz]);
set(graphics.xoverPeg(index), 'XData', xoverHz);
set(graphics.xoverLabel(index), 'Position', [xoverHz * 1.04, bottomDb + style.labelOffsetDb], ...
    'String', sprintf('%.0f Hz', xoverHz));
end

function drawFloor(graphics, floorDb, rangeHz, style)
%DRAWFLOOR Moves the Floor line and its label to floorDb.
set(graphics.floorLine, 'XData', rangeHz, 'YData', [floorDb floorDb]);
set(graphics.floorLabel, 'Position', [rangeHz(1) * 1.08, floorDb + style.labelOffsetDb / 2], ...
    'String', sprintf('Floor  %.1f dB', floorDb));
end

function [mouseHz, mouseDb, isInside] = readMouse(axesHandle)
%READMOUSE Mouse position in the units of the axes, limited to the axes.
%   mouseHz    frequency under the mouse, Hz
%   mouseDb    level under the mouse, dBFS
%   isInside   true when the mouse was inside the axes before limiting
point = axesHandle.CurrentPoint(1, 1:2);
isInside = point(1) >= axesHandle.XLim(1) && point(1) <= axesHandle.XLim(2) && ...
    point(2) >= axesHandle.YLim(1) && point(2) <= axesHandle.YLim(2);
mouseHz = limitTo(point(1), axesHandle.XLim);
mouseDb = limitTo(point(2), axesHandle.YLim);
end

function value = limitTo(value, range)
%LIMITTO Limits value to [range(1), range(2)].
value = min(max(value, range(1)), range(2));
end
