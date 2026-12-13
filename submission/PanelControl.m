classdef PanelControl < handle
%PANELCONTROL One control of MUE's panel, drawn by the panel itself: a knob, a switch or a selector.
%   control = PanelControl(canvas, plugin, style, spec) draws the control
%   into the panel's canvas axes and connects it to one control of a MUE
%   object. The field spec.kind chooses which of the three it is:
%
%   "knob"      A rotary knob. It is grabbed anywhere on its face: press,
%               then move the mouse up to raise the value and down to lower
%               it. A double-click sets the control back to its default
%               value.
%   "switch"    An on/off switch: a box that is filled when on, empty when
%               off, with its label to the right. A click on the box or on
%               its label changes the control.
%   "selector"  A choice between a few named settings: a dark field that
%               shows the present choice, with a label above it. Each click
%               moves on to the next choice; after the last one comes the
%               first again.
%
%   Inputs of the constructor:
%     canvas   axes of the panel, in pixels, y downward
%     plugin   MUE object
%     style    struct from panelStyle (in MUE.m)
%     spec     struct that describes the control. For every kind:
%                kind       "knob", "switch" or "selector"
%                property   name of the MUE property, for example "AttackMs"
%                label      text of the control
%              For a knob:
%                unit       text after the value, for example "ms"
%                range      [lowest, highest] value of the control
%                scale      "lin", "log" or "int" (whole numbers), the same
%                           mapping the control has in MUE.m
%                center     [x, y] of the knob on the canvas, pixels
%                radius     radius of the knob, pixels
%              For a switch (property is a logical MUE property):
%                corner     [x, y] of the upper left corner of the box, pixels
%                width      width of the area that reacts to a click, pixels
%                inkColor   colour of the frame and of the label
%                litColor   colour of the box when the control is on
%                offColor   colour of the box when the control is off
%              For a selector:
%                values     the values the property can take (enumeration array)
%                names      text shown for each value (string array, same size)
%                position   [x, y, width, height] of the field, pixels,
%                           x and y of its upper left corner
%
%   The panel calls isHit, press, drag and release for the mouse, refresh
%   from its timer and setVisible when a section is shown or hidden. Each
%   of these chooses the method of the control's kind.
%
%   In the team's project the three kinds are three classes in three
%   files (Knob, BoxSwitch, Selector). They are joined here because the
%   submission form accepts five files; the drawing and the mouse handling
%   of each kind are unchanged.
%
%   See also MUE, BandGraph.

    properties (Access = private)
        Plugin          % MUE object
        Style           % struct from panelStyle
        Spec            % struct that describes the control (see above)
        Handles         % every drawn object of the control
        ShownValue = NaN        % knob and switch: value that is drawn at the
                                % moment (NaN: nothing yet)

        % --- knob ---
        DefaultValue    % value of the control when the knob was created
        Pointer         % line from the middle of the knob toward its edge
        Arc             % lit part of the arc around the knob
        ValueText       % value and unit below the knob
        DragStartY = 0          % pixels; mouse height when the drag began
        DragStartPosition = 0   % 0..1; knob position when the drag began

        % --- switch ---
        Box             % the filled or empty box

        % --- selector ---
        ChoiceText      % text of the present choice
        ShownIndex = 0  % index of the choice that is drawn at the moment
    end

    methods
        function control = PanelControl(canvas, plugin, style, spec)
            control.Plugin = plugin;
            control.Style = style;
            control.Spec = spec;
            switch spec.kind
                case "knob"
                    createKnob(control, canvas);
                case "switch"
                    createBoxSwitch(control, canvas);
                case "selector"
                    createSelector(control, canvas);
            end
            refresh(control);
        end

        function tf = isHit(control, point)
            % True when the point (canvas pixels) is on the control.
            switch control.Spec.kind
                case "knob"
                    tf = isKnobHit(control, point);
                case "switch"
                    tf = isBoxSwitchHit(control, point);
                otherwise
                    tf = isSelectorHit(control, point);
            end
        end

        function press(control, point, isDoubleClick)
            switch control.Spec.kind
                case "knob"
                    pressKnob(control, point, isDoubleClick);
                case "switch"
                    pressBoxSwitch(control);
                otherwise
                    pressSelector(control);
            end
        end

        function drag(control, point)
            % Only a knob follows the mouse while the button is held.
            if control.Spec.kind == "knob"
                dragKnob(control, point);
            end
        end

        function release(~)
        end

        function refresh(control)
            % Redraws the control when the value of its MUE property has changed.
            switch control.Spec.kind
                case "knob"
                    refreshKnob(control);
                case "switch"
                    refreshBoxSwitch(control);
                otherwise
                    refreshSelector(control);
            end
        end

        function setVisible(control, isVisible)
            set(control.Handles, 'Visible', matlab.lang.OnOffSwitchState(isVisible));
        end
    end

    % --- Knob ------------------------------------------------------------------
    methods (Access = private)
        function createKnob(knob, canvas)
            knob.DefaultValue = knob.Plugin.(knob.Spec.property);
            createGraphics(knob, canvas);
        end

        function tf = isKnobHit(knob, point)
            % True when the point (canvas pixels) is on the knob or its arc.
            tf = norm(point - knob.Spec.center) <= 1.3 * knob.Spec.radius;
        end

        function pressKnob(knob, point, isDoubleClick)
            if isDoubleClick
                knob.Plugin.(knob.Spec.property) = knob.DefaultValue;
                refresh(knob);
            end
            knob.DragStartY = point(2);
            knob.DragStartPosition = valueToPosition(knob, knob.Plugin.(knob.Spec.property));
        end

        function dragKnob(knob, point)
            % The canvas has y downward, so a mouse that moves up has a
            % smaller y and raises the value.
            movedUp = knob.DragStartY - point(2);
            position = knob.DragStartPosition + movedUp / knob.Style.knobDragPixels;
            position = min(max(position, 0), 1);
            knob.Plugin.(knob.Spec.property) = positionToValue(knob, position);
            refresh(knob);
        end

        function refreshKnob(knob)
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

    % --- Switch ----------------------------------------------------------------
    methods (Access = private)
        function createBoxSwitch(boxSwitch, canvas)
            style = boxSwitch.Style;
            spec = boxSwitch.Spec;
            side = style.boxSize;
            corner = spec.corner;
            boxSwitch.Box = rectangle(canvas, 'Position', [corner, side, side], ...
                'EdgeColor', spec.inkColor, 'LineWidth', 1.5, 'FaceColor', spec.offColor);
            label = text(canvas, corner(1) + side + 8, corner(2) + side / 2, upper(spec.label), ...
                'Color', spec.inkColor, 'FontName', style.fontName, ...
                'FontSize', style.labelFontSize, 'FontWeight', 'bold', ...
                'VerticalAlignment', 'middle', 'HitTest', 'off');
            boxSwitch.Handles = [boxSwitch.Box, label];
        end

        function tf = isBoxSwitchHit(boxSwitch, point)
            % True when the point (canvas pixels) is on the box or its label.
            corner = boxSwitch.Spec.corner;
            side = boxSwitch.Style.boxSize;
            tf = point(1) >= corner(1) && point(1) <= corner(1) + boxSwitch.Spec.width && ...
                point(2) >= corner(2) - 4 && point(2) <= corner(2) + side + 4;
        end

        function pressBoxSwitch(boxSwitch)
            name = boxSwitch.Spec.property;
            boxSwitch.Plugin.(name) = ~boxSwitch.Plugin.(name);
            refresh(boxSwitch);
        end

        function refreshBoxSwitch(boxSwitch)
            % Fills or empties the box when the control has changed.
            isOn = boxSwitch.Plugin.(boxSwitch.Spec.property);
            if double(isOn) == boxSwitch.ShownValue
                return
            end
            boxSwitch.ShownValue = double(isOn);
            if isOn
                boxSwitch.Box.FaceColor = boxSwitch.Spec.litColor;
            else
                boxSwitch.Box.FaceColor = boxSwitch.Spec.offColor;
            end
        end
    end

    % --- Selector --------------------------------------------------------------
    methods (Access = private)
        function createSelector(selector, canvas)
            style = selector.Style;
            spec = selector.Spec;
            position = spec.position;
            middle = [position(1) + position(3) / 2, position(2) + position(4) / 2];
            field = rectangle(canvas, 'Position', position, 'Curvature', 0.25, ...
                'FaceColor', style.selectorColor, 'EdgeColor', 'none');
            selector.ChoiceText = text(canvas, middle(1), middle(2), '', ...
                'Color', style.selectorInkColor, 'FontName', style.valueFontName, ...
                'FontSize', style.valueFontSize, 'HorizontalAlignment', 'center', ...
                'VerticalAlignment', 'middle', 'HitTest', 'off');
            label = text(canvas, middle(1), position(2) - 10, upper(spec.label), ...
                'Color', style.inkColor, 'FontName', style.fontName, ...
                'FontSize', style.labelFontSize, 'FontWeight', 'bold', ...
                'HorizontalAlignment', 'center', 'HitTest', 'off');
            selector.Handles = [field, selector.ChoiceText, label];
        end

        function tf = isSelectorHit(selector, point)
            % True when the point (canvas pixels) is on the field.
            position = selector.Spec.position;
            tf = point(1) >= position(1) && point(1) <= position(1) + position(3) && ...
                point(2) >= position(2) && point(2) <= position(2) + position(4);
        end

        function pressSelector(selector)
            % Moves on to the next choice.
            values = selector.Spec.values;
            nextIndex = mod(presentIndex(selector), numel(values)) + 1;
            selector.Plugin.(selector.Spec.property) = values(nextIndex);
            refresh(selector);
        end

        function refreshSelector(selector)
            % Shows the name of the present choice when it has changed.
            index = presentIndex(selector);
            if index == selector.ShownIndex
                return
            end
            selector.ShownIndex = index;
            selector.ChoiceText.String = selector.Spec.names(index);
        end

        function index = presentIndex(selector)
            % Index of the property's present value in the list of values.
            index = find(selector.Spec.values == selector.Plugin.(selector.Spec.property), 1);
        end
    end
end
