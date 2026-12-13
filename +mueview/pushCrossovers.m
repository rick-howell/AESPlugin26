function freqHz = pushCrossovers(freqHz, heldIndex, gapBark, rangeHz)
%PUSHCROSSOVERS Crossover frequencies while one of them is dragged on the panel.
%   freqHz = mueview.pushCrossovers(freqHz, heldIndex, gapBark, rangeHz)
%   returns the crossover frequencies with at least gapBark between
%   neighbours. The frequency with index heldIndex is the one under the
%   mouse: it keeps its value and pushes the others along when it comes
%   too close to them. It stops only where the pushed frequencies have
%   reached the end of the range.
%
%   Inputs:
%     freqHz      crossover frequencies in Hz, size [numXovers, 1]; index 1
%                 is the lowest crossover
%     heldIndex   index of the frequency that pushes the others (1 .. numXovers)
%     gapBark     smallest distance between neighbours in Bark
%                 (config.internalValues, minXoverGapBark)
%     rangeHz     [lowest, highest] allowed frequency in Hz
%
%   Output:
%     freqHz      spaced frequencies in Hz, rising, same size
%
%   How this relates to mue.spaceCrossovers: that function turns the two
%   knob values into the frequencies the sound uses and moves close knobs
%   apart around their centre, because it cannot know which knob moved.
%   The panel knows which line is under the mouse, so here that line stays
%   under the mouse and only the other one moves. The panel then sets both
%   knobs to the result, which is already gapBark apart, so
%   mue.spaceCrossovers leaves it as it is.
%
%   Bark scale, as in mue.spaceCrossovers: H. Traunmueller, "Analytical
%   expressions for the tonotopic sensory scale," J. Acoust. Soc. Am.
%   88(1), 1990, pp. 97-100: z = 26.81 f / (1960 + f) - 0.53, f in Hz.
%
%   See also mue.spaceCrossovers, mueview.BandGraph.

numXovers = size(freqHz, 1);
bark = hzToBark(freqHz);
rangeBark = hzToBark(rangeHz);

% The held frequency must leave room for the others between it and each
% end of the range.
lowestHeld = rangeBark(1) + (heldIndex - 1) * gapBark;
highestHeld = rangeBark(2) - (numXovers - heldIndex) * gapBark;
bark(heldIndex) = min(max(bark(heldIndex), lowestHeld), highestHeld);

% Push the frequencies above the held one upward.
for k = heldIndex + 1:numXovers
    bark(k) = max(bark(k), bark(k - 1) + gapBark);
end

% Push the frequencies below the held one downward.
for k = heldIndex - 1:-1:1
    bark(k) = min(bark(k), bark(k + 1) - gapBark);
end

freqHz = barkToHz(bark);
end

function z = hzToBark(f)
%HZTOBARK Critical-band rate in Bark (Traunmueller 1990).
z = 26.81 * f ./ (1960 + f) - 0.53;
end

function f = barkToHz(z)
%BARKTOHZ Inverse of hzToBark.
f = 1960 * (z + 0.53) ./ (26.28 - z);
end
