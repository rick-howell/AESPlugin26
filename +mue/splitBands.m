function [bands, state] = splitBands(x, state, coeffs)
%SPLITBANDS Splits a signal into frequency bands with the MUE crossover.
%   [bands, state] = mue.splitBands(x, state, coeffs)
%
%   Inputs:
%     x        audio frame, size [numSamples, numChannels]
%     state    filter memory from the previous frame, struct with
%                state.lp, state.hp   size [2, 2, numStages, numChannels]
%                state.ap             size [2, numStages, numStages, numChannels]
%              (created by mue.initState)
%     coeffs   struct from mue.designCrossover
%
%   Outputs:
%     bands    size [numSamples, numChannels, numStages+1]; band 1 is the
%              lowest. The bands of one channel add back to the input with
%              the phase of an all-pass filter (Linkwitz-Riley type).
%     state    filter memory for the next frame
%
%   Structure: stage s low-passes the signal into band s and high-passes
%   the rest on to stage s+1. Band s then goes through the all-pass of every
%   later stage, so that all bands have the same phase when they are summed.
%
%   See also mue.designCrossover, mue.processFrame.

[numSamples, numChannels] = size(x);
numStages = size(coeffs.lpB, 3);
numBands = numStages + 1;
bands = zeros(numSamples, numChannels, numBands);

for c = 1:numChannels
    rest = x(:, c);
    for s = 1:numStages
        low = rest;
        high = rest;
        % Two cascaded 2nd-order sections per side (the second one passes
        % the signal unchanged in the 12 dB/octave type).
        for section = 1:2
            [low, state.lp(:, section, s, c)] = filter( ...
                coeffs.lpB(section, :, s, c), coeffs.lpA(section, :, s, c), ...
                low, state.lp(:, section, s, c));
            [high, state.hp(:, section, s, c)] = filter( ...
                coeffs.hpB(section, :, s, c), coeffs.hpA(section, :, s, c), ...
                high, state.hp(:, section, s, c));
        end
        % Phase-align band s with the splits that come after it.
        for later = (s + 1):numStages
            [low, state.ap(:, s, later, c)] = filter( ...
                coeffs.apB(1, :, later, c), coeffs.apA(1, :, later, c), ...
                low, state.ap(:, s, later, c));
        end
        bands(:, c, s) = coeffs.bandSign(s) * low;
        rest = high;
    end
    bands(:, c, numBands) = coeffs.bandSign(numBands) * rest;
end
end
