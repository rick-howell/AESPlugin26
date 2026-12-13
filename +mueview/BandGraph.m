classdef BandGraph < handle
%BANDGRAPH The graph of MUE's panel: spectrum, bands, Thresholds, Floor and crossovers.
%   graph = mueview.BandGraph(figureHandle, plugin, style, positionPixels)
%   draws the graph into a figure and connects it to one MUE object.
%
%   What it shows, over a logarithmic frequency axis:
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
%     - click the name of a band (Low, Mid, High): that band alone is
%       heard (solo; the other two are muted). A second click on the same
%       name brings all bands back.
%
%   Inputs of the constructor:
%     figureHandle     figure that contains the graph
%     plugin           MUE object (the graph reads and sets its controls)
%     style            struct from mueview.panelStyle
%     positionPixels   [left, bottom, width, height] of the axes in the figure
%
%   The panel calls isHit, press, drag and release for the mouse, and
%   refresh from its timer. pressAt and dragTo take the position in Hz and
%   dB, so that tests can move the controls without a mouse.
%
%   See also mueview.openPanel, mueview.smoothSpectrumDb, mueview.pushCrossovers,
%   mue.spaceCrossovers.

    properties (Constant)
        % Ranges of the controls that the graph can move. They repeat the
        % ranges of the same controls in MUE.m (PluginInterface) and must
        % be changed together with them.
        XoverRangeHz = [20 20000]       % Hz
        ThresholdRangeDb = [-60 0]      % dB
        FloorRangeDb = [-90 -20]        % dB
        ThresholdNames = ["LowThresholdDb", "MidThresholdDb", "HighThresholdDb"]   % band 1 = low
        BandNames = ["Low", "Mid", "High"]
        MuteNames = ["LowMute", "MidMute", "HighMute"]
    end

    properties (SetAccess = private)
        Axes            % axes of the graph
    end

    properties (Access = private)
        Plugin          % MUE object
        Style           % struct from mueview.panelStyle
        Graphics        % struct of the drawn objects (see createGraphics)
        GapBark         % Bark; smallest distance between the crossovers
        % What the mouse is dragging: "none", "threshold", "xover" or "floor".
        DragKind = "none"
        DragIndex = 0           % band or crossover number of the drag
        DragStartMouseDb = 0    % dB; level under the mouse when a Threshold drag began
        DragStartValueDb = 0    % dB; Threshold value when the drag began
    end

    methods
        function graph = BandGraph(figureHandle, plugin, style, positionPixels)
            internal = config.internalValues();
            graph.Plugin = plugin;
            graph.Style = style;
            graph.GapBark = internal.minXoverGapBark;
            graph.Axes = graph.createAxes(figureHandle, positionPixels);
            graph.Graphics = graph.createGraphics();
            refresh(graph);
        end

        function setPosition(graph, positionPixels)
            % Moves the graph inside its figure ([left, bottom, width, height]).
            graph.Axes.Position = positionPixels;
        end

        function refresh(graph)
            % Redraws everything from the plug-in's present controls and levels.
            style = graph.Style;
            data = getDisplayData(graph.Plugin);
            numKept = size(data.samples, 1);
            numUsed = min(style.spectrumSamples, numKept);
            latestSamples = data.samples(numKept - numUsed + 1:numKept);
            spectrumDb = mueview.smoothSpectrumDb(latestSamples, data.fs, ...
                style.spectrumHz, style.spectrumWidthOct);
            set(graph.Graphics.spectrum, 'YData', max(spectrumDb, style.levelLimitsDb(1)));

            xoverHz = shownCrossovers(graph);
            edgesHz = [graph.XoverRangeHz(1); xoverHz; graph.XoverRangeHz(2)];
            for b = 1:numel(graph.ThresholdNames)
                drawBand(graph, b, edgesHz(b:b + 1), data.inputLevelDb(b), data.outputLevelDb(b));
            end
            for k = 1:numel(xoverHz)
                drawCrossover(graph, k, xoverHz(k));
            end
            drawFloor(graph);
        end

        function xoverHz = shownCrossovers(graph)
            % The crossover frequencies as the signal path uses them: the
            % knob values, moved apart to the minimum distance when the
            % knobs are closer than that or have crossed.
            knobHz = [graph.Plugin.LowXoverHz; graph.Plugin.HighXoverHz];
            data = getDisplayData(graph.Plugin);
            xoverHz = mue.spaceCrossovers(knobHz, data.fs);
        end

        function tf = isHit(graph, ~)
            % True when the mouse is inside the axes of the graph.
            [~, ~, tf] = readMouse(graph);
        end

        function press(graph, ~, ~)
            [mouseHz, mouseDb] = readMouse(graph);
            pressAt(graph, mouseHz, mouseDb);
        end

        function drag(graph, ~)
            [mouseHz, mouseDb] = readMouse(graph);
            dragTo(graph, mouseHz, mouseDb);
        end

        function release(graph)
            graph.DragKind = "none";
        end

        function pressAt(graph, mouseHz, mouseDb)
            % Decides from the position what the drag will move: a
            % crossover line when one is close, else the Floor line when it
            % is close, else the Threshold of the band under the position.
            style = graph.Style;
            clickedLabel = bandLabelAt(graph, mouseHz, mouseDb);
            if clickedLabel > 0
                toggleSolo(graph, clickedLabel);
                return
            end
            xoverHz = shownCrossovers(graph);
            [distanceOct, nearestXover] = min(abs(log2(mouseHz ./ xoverHz)));
            if distanceOct < style.grabWidthOct
                graph.DragKind = "xover";
                graph.DragIndex = nearestXover;
            elseif abs(mouseDb - graph.Plugin.FloorDb) < style.grabHeightDb
                graph.DragKind = "floor";
            else
                lowerEdgesHz = [graph.XoverRangeHz(1); xoverHz];
                graph.DragKind = "threshold";
                graph.DragIndex = find(mouseHz >= lowerEdgesHz, 1, 'last');
                graph.DragStartMouseDb = mouseDb;
                graph.DragStartValueDb = graph.Plugin.(graph.ThresholdNames(graph.DragIndex));
            end
        end

        function toggleSolo(graph, band)
            % Mutes the other bands so that this band alone is heard; when
            % it already is the only band heard, all bands come back.
            muted = isMuted(graph);
            others = setdiff(1:numel(muted), band);
            isSoloed = ~muted(band) && all(muted(others));
            for b = 1:numel(muted)
                graph.Plugin.(graph.MuteNames(b)) = ~isSoloed && b ~= band;
            end
            refresh(graph);
        end

        function dragTo(graph, mouseHz, mouseDb)
            % Moves the dragged control to follow the position.
            switch graph.DragKind
                case "xover"
                    % The dragged crossover is held at the mouse; it pushes
                    % the other one when they come within the minimum distance.
                    xoverHz = shownCrossovers(graph);
                    xoverHz(graph.DragIndex) = mouseHz;
                    xoverHz = mueview.pushCrossovers(xoverHz, graph.DragIndex, ...
                        graph.GapBark, graph.XoverRangeHz);
                    graph.Plugin.LowXoverHz = xoverHz(1);
                    graph.Plugin.HighXoverHz = xoverHz(2);
                case "threshold"
                    % The Threshold moves by as many dB as the mouse has moved.
                    movedDb = mouseDb - graph.DragStartMouseDb;
                    name = graph.ThresholdNames(graph.DragIndex);
                    graph.Plugin.(name) = graph.limitTo( ...
                        round(graph.DragStartValueDb + movedDb, 1), graph.ThresholdRangeDb);
                case "floor"
                    graph.Plugin.FloorDb = graph.limitTo(round(mouseDb, 1), graph.FloorRangeDb);
                otherwise
                    return
            end
            refresh(graph);
        end
    end

    methods (Access = private)
        function axesHandle = createAxes(graph, figureHandle, positionPixels)
            % Axes with a logarithmic frequency axis and a level axis in dBFS.
            style = graph.Style;
            tickHz = [20 50 100 200 500 1000 2000 5000 10000 20000];
            tickLabels = ["20" "50" "100" "200" "500" "1k" "2k" "5k" "10k" "20k"];
            axesHandle = axes(figureHandle, 'Units', 'pixels', 'Position', positionPixels, ...
                'XScale', 'log', 'XLim', graph.XoverRangeHz, 'YLim', style.levelLimitsDb, ...
                'Color', style.graphColor, 'XColor', style.inkColor, 'YColor', style.inkColor, ...
                'GridColor', style.graphGridColor, 'XGrid', 'on', 'YGrid', 'on', ...
                'XMinorTick', 'off', 'XMinorGrid', 'off', 'Layer', 'top', ...
                'XTick', tickHz, 'XTickLabel', tickLabels, 'Box', 'on', ...
                'FontName', style.valueFontName, 'FontSize', style.labelFontSize);
            hold(axesHandle, 'on');
            ylabel(axesHandle, 'dBFS');
        end

        function graphics = createGraphics(graph)
            % Creates every drawn object once; refresh only moves them.
            %   graphics   struct of handles: per band bandArea, levelArea,
            %              inputLine, thresholdLine, bandLabel; per crossover
            %              xoverLine, xoverPeg, xoverLabel; and spectrum,
            %              floorLine, floorLabel
            style = graph.Style;
            ax = graph.Axes;
            bottomDb = style.levelLimitsDb(1);
            topDb = style.levelLimitsDb(2);
            textOptions = {'Color', style.graphTextColor, 'FontName', style.valueFontName, ...
                'FontSize', style.valueFontSize, 'HitTest', 'off'};
            numBands = numel(graph.ThresholdNames);

            for b = 1:numBands
                color = style.bandColors(b, :);
                % Opaque areas in the band colour mixed with the background.
                areaColor = graph.mixColors(style.graphColor, color, style.bandTint);
                levelColor = graph.mixColors(style.graphColor, color, style.levelTint);
                graphics.bandArea(b) = patch(ax, [1 1 1 1], [bottomDb bottomDb topDb topDb], ...
                    areaColor, 'EdgeColor', 'none');
                graphics.levelArea(b) = patch(ax, [1 1 1 1], bottomDb * [1 1 1 1], ...
                    levelColor, 'EdgeColor', 'none');
                graphics.inputLine(b) = line(ax, [1 1], [bottomDb bottomDb], ...
                    'Color', color, 'LineStyle', ':', 'LineWidth', 1.5);
                graphics.thresholdLine(b) = line(ax, [1 1], [bottomDb bottomDb], ...
                    'Color', color, 'LineWidth', 3);
                graphics.bandLabel(b) = text(ax, 1, bottomDb, '', textOptions{:}, ...
                    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
            end

            graphics.spectrum = line(ax, style.spectrumHz, ...
                bottomDb * ones(size(style.spectrumHz)), ...
                'Color', style.spectrumColor, 'LineWidth', 1.2);

            for k = 1:numBands - 1
                graphics.xoverLine(k) = line(ax, [1 1], [bottomDb topDb], ...
                    'Color', style.xoverColor, 'LineWidth', 2);
                graphics.xoverPeg(k) = line(ax, 1, topDb, 'Marker', 'v', 'MarkerSize', 11, ...
                    'MarkerFaceColor', style.inkColor, 'MarkerEdgeColor', style.inkColor, ...
                    'Clipping', 'off');
                graphics.xoverLabel(k) = text(ax, 1, bottomDb, '', textOptions{:}, ...
                    'HorizontalAlignment', graph.xoverLabelSide(k), ...
                    'VerticalAlignment', 'bottom');
            end

            graphics.floorLine = line(ax, [1 1], [bottomDb bottomDb], ...
                'Color', style.floorColor, 'LineStyle', '--', 'LineWidth', 1.5);
            graphics.floorLabel = text(ax, 1, bottomDb, '', textOptions{:}, ...
                'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
        end

        function muted = isMuted(graph)
            % Mute state of every band, size [1, numBands].
            muted = false(1, numel(graph.MuteNames));
            for b = 1:numel(muted)
                muted(b) = graph.Plugin.(graph.MuteNames(b));
            end
        end

        function band = bandLabelAt(graph, mouseHz, mouseDb)
            % Number of the band whose name label contains the position, or 0.
            band = 0;
            for b = 1:numel(graph.Graphics.bandLabel)
                extent = graph.Graphics.bandLabel(b).Extent;    % [left, bottom, width, height]
                if mouseHz >= extent(1) && mouseHz <= extent(1) + extent(3) && ...
                        mouseDb >= extent(2) && mouseDb <= extent(2) + extent(4)
                    band = b;
                    return
                end
            end
        end

        function note = soloNote(graph, band)
            % Text after a band's name: "solo" when it alone is heard,
            % "muted" when it is muted, else nothing.
            muted = isMuted(graph);
            if muted(band)
                note = "  (muted)";
            elseif all(muted(setdiff(1:numel(muted), band)))
                note = "  (solo)";
            else
                note = "";
            end
        end

        function drawBand(graph, band, edgesHz, inputLevelDb, outputLevelDb)
            % Moves the drawn objects of one band to its present values.
            %   edgesHz         [lower, upper] edge of the band in Hz
            %   inputLevelDb    level of the band at its input, dBFS
            %   outputLevelDb   level of the band after its gain element, dBFS
            style = graph.Style;
            g = graph.Graphics;
            bottomDb = style.levelLimitsDb(1);
            thresholdDb = graph.Plugin.(graph.ThresholdNames(band));
            shownOutputDb = max(outputLevelDb, bottomDb);
            shownInputDb = max(inputLevelDb, bottomDb);
            centerHz = sqrt(edgesHz(1) * edgesHz(2));   % middle of the band on a log axis
            cornersHz = [edgesHz(1) edgesHz(2) edgesHz(2) edgesHz(1)];

            set(g.bandArea(band), 'XData', cornersHz);
            set(g.levelArea(band), 'XData', cornersHz, ...
                'YData', [bottomDb bottomDb shownOutputDb shownOutputDb]);
            set(g.inputLine(band), 'XData', edgesHz, 'YData', [shownInputDb shownInputDb]);
            set(g.thresholdLine(band), 'XData', edgesHz, 'YData', [thresholdDb thresholdDb]);
            set(g.bandLabel(band), 'Position', [centerHz, thresholdDb + style.labelOffsetDb], ...
                'String', sprintf('%s  %.1f dB%s', graph.BandNames(band), thresholdDb, ...
                soloNote(graph, band)));
        end

        function drawCrossover(graph, index, xoverHz)
            % Moves the line, peg and label of one crossover to xoverHz.
            style = graph.Style;
            g = graph.Graphics;
            set(g.xoverLine(index), 'XData', [xoverHz xoverHz]);
            set(g.xoverPeg(index), 'XData', xoverHz);
            % The label stands a little away from its line, on the side
            % that xoverLabelSide gives.
            if graph.xoverLabelSide(index) == "right"
                labelHz = xoverHz / 1.04;
            else
                labelHz = xoverHz * 1.04;
            end
            set(g.xoverLabel(index), 'Position', ...
                [labelHz, style.levelLimitsDb(1) + style.labelOffsetDb], ...
                'String', sprintf('%.0f Hz', xoverHz));
        end

        function drawFloor(graph)
            % Moves the Floor line and its label to the Floor value.
            style = graph.Style;
            g = graph.Graphics;
            floorDb = graph.Plugin.FloorDb;
            set(g.floorLine, 'XData', graph.XoverRangeHz, 'YData', [floorDb floorDb]);
            set(g.floorLabel, 'Position', ...
                [graph.XoverRangeHz(1) * 1.08, floorDb + style.labelOffsetDb / 2], ...
                'String', sprintf('Floor  %.1f dB', floorDb));
        end

        function [mouseHz, mouseDb, isInside] = readMouse(graph)
            % Mouse position in the units of the axes, limited to the axes.
            %   isInside   true when the mouse was inside the axes before limiting
            ax = graph.Axes;
            point = ax.CurrentPoint(1, 1:2);
            isInside = point(1) >= ax.XLim(1) && point(1) <= ax.XLim(2) && ...
                point(2) >= ax.YLim(1) && point(2) <= ax.YLim(2);
            mouseHz = graph.limitTo(point(1), ax.XLim);
            mouseDb = graph.limitTo(point(2), ax.YLim);
        end
    end

    methods (Static, Access = private)
        function side = xoverLabelSide(index)
            % Text alignment of a crossover's label. The label of the low
            % crossover ends at its line ("right") and the label of the
            % high crossover begins at its line ("left"), so that the two
            % do not cover each other when the crossovers are close.
            if index == 1
                side = "right";
            else
                side = "left";
            end
        end

        function color = mixColors(baseColor, tintColor, tintShare)
            % Mix of two RGB colours; tintShare (0..1) is the share of tintColor.
            color = (1 - tintShare) * baseColor + tintShare * tintColor;
        end

        function value = limitTo(value, range)
            % Limits value to [range(1), range(2)].
            value = min(max(value, range(1)), range(2));
        end
    end
end
