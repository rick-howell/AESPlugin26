function [boostScale, floorCutDb, state, features] = computeFloor(x, state, p)
%COMPUTEFLOOR Floor of one band: removes the boost from quiet tails, then expands.
%   [boostScale, floorCutDb, state, features] = mue.computeFloor(x, state, p)
%
%   Upward compression raises everything below Threshold, including reverb
%   tails and hiss. The floor measures the level of the band INPUT (before
%   any gain) and, below the Floor level, first removes the boost and then
%   lowers the band further.
%
%   Inputs:
%     x       band input of one channel, size [numSamples, 1]
%     state   [meanSquare; previousLevelDb; slopeDbPerS], size [3, 1]
%     p       struct from mue.makeFloorParams:
%               floorDb, kneeDb, expansionRatio, maxCutDb   (dB, dB, :1, dB)
%               attackCoeff, releaseCoeff, slopeCoeff       (per sample, 0..1)
%               fs                                          (Hz)
%               classifierOn, classifierWeights             (see mue.classifyTail)
%
%   Outputs:
%     boostScale   0..1, multiplies the upward gain (1 = boost allowed)
%     floorCutDb   <= 0, extra gain in dB below the Floor
%     state        memory for the next frame
%     features     [dB below Floor, level slope in dB/s], size [numSamples, 2];
%                  the inputs of the tail-or-note classifier (F25) and of
%                  its training script
%
%   EXTENSION POINT F33: a floor that follows the measured noise level
%   replaces p.floorDb here; a floor linked across bands combines the
%   belowDb values of all bands in mue.processFrame.
%
%   See also mue.classifyTail, mue.makeFloorParams, mue.runGainLoop.

numSamples = size(x, 1);
levelDb = zeros(numSamples, 1);
slopeDbPerS = zeros(numSamples, 1);

meanSquare = state(1);
previousLevelDb = state(2);
slope = state(3);

for n = 1:numSamples
    % Mean-square level of the band input with separate rise and fall times.
    power = x(n) * x(n);
    if power > meanSquare
        meanSquare = meanSquare + p.attackCoeff * (power - meanSquare);
    else
        meanSquare = meanSquare + p.releaseCoeff * (power - meanSquare);
    end
    level = 10 * log10(meanSquare + 1e-12);      % 1e-12 keeps silence at -120 dB

    % Smoothed slope of the level in dB per second: negative while a sound decays.
    slope = slope + p.slopeCoeff * ((level - previousLevelDb) * p.fs - slope);
    previousLevelDb = level;

    levelDb(n) = level;
    slopeDbPerS(n) = slope;
end
state = [meanSquare; previousLevelDb; slope];

% How far the input is below the Floor (positive below it).
belowDb = p.floorDb - levelDb;

% 0 above the knee, 1 below it, linear in between.
amount = min(max(belowDb ./ p.kneeDb + 0.5, 0), 1);

% The classifier decides how much of the floor acts (1 everywhere while it is off).
tailProbability = mue.classifyTail(belowDb, slopeDbPerS, p.classifierOn, p.classifierWeights);
amount = amount .* tailProbability;

boostScale = 1 - amount;
floorCutDb = -min(amount .* (p.expansionRatio - 1) .* max(belowDb, 0), p.maxCutDb);
features = [belowDb, slopeDbPerS];
end
