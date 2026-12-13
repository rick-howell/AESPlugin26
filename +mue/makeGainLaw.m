function law = makeGainLaw(thresholdDb, upwardRatio, downwardRatio, isFeedback, loopGainScale)
%MAKEGAINLAW Builds the gain-law struct that mue.computeGainDb uses.
%   law = mue.makeGainLaw(thresholdDb, upwardRatio, downwardRatio,
%   isFeedback, loopGainScale)
%
%   Inputs:
%     thresholdDb        level the band moves toward, dB
%     upwardRatio     :1 ratio below Threshold (>= 1; 2 means 2 dB of input
%                     change give 1 dB of output change)
%     downwardRatio   :1 ratio above Threshold (>= 1)
%     isFeedback      true when the detector reads the gain element's
%                     output, false when it reads the band input or the
%                     sidechain
%     loopGainScale   multiplier of the loop gain from component deviations
%                     and temperature (1 = nominal parts)
%
%   Output:
%     law             struct, see mue.computeGainDb
%
%   Why two slope formulas: for a ratio R the output must change 1/R dB per
%   dB of input. A feedback detector sees the output, so the gain must
%   change (R - 1) dB per dB of detected level. A feedforward detector sees
%   the input, so the gain must change (1 - 1/R) dB per dB of detected
%   level. Abel and Berners, "On Peak-Detecting and RMS Feedback and
%   Feedforward Compressors", AES Convention Paper 5914, 2003 (section 2.1,
%   "Gain Computer"; in Research Papers/) derive the feedback gain computer
%   for a given static curve in the same way.
%
%   See also mue.computeGainDb, config.internalValues.

internal = coder.const(config.internalValues());
depth = internal.depthPct / 100;

% Depth scales the amount of ratio: 0 gives 1:1, 1 gives the set ratio.
effectiveUp   = 1 + (upwardRatio   - 1) * depth;
effectiveDown = 1 + (downwardRatio - 1) * depth;

if isFeedback
    slopeUp   = (effectiveUp   - 1) * loopGainScale;
    slopeDown = (effectiveDown - 1) * loopGainScale;
else
    slopeUp   = (1 - 1/effectiveUp)   * loopGainScale;
    slopeDown = (1 - 1/effectiveDown) * loopGainScale;
end

% Width of the corner at Threshold on each side, in detected level. A
% feedback detector reads the output, and near Threshold one dB of output
% level stands for (1 + slope) dB of input level, which is the ratio. Each
% side is therefore made narrower by its ratio, so that the corner covers
% about kneeWidthDb of input level at every ratio. Without this, a 6 dB
% corner in output level reached 60 dB of input level at 20:1. A
% feedforward detector reads the input, so its corner needs no change.
halfKneeDb = internal.kneeWidthDb / 2;
if isFeedback
    kneeAboveDb = halfKneeDb / (1 + slopeDown);
    kneeBelowDb = halfKneeDb / (1 + slopeUp);
else
    kneeAboveDb = halfKneeDb;
    kneeBelowDb = halfKneeDb;
end

law.thresholdDb    = thresholdDb;
law.slopeUp     = slopeUp;
law.slopeDown   = slopeDown;
law.kneeAboveDb = kneeAboveDb;
law.kneeBelowDb = kneeBelowDb;
law.limitKneeDb = internal.kneeWidthDb;
law.maxBoostDb  = internal.maxBoostDb;
law.maxCutDb    = internal.maxCutDb;
end
