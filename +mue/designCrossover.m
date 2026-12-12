function coeffs = designCrossover(freqHz, resonance, fs, xoverType)
%DESIGNCROSSOVER Filter coefficients of the MUE band-splitting crossover.
%   coeffs = mue.designCrossover(freqHz, resonance, fs, xoverType) designs
%   one split stage per crossover frequency and per channel. Stage s splits
%   off band s as a low-pass output and passes the high-pass output on to
%   stage s+1 (see mue.splitBands).
%
%   Inputs:
%     freqHz      crossover frequencies in Hz, size [numStages, numChannels],
%                 rising with the stage number
%     resonance   Q of each stage, same size as freqHz (used only by the
%                 state variable type; 0.5 gives a flat sum of the bands)
%     fs          sample rate in Hz
%     xoverType   1 = Linkwitz-Riley, 24 dB/octave (bands add back to a
%                     flat magnitude)
%                 2 = state variable, 12 dB/octave, resonant
%
%   Output:
%     coeffs.lpB, coeffs.lpA   low-pass biquads,  size [2, 3, numStages, numChannels]
%     coeffs.hpB, coeffs.hpA   high-pass biquads, same size
%     coeffs.apB, coeffs.apA   all-pass that phase-aligns earlier bands with
%                              this stage, size [1, 3, numStages, numChannels]
%     coeffs.bandSign          +1 or -1 per band, size [numStages+1, 1]
%
%   All filters are analog prototypes mapped with the bilinear transform and
%   frequency pre-warping (K = tan(pi*fc/fs)), so the crossover frequency is
%   exact at every sample rate.
%
%   EXTENSION POINT F37: add a type here (subtractive split that sums
%   exactly, LC-ladder model) and a member in MueXoverType.m.
%   EXTENSION POINT F26: a per-sample state variable structure with
%   transistor nonlinearity replaces the biquads of type 2 here and the
%   filter calls in mue.splitBands.
%
%   See also mue.splitBands, mue.initState, MueXoverType.

internal = coder.const(config.internalValues());
[numStages, numChannels] = size(freqHz);

coeffs.lpB = zeros(2, 3, numStages, numChannels);
coeffs.lpA = zeros(2, 3, numStages, numChannels);
coeffs.hpB = zeros(2, 3, numStages, numChannels);
coeffs.hpA = zeros(2, 3, numStages, numChannels);
coeffs.apB = zeros(1, 3, numStages, numChannels);
coeffs.apA = zeros(1, 3, numStages, numChannels);
coeffs.bandSign = ones(numStages + 1, 1);

identityB = [1 0 0];
identityA = [1 0 0];
butterworthQ = 1/sqrt(2);

for c = 1:numChannels
    for s = 1:numStages
        % Keep the frequency inside the range the bilinear transform can map.
        fc = min(max(freqHz(s, c), internal.minXoverHz), internal.maxXoverFractionOfFs * fs);
        warped = tan(pi * fc / fs);

        if xoverType == 2
            % State variable type: one resonant 2nd-order section per side.
            q = max(resonance(s, c), 0.1);
            [lowB, lowA]   = lowpassBiquad(warped, q);
            [highB, highA] = highpassBiquad(warped, q);
            coeffs.lpB(:, :, s, c) = [lowB; identityB];
            coeffs.lpA(:, :, s, c) = [lowA; identityA];
            coeffs.hpB(:, :, s, c) = [highB; identityB];
            coeffs.hpA(:, :, s, c) = [highA; identityA];
            % With Q = 0.5, low-pass minus high-pass is a 1st-order all-pass.
            [coeffs.apB(1, :, s, c), coeffs.apA(1, :, s, c)] = allpassFirstOrder(warped);
        else
            % Linkwitz-Riley 4th order: two equal Butterworth sections per side.
            [lowB, lowA]   = lowpassBiquad(warped, butterworthQ);
            [highB, highA] = highpassBiquad(warped, butterworthQ);
            coeffs.lpB(:, :, s, c) = [lowB; lowB];
            coeffs.lpA(:, :, s, c) = [lowA; lowA];
            coeffs.hpB(:, :, s, c) = [highB; highB];
            coeffs.hpA(:, :, s, c) = [highA; highA];
            % Low-pass plus high-pass of this type is a 2nd-order all-pass.
            [coeffs.apB(1, :, s, c), coeffs.apA(1, :, s, c)] = allpassBiquad(warped, butterworthQ);
        end
    end
end

if xoverType == 2
    % A 12 dB/octave pair is 180 degrees apart at the crossover, so every
    % second band is inverted to make the bands add instead of cancel.
    for b = 1:(numStages + 1)
        coeffs.bandSign(b) = (-1)^(b - 1);
    end
end
end

function [b, a] = lowpassBiquad(warped, q)
%LOWPASSBIQUAD H(s) = 1 / (s^2 + s/q + 1), bilinear transform.
normalizer = 1 / (1 + warped/q + warped^2);
b = [warped^2, 2*warped^2, warped^2] * normalizer;
a = [1, 2*(warped^2 - 1)*normalizer, (1 - warped/q + warped^2)*normalizer];
end

function [b, a] = highpassBiquad(warped, q)
%HIGHPASSBIQUAD H(s) = s^2 / (s^2 + s/q + 1), bilinear transform.
normalizer = 1 / (1 + warped/q + warped^2);
b = [1, -2, 1] * normalizer;
a = [1, 2*(warped^2 - 1)*normalizer, (1 - warped/q + warped^2)*normalizer];
end

function [b, a] = allpassBiquad(warped, q)
%ALLPASSBIQUAD H(s) = (s^2 - s/q + 1) / (s^2 + s/q + 1), bilinear transform.
normalizer = 1 / (1 + warped/q + warped^2);
a = [1, 2*(warped^2 - 1)*normalizer, (1 - warped/q + warped^2)*normalizer];
b = [a(3), a(2), 1];
end

function [b, a] = allpassFirstOrder(warped)
%ALLPASSFIRSTORDER H(s) = (1 - s) / (1 + s), bilinear transform, stored as a biquad.
coefficient = (warped - 1) / (warped + 1);
b = [coefficient, 1, 0];
a = [1, coefficient, 0];
end
