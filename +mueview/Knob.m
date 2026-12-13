classdef Knob < handle
%KNOB A rotary knob of MUE's panel, drawn by the panel itself.
%   knob = mueview.Knob(canvas, plugin, style, spec) draws a knob into the
%   panel's canvas axes and connects it to one control of a MUE object.
%
%   The knob is grabbed anywhere on its face: press, then move the mouse up
%   to raise the value and down to lower it. A double-click sets the
%   control back to its default value.
%
%   Inputs of the constructor:
%     canvas   axes of the panel, in pixels, y downward
%     plugin   MUE object
%     style    struct from mueview.panelStyle
%     spec     struct that describes the knob:
%                property   name of the MUE property, for example "AttackMs"
%                label      text above the knob
%                unit       text after the value, for example "ms"
%                range      [lowest, highest] value of the control
%                scale      "lin", "log" or "int" (whole numbers), the same
%                           mapping the control has in MUE.m
%                center     [x, y] of the knob on the canvas, pixels
%                radius     radius of the knob, pixels
%
%   The panel calls isHit, press, drag and release for the mouse, refresh
%   from its timer and setVisible when a section is shown or hidden.
%
%   See also mueview.openPanel, mueview.BoxSwitch, mueview.Selector.

    properties (Access = private)
        Plugin          % MUE object
        Style           % struct from mueview.panelStyle
        Spec            % struct that describes the knob (see above)
        DefaultValue    % value of the control when the knob was created
        Handles         % every drawn object of the knob
        Pointer         % line from the middle of the knob toward its edge
        Arc             % lit part of the arc around the knob
        ValueText       % value and unit below the knob
        ShownValue = NaN        % value that is drawn at the moment
        DragStartY = 0          % pixels; mouse height when the drag began
        DragStartPosition = 0   % 0..1; knob position when the drag began
    end

    methods
        function knob = Knob(canvas, plugin, style, spec)
            knob.Plugin = plugin;
            knob.Style = style;
            knob.Spec = spec;
            knob.DefaultValue = plugin.(spec.property);
            createGraphics(knob, canvas);
            refresh(knob);
        end

        function tf = isHit(knob, point)
            % True when the point (canvas pixels) is on the knob or its arc.
            tf = norm(point - knob.Spec.center) <= 1.3 * knob.Spec.radius;
        end

        function press(knob, point, isDoubleClick)
            if isDoubleClick
                knob.Plugin.(knob.Spec.property) = knob.DefaultValue;
                refresh(knob);
            end
            knob.DragStartY = point(2);
            knob.DragStartPosition = valueToPosition(knob, knob.Plugin.(knob.Spec.property));
        end

        function drag(knob, point)
            % The canvas has y downward, so a mouse that moves up has a
            % smaller y and raises the value.
            movedUp = knob.DragStartY - point(2);
            position = knob.DragStartPosition + movedUp / knob.Style.knobDragPixels;
            position = min(max(position, 0), 1);
            knob.Plugin.(knob.Spec.property) = positionToValue(knob, position);
            refresh(knob);
        end

        function release(~)
        end

        function refresh(knob)
            % Redraws the knob when the control's value has changed.
            value = knob.Plugin.(knob.Spec.property);
            if value == knob.ShownValue
                return
            end
            knob.ShownValue = value;
            spec = knob.Spec;
            position = valueToPosition(knob, value);
            angleDeg = knob.startAngleDeg() - knob.Style.knobSweepDeg * position;
            [tipX, tipY] = knob.pointOnCircle(spec.center, 0.92 * spec.radius, angleDeg);
            [baseX, baseY] = knob.pointOnCircle(spec.center, 0.30 * spec.radius, angleDeg);
            set(knob.Pointer, 'XData', [baseX tipX], 'YData', [baseY tipY]);

            arcDeg = linspace(knob.startAngleDeg(), angleDeg, 40);
            [arcX, arcY] = knob.pointOnCircle(spec.center, 1.22 * spec.radius, arcDeg);
            set(knob.Arc, 'XData', arcX, 'YData', arcY);
            set(knob.ValueText, 'String', formatValue(knob, value));
        end

        function setVisible(knob, isVisible)
            set(knob.Handles, 'Visible', matlab.lang.OnOffSwitchState(isVisible));
        end
    end

    methods (Access = private)
        function createGraphics(knob, canvas)
            % Draws the fixed parts once; refresh moves the pointer and the arc.
            style = knob.Style;
            spec = knob.Spec;
            fullCircleDeg = linspace(0, 360, 60);
            trackDeg = linspace(knob.startAngleDeg(), ...
                knob.startAngleDeg() - style.knobSweepDeg, 60);
            textOptions = {'HorizontalAlignment', 'center', 'HitTest', 'off'};

            [trackX, trackY] = knob.pointOnCircle(spec.center, 1.22 * spec.radius, trackDeg);
            track = line(canvas, trackX, trackY, 'Color', style.knobTrackColor, 'LineWidth', 2.5);
            knob.Arc = line(canvas, trackX(1), trackY(1), ...
                'Color', style.accentColor, 'LineWidth', 2.5);
            [bodyX, bodyY] = knob.pointOnCircle(spec.center, spec.radius, fullCircleDeg);
            body = patch(canvas, bodyX, bodyY, style.knobColor, 'EdgeColor', 'none');
            [capX, capY] = knob.pointOnCircle(spec.center, 0.74 * spec.radius, fullCircleDeg);
            cap = patch(canvas, capX, capY, style.knobCapColor, 'EdgeColor', 'none');
            knob.Pointer = line(canvas, [0 0], [0 0], ...
                'Color', style.knobPointerColor, 'LineWidth', 2.5);
            label = text(canvas, spec.center(1), spec.center(2) - 1.75 * spec.radius, ...
                upper(spec.label), textOptions{:}, 'Color', style.inkColor, ...
                'FontName', style.fontName, 'FontSize', style.labelFontSize, 'FontWeight', 'bold');
            knob.ValueText = text(canvas, spec.center(1), spec.center(2) + 1.8 * spec.radius, ...
                '', textOptions{:}, 'Color', style.inkColor, ...
                'FontName', style.valueFontName, 'FontSize', style.valueFontSize);
            knob.Handles = [track, knob.Arc, body, cap, knob.Pointer, label, knob.ValueText];
        end

        function position = valueToPosition(knob, value)
            % Position 0..1 of the knob for a control value.
            range = knob.Spec.range;
            if knob.Spec.scale == "log"
                position = log(value / range(1)) / log(range(2) / range(1));
            else
                position = (value - range(1)) / (range(2) - range(1));
            end
            position = min(max(position, 0), 1);
        end

        function value = positionToValue(knob, position)
            % Control value for a knob position 0..1.
            range = knob.Spec.range;
            switch knob.Spec.scale
                case "log"
                    value = range(1) * (range(2) / range(1))^position;
                case "int"
                    value = round(range(1) + position * (range(2) - range(1)));
                otherwise
                    value = range(1) + position * (range(2) - range(1));
            end
        end

        function valueText = formatValue(knob, value)
            % The value with three significant digits and its unit.
            if knob.Spec.scale == "int"
                valueText = sprintf('%d %s', value, knob.Spec.unit);
            else
                valueText = sprintf('%.3g %s', value, knob.Spec.unit);
            end
        end

        function angleDeg = startAngleDeg(knob)
            % Angle of the lower left end stop, counted counterclockwise
            % from the direction to the right.
            angleDeg = 90 + knob.Style.knobSweepDeg / 2;
        end
    end

    methods (Static, Access = private)
        function [x, y] = pointOnCircle(center, radius, angleDeg)
            % Points of a circle on the canvas, whose y axis points downward.
            x = center(1) + radius * cosd(angleDeg);
            y = center(2) - radius * sind(angleDeg);
        end
    end
end
