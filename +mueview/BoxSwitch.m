classdef BoxSwitch < handle
%BOXSWITCH An on/off switch of MUE's panel: a box that is filled when on, empty when off.
%   boxSwitch = mueview.BoxSwitch(canvas, plugin, style, spec) draws the
%   box with its label and connects it to one on/off control of a MUE
%   object. A click on the box or on its label changes the control.
%
%   Inputs of the constructor:
%     canvas   axes of the panel, in pixels, y downward
%     plugin   MUE object
%     style    struct from mueview.panelStyle
%     spec     struct that describes the switch:
%                property   name of the logical MUE property, for example "AutoGain"
%                label      text to the right of the box
%                corner     [x, y] of the upper left corner of the box, pixels
%                width      width of the area that reacts to a click, pixels
%                inkColor   colour of the frame and of the label
%                litColor   colour of the box when the control is on
%                offColor   colour of the box when the control is off
%
%   See also mueview.openPanel, mueview.Knob, mueview.Selector.

    properties (Access = private)
        Plugin          % MUE object
        Style           % struct from mueview.panelStyle
        Spec            % struct that describes the switch (see above)
        Box             % the filled or empty box
        Handles         % every drawn object of the switch
        ShownValue = -1 % value that is drawn at the moment (-1: nothing yet)
    end

    methods
        function boxSwitch = BoxSwitch(canvas, plugin, style, spec)
            boxSwitch.Plugin = plugin;
            boxSwitch.Style = style;
            boxSwitch.Spec = spec;
            side = style.boxSize;
            corner = spec.corner;
            boxSwitch.Box = rectangle(canvas, 'Position', [corner, side, side], ...
                'EdgeColor', spec.inkColor, 'LineWidth', 1.5, 'FaceColor', spec.offColor);
            label = text(canvas, corner(1) + side + 8, corner(2) + side / 2, upper(spec.label), ...
                'Color', spec.inkColor, 'FontName', style.fontName, ...
                'FontSize', style.labelFontSize, 'FontWeight', 'bold', ...
                'VerticalAlignment', 'middle', 'HitTest', 'off');
            boxSwitch.Handles = [boxSwitch.Box, label];
            refresh(boxSwitch);
        end

        function tf = isHit(boxSwitch, point)
            % True when the point (canvas pixels) is on the box or its label.
            corner = boxSwitch.Spec.corner;
            side = boxSwitch.Style.boxSize;
            tf = point(1) >= corner(1) && point(1) <= corner(1) + boxSwitch.Spec.width && ...
                point(2) >= corner(2) - 4 && point(2) <= corner(2) + side + 4;
        end

        function press(boxSwitch, ~, ~)
            name = boxSwitch.Spec.property;
            boxSwitch.Plugin.(name) = ~boxSwitch.Plugin.(name);
            refresh(boxSwitch);
        end

        function drag(~, ~)
        end

        function release(~)
        end

        function refresh(boxSwitch)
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

        function setVisible(boxSwitch, isVisible)
            set(boxSwitch.Handles, 'Visible', matlab.lang.OnOffSwitchState(isVisible));
        end
    end
end
