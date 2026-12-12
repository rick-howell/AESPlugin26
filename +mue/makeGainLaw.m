function law = makeGainLaw(targetDb, upwardRatio, downwardRatio, isFeedback, loopGainScale)
%MAKEGAINLAW Builds the gain-law struct that mue.computeGainDb uses.
%   law = mue.makeGainLaw(targetDb, upwardRatio, downwardRatio,
%   isFeedback, loopGainScale)
%
%   Inputs:
%     targetDb        level the band moves toward, dB
%     upwardRatio     :1 ratio below Target (>= 1; 2 means 2 dB of input
%                     change give 1 dB of output change)
%     downwardRatio   :1 ratio above Target (>= 1)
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

law.targetDb    = targetDb;
law.slopeUp     = slopeUp;
law.slopeDown   = slopeDown;
law.kneeWidthDb = internal.kneeWidthDb;
law.maxBoostDb  = internal.maxBoostDb;
law.maxCutDb    = internal.maxCutDb;
end
