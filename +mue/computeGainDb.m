function [gainDb, loopGain] = computeGainDb(levelDb, law)
%COMPUTEGAINDB Static gain law of one MUE band: boost below Threshold, cut above.
%   [gainDb, loopGain] = mue.computeGainDb(levelDb, law) returns the gain
%   that the gain element should apply for a detected level.
%
%   Inputs:
%     levelDb   detected level in dB (scalar or array)
%     law       struct from mue.makeGainLaw with the fields
%                 thresholdDb     level the loop moves toward, dB
%                 slopeUp      dB of boost per dB below Threshold (>= 0)
%                 slopeDown    dB of cut per dB above Threshold (>= 0)
%                 kneeWidthDb  width of each smoothed corner, dB (>= 0)
%                 maxBoostDb   largest boost, dB (> 0)
%                 maxCutDb     largest cut, dB (> 0)
%
%   Outputs:
%     gainDb    gain to apply in dB, same size as levelDb
%               (-maxCutDb <= gainDb <= maxBoostDb)
%     loopGain  how many dB the gain changes per dB of level change
%               (>= 0); mue.runGainLoop uses it to keep the feedback loop
%               stable and its times equal to the knob values
%
%   The law has three corners: at Threshold (when slopeUp differs from
%   slopeDown), at the largest boost and at the largest cut. Each corner is
%   replaced by a quadratic section of width kneeWidthDb, the same knee
%   form as in Giannoulis, Massberg and Reiss, "Digital Dynamic Range
%   Compressor Design - A Tutorial and Analysis", JAES 2012 (see
%   Research Papers/), applied here to all three corners.
%
%   EXTENSION POINT F10: a Knee knob only needs law.kneeWidthDb to come
%   from a control instead of config.internalValues.
%
%   See also mue.makeGainLaw, mue.runGainLoop.

kneeDb = max(law.kneeWidthDb, 1e-6);       % avoids a division by zero for a hard knee

% Error in dB: positive when the level is below Threshold (boost wanted).
errorDb = law.thresholdDb - levelDb;

% Corner at Threshold. kneePosition runs from 0 to kneeDb across the knee, so
% the slope moves linearly from slopeDown to slopeUp inside the knee.
kneePosition = min(max(errorDb + kneeDb/2, 0), kneeDb);
rawGainDb = law.slopeDown .* errorDb + (law.slopeUp - law.slopeDown) .* ...
    (kneePosition.^2 ./ (2*kneeDb) + max(errorDb - kneeDb/2, 0));
rawSlope = law.slopeDown + (law.slopeUp - law.slopeDown) .* (kneePosition ./ kneeDb);

% Smooth limit at the largest boost: the gain element cannot give more.
[boostLimitedDb, boostSlope] = softUpperLimit(rawGainDb, law.maxBoostDb, kneeDb);

% Smooth limit at the largest cut: the same form applied to the negated gain.
[negatedCutDb, cutSlope] = softUpperLimit(-boostLimitedDb, law.maxCutDb, kneeDb);

gainDb = -negatedCutDb;
loopGain = rawSlope .* boostSlope .* cutSlope;
end

function [limited, slope] = softUpperLimit(value, limit, kneeDb)
%SOFTUPPERLIMIT Limits value to limit with a quadratic transition of width kneeDb.
%   slope is the derivative of limited with respect to value (1 below the
%   knee, 0 above it).
kneePosition = min(max(value - (limit - kneeDb/2), 0), kneeDb);
limited = value - kneePosition.^2 ./ (2*kneeDb) - max(value - (limit + kneeDb/2), 0);
slope = 1 - kneePosition ./ kneeDb;
end
