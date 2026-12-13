function freqHz = spaceCrossovers(freqHz, heldIndex, minSpacingOct, rangeHz)
%SPACECROSSOVERS Keeps neighbouring crossover frequencies a minimum distance apart.
%   freqHz = mue.spaceCrossovers(freqHz, heldIndex, minSpacingOct, rangeHz)
%   returns the crossover frequencies with at least minSpacingOct octaves
%   between neighbours. The frequency with index heldIndex is the one the
%   user is moving: it keeps its value, and it pushes the others along
%   when it comes too close to them. It stops only where the pushed
%   frequencies have reached the end of the range.
%
%   Inputs:
%     freqHz          crossover frequencies in Hz, ascending, size [numXovers, 1]
%     heldIndex       index of the frequency that pushes the others (1 .. numXovers)
%     minSpacingOct   smallest distance between neighbours in octaves (>= 0)
%     rangeHz         [lowest, highest] allowed frequency in Hz
%
%   Output:
%     freqHz          spaced frequencies in Hz, ascending, same size
%
%   The distance is a number of octaves, that is a frequency ratio, so the
%   narrowest band is equally wide for the ear wherever it lies: 0.5 octave
%   is 100 Hz to 141 Hz and also 4 kHz to 5.7 kHz.
%
%   Example: mue.spaceCrossovers([1000; 1100], 1, 0.5, [20 20000]) returns
%   [1000; 1414.2]: the low crossover pushed the high one up.
%
%   See also mue.processFrame, mue.designCrossover.

numXovers = size(freqHz, 1);
ratio = 2^minSpacingOct;        % frequency ratio between neighbours at the minimum distance

% The held frequency must leave room for the others between it and each
% end of the range.
lowestHeldHz = rangeHz(1) * ratio^(heldIndex - 1);
highestHeldHz = rangeHz(2) / ratio^(numXovers - heldIndex);
freqHz(heldIndex) = min(max(freqHz(heldIndex), lowestHeldHz), highestHeldHz);

% Push the frequencies above the held one upward.
for k = heldIndex + 1:numXovers
    freqHz(k) = max(freqHz(k), freqHz(k - 1) * ratio);
end

% Push the frequencies below the held one downward.
for k = heldIndex - 1:-1:1
    freqHz(k) = min(freqHz(k), freqHz(k + 1) / ratio);
end
end
