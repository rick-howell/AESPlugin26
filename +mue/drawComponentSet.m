function [components, seed] = drawComponentSet(seed, numBands, numChannels, spread)
%DRAWCOMPONENTSET Random part deviations of one MUE hardware unit (Monte Carlo).
%   [components, seed] = mue.drawComponentSet(seed, numBands, numChannels, spread)
%   draws, for every band and channel, how far the modeled analog parts are
%   from their nominal values. One call describes one unit; MUE.m calls it
%   once when a plug-in instance is created, so every instance is a
%   different unit.
%
%   Inputs:
%     seed          generator state for mue.randomNormal (1 .. 2147483646)
%     numBands      number of bands
%     numChannels   number of channels (each channel gets its own parts)
%     spread        struct from config.componentSpread
%
%   Outputs:
%     components.thresholdOffsetDb   dB added to Threshold,            [numBands, numChannels]
%     components.loopGainScale    multiplier of the loop gain,   [numBands, numChannels]
%     components.attackScale      multiplier of the attack time, [numBands, numChannels]
%     components.releaseScale     multiplier of the release time,[numBands, numChannels]
%     components.xoverFreqScale   multiplier of each crossover frequency,
%                                 [numBands-1, numChannels]
%     components.xoverResScale    multiplier of each crossover resonance,
%                                 [numBands-1, numChannels]
%     seed                        generator state after the draws
%
%   How each deviation follows from the part tolerances (modeling
%   assumptions, stated here so they can be checked and replaced):
%     - Threshold: a transistor pair's base-emitter mismatch shifts the control
%       voltage of the gain cell; mV times dB per mV gives dB.
%     - Loop gain: set by the ratio of two resistors, so two independent
%       resistor errors add.
%     - Attack, release: an R-C time constant, so one resistor error and
%       one capacitor error add.
%     - Crossover frequency: 1/sqrt(R1*R2*C1*C2) of a 2nd-order section, so
%       each of the four errors counts half.
%     - Crossover resonance: set by part ratios; treated like a time constant.
%
%   EXTENSION POINT F27: per-component-type tables replace `spread`.
%   EXTENSION POINT F26: a transistor-level model draws the transistor
%   parameters themselves here instead of their effect on Threshold.
%
%   See also mue.selectComponentSet, mue.randomNormal, config.componentSpread.

numStages = numBands - 1;
clip = spread.sigmasPerTolerance;
resistorStd = spread.resistorTol / clip;
capacitorStd = spread.capacitorTol / clip;

thresholdStdDb = (spread.vbeMismatchMv / clip) * spread.gainCellDbPerMv;
loopGainStd = sqrt(2) * resistorStd;
timeStd = sqrt(resistorStd^2 + capacitorStd^2);
freqStd = sqrt((resistorStd^2 + capacitorStd^2) / 2);

% A small seed would make the first drawn number extreme (its first uniform
% number is close to 0), so the generator is advanced a few steps first.
warmUpSteps = 10;
for k = 1:warmUpSteps
    seed = mod(16807 * seed, 2147483647);
end

[draws, seed] = mue.randomNormal(seed, 4 * numBands * numChannels, clip);
bandDraws = reshape(draws, numBands, numChannels, 4);
components.thresholdOffsetDb = thresholdStdDb * bandDraws(:, :, 1);
components.loopGainScale  = 1 + loopGainStd * bandDraws(:, :, 2);
components.attackScale    = 1 + timeStd * bandDraws(:, :, 3);
components.releaseScale   = 1 + timeStd * bandDraws(:, :, 4);

[draws, seed] = mue.randomNormal(seed, 2 * numStages * numChannels, clip);
stageDraws = reshape(draws, numStages, numChannels, 2);
components.xoverFreqScale = 1 + freqStd * stageDraws(:, :, 1);
components.xoverResScale  = 1 + timeStd * stageDraws(:, :, 2);
end
