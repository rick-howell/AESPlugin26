classdef Selector < handle
%SELECTOR A choice between a few named settings on MUE's panel.
%   selector = mueview.Selector(canvas, plugin, style, spec) draws a dark
%   field that shows the present choice, with a label above it, and
%   connects it to one control of a MUE object. Each click moves on to the
%   next choice; after the last one comes the first again.
%
%   Inputs of the constructor:
%     canvas   axes of the panel, in pixels, y downward
%     plugin   MUE object
%     style    struct from mueview.panelStyle
%     spec     struct that describes the selector:
%                property   name of the MUE property, for example "Weighting"
%                label      text above the field
%                values     the values the property can take (enumeration array)
%                names      text shown for each value (string array, same size)
%                position   [x, y, width, height] of the field, pixels,
%                           x and y of its upper left corner
%
%   See also mueview.openPanel, mueview.Knob, mueview.BoxSwitch.

    properties (Access = private)
        Plugin          % MUE object
        Style           % struct from mueview.panelStyle
        Spec            % struct that describes the selector (see above)
        ChoiceText      % text of the present choice
        Handles         % every drawn object of the selector
        ShownIndex = 0  % index of the choice that is drawn at the moment
    end

    methods
        function selector = Selector(canvas, plugin, style, spec)
            selector.Plugin = plugin;
            selector.Style = style;
            selector.Spec = spec;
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
            refresh(selector);
        end

        function tf = isHit(selector, point)
            % True when the point (canvas pixels) is on the field.
            position = selector.Spec.position;
            tf = point(1) >= position(1) && point(1) <= position(1) + position(3) && ...
                point(2) >= position(2) && point(2) <= position(2) + position(4);
        end

        function press(selector, ~, ~)
            % Moves on to the next choice.
            values = selector.Spec.values;
            nextIndex = mod(presentIndex(selector), numel(values)) + 1;
            selector.Plugin.(selector.Spec.property) = values(nextIndex);
            refresh(selector);
        end

        function drag(~, ~)
        end

        function release(~)
        end

        function refresh(selector)
            % Shows the name of the present choice when it has changed.
            index = presentIndex(selector);
            if index == selector.ShownIndex
                return
            end
            selector.ShownIndex = index;
            selector.ChoiceText.String = selector.Spec.names(index);
        end

        function setVisible(selector, isVisible)
            set(selector.Handles, 'Visible', matlab.lang.OnOffSwitchState(isVisible));
        end
    end

    methods (Access = private)
        function index = presentIndex(selector)
            % Index of the property's present value in the list of values.
            index = find(selector.Spec.values == selector.Plugin.(selector.Spec.property), 1);
        end
    end
end
