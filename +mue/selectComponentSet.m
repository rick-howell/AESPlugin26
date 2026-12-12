function components = selectComponentSet(drawn, variationOn, mismatchOn)
%SELECTCOMPONENTSET Applies the Component variation and L/R mismatch switches.
%   components = mue.selectComponentSet(drawn, variationOn, mismatchOn)
%
%   Inputs:
%     drawn         struct from mue.drawComponentSet (the unit as drawn)
%     variationOn   false: every part is nominal (no deviation at all)
%     mismatchOn    false: the right channel uses the left channel's parts,
%                   so both channels behave the same; true: each channel
%                   keeps its own parts, as two hardware units would
%
%   Output:
%     components    struct with the same fields and sizes as drawn
%
%   See also mue.drawComponentSet, mue.processFrame.

components = drawn;

if ~variationOn
    components.targetOffsetDb = zeros(size(drawn.targetOffsetDb));
    components.loopGainScale  = ones(size(drawn.loopGainScale));
    components.attackScale    = ones(size(drawn.attackScale));
    components.releaseScale   = ones(size(drawn.releaseScale));
    components.xoverFreqScale = ones(size(drawn.xoverFreqScale));
    components.xoverResScale  = ones(size(drawn.xoverResScale));
elseif ~mismatchOn
    numChannels = size(drawn.targetOffsetDb, 2);
    for c = 2:numChannels
        components.targetOffsetDb(:, c) = drawn.targetOffsetDb(:, 1);
        components.loopGainScale(:, c)  = drawn.loopGainScale(:, 1);
        components.attackScale(:, c)    = drawn.attackScale(:, 1);
        components.releaseScale(:, c)   = drawn.releaseScale(:, 1);
        components.xoverFreqScale(:, c) = drawn.xoverFreqScale(:, 1);
        components.xoverResScale(:, c)  = drawn.xoverResScale(:, 1);
    end
end
end
