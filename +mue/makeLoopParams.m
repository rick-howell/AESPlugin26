function p = makeLoopParams(controls, components, state, band)
%MAKELOOPPARAMS Turns knob values and part deviations into loop coefficients.
%   p = mue.makeLoopParams(controls, components, state, band) prepares
%   everything mue.runGainLoop needs for one band and all its channels.
%
%   Inputs:
%     controls     struct of control values (see MUE.m, method getControls)
%     components   struct from mue.selectComponentSet
%     state        struct from mue.initState (fs, driftC, weighting filter)
%     band         band number, 1 = lowest
%
%   Output:
%     p            struct, see mue.runGainLoop
%
%   Where the analog model enters:
%     - Threshold of each channel = knob + part offset + temperature shift
%     - loop gain of each channel = nominal * part scale * temperature scale
%       (a transistor's transconductance is proportional to 1/T in kelvin)
%     - attack and release times = knob * part scale
%     - the short mean-square average takes a quarter of the shorter of
%       the two times, at most 5 ms (config.internalValues)
%
%   Every value is prepared in a local variable and the struct is filled at
%   the end, because code generation does not allow a struct to gain fields
%   after it has been read.
%
%   See also mue.runGainLoop, mue.makeGainLaw, mue.stepDrift.

internal = coder.const(config.internalValues());
numChannels = size(components.thresholdOffsetDb, 2);
fs = state.fs;

% Which signal the detector reads.
if controls.sidechainOn(band)
    detectorSource = 2;                 % external sidechain: gain follows another track
elseif internal.useFeedback
    detectorSource = 0;                 % own output: feedback loop
else
    detectorSource = 1;                 % band input: feedforward
end
isFeedback = (detectorSource == 0);

% Temperature: offset in degC from the nominal temperature.
tempLoopScale = internal.nominalTempK / (internal.nominalTempK + state.driftC);
tempThresholdShiftDb = internal.thresholdTempcoDbPerC * state.driftC;

upwardRatio = controls.upwardRatio;
if detectorSource == 2
    upwardRatio = 1;                    % a sidechain only turns the band down
end

law = repmat(mue.makeGainLaw(0, 1, 1, isFeedback, 1), 1, numChannels);
meanSquareCoeff = zeros(1, numChannels);
attackCoeff = zeros(1, numChannels);
releaseCoeff = zeros(1, numChannels);

for c = 1:numChannels
    thresholdDb = controls.thresholdDb(band) + components.thresholdOffsetDb(band, c) + tempThresholdShiftDb;
    loopGainScale = components.loopGainScale(band, c) * tempLoopScale;
    law(c) = mue.makeGainLaw(thresholdDb, upwardRatio, controls.downwardRatio, ...
        isFeedback, loopGainScale);

    % One-pole coefficient from a time constant: the average moves about
    % 63 % of the way to a new value in the given time, at any sample rate.
    attackS  = controls.attackMs  * 1e-3 * components.attackScale(band, c);
    releaseS = controls.releaseMs * 1e-3 * components.releaseScale(band, c);
    attackCoeff(c)  = min(1 - exp(-1 / (attackS  * fs)), internal.maxSmoothingCoeff);
    releaseCoeff(c) = min(1 - exp(-1 / (releaseS * fs)), internal.maxSmoothingCoeff);

    % The short mean-square average must be faster than attack and release,
    % or the two stages would make the feedback loop overshoot.
    meanSquareS = min(internal.maxMeanSquareTimeMs * 1e-3, ...
        internal.meanSquareTimeFraction * min(attackS, releaseS));
    meanSquareCoeff(c) = min(1 - exp(-1 / (meanSquareS * fs)), internal.maxSmoothingCoeff);
end

useWeighting = (controls.weighting == 1);
if useWeighting
    levelOffsetDb = internal.lufsOffsetDb;
else
    levelOffsetDb = 0;
end

p.law = law;
p.meanSquareCoeff = meanSquareCoeff;
p.attackCoeff = attackCoeff;
p.releaseCoeff = releaseCoeff;
p.detectorSource = detectorSource;
p.useWeighting = useWeighting;
p.weightB = state.weightB;
p.weightA = state.weightA;
p.levelOffsetDb = levelOffsetDb;
p.compensateLoop = internal.compensateLoopTimes;
p.stereoLink = internal.stereoLinkPct / 100;
end
