function [out, state] = applyAutoGain(in, processed, state, p)
%APPLYAUTOGAIN Matches the loudness of the processed signal to the input's.
%   [out, state] = mue.applyAutoGain(in, processed, state, p) measures the
%   K-weighted loudness of the plug-in input and of the processed signal
%   and applies the difference as a slow gain, so that turning the
%   compressor's knobs changes the dynamics but not the overall loudness.
%
%   Inputs:
%     in          plug-in input, size [numSamples, numChannels]
%     processed   sum of the processed bands, same size as in
%     state       struct from mue.initState (field autoGain):
%                   zIn, zOut            K-weighting filter memory,
%                                        size [2, 2, numChannels]
%                   smoothIn, smoothOut  memory of the two loudness averages
%     p           struct:
%                   weightB, weightA   K-weighting biquads, size [2, 3]
%                   coeff              per-sample coefficient of the average
%                   maxGainDb          limit of the correction, dB
%
%   Outputs:
%     out     processed signal with the loudness correction applied
%     state   memory for the next frame
%
%   Both averages are computed for every sample (not once per frame), so
%   the output does not depend on the frame size.
%
%   See also mue.processFrame, mue.designKWeighting.

[numSamples, numChannels] = size(in);
powerIn = zeros(numSamples, 1);
powerOut = zeros(numSamples, 1);

for c = 1:numChannels
    weightedIn = in(:, c);
    weightedOut = processed(:, c);
    for section = 1:2
        [weightedIn, state.zIn(:, section, c)] = filter(p.weightB(section, :), ...
            p.weightA(section, :), weightedIn, state.zIn(:, section, c));
        [weightedOut, state.zOut(:, section, c)] = filter(p.weightB(section, :), ...
            p.weightA(section, :), weightedOut, state.zOut(:, section, c));
    end
    % Mean power over the channels, as loudness measurement sums channels.
    powerIn = powerIn + weightedIn.^2 / numChannels;
    powerOut = powerOut + weightedOut.^2 / numChannels;
end

% One-pole averages: y(n) = y(n-1) + coeff * (x(n) - y(n-1)).
smoothB = p.coeff;
smoothA = [1, p.coeff - 1];
[meanSquareIn, state.smoothIn] = filter(smoothB, smoothA, powerIn, state.smoothIn);
[meanSquareOut, state.smoothOut] = filter(smoothB, smoothA, powerOut, state.smoothOut);

% Below -90 dB both averages count as silence and the correction returns to 0 dB.
silencePower = 1e-9;
gainDb = 10 * log10((meanSquareIn + silencePower) ./ (meanSquareOut + silencePower));
gainDb = min(max(gainDb, -p.maxGainDb), p.maxGainDb);

out = processed .* 10.^(gainDb / 20);
end
