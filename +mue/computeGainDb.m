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
%                 kneeAboveDb  how far above Threshold, in detected level,
%                              the corner at Threshold starts, dB (>= 0)
%                 kneeBelowDb  how far below Threshold, in detected level,
%                              the corner at Threshold ends, dB (>= 0)
%                 limitKneeDb  width of the corners at the largest boost
%                              and the largest cut, dB (>= 0)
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
%   replaced by a quadratic section, the knee form of Giannoulis, Massberg
%   and Reiss, "Digital Dynamic Range Compressor Design - A Tutorial and
%   Analysis", JAES 2012 (see Research Papers/), applied here to all three
%   corners. The corner at Threshold may reach further on one side than on
%   the other (kneeAboveDb, kneeBelowDb): mue.makeGainLaw makes each side
%   narrower by its ratio, so that with a feedback detector the corner
%   covers the same width of INPUT level at every ratio. With equal sides
%   the section is the quadratic knee of the paper.
%
%   EXTENSION POINT F10: a Knee knob only needs the knee width in
%   mue.makeGainLaw to come from a control instead of config.internalValues.
%
%   See also mue.makeGainLaw, mue.runGainLoop.

% Error in dB: positive when the level is below Threshold (boost wanted).
errorDb = law.thresholdDb - levelDb;

% Corner at Threshold, then the smooth limit at the largest boost (the gain
% element cannot give more), then the same limit form applied to the
% negated gain for the largest cut.
[rawGainDb, rawSlope] = targetCorner(errorDb, law);
limitKneeDb = max(law.limitKneeDb, 1e-6);   % avoids a division by zero for a hard knee
[boostLimitedDb, boostSlope] = softUpperLimit(rawGainDb, law.maxBoostDb, limitKneeDb);
[negatedCutDb, cutSlope] = softUpperLimit(-boostLimitedDb, law.maxCutDb, limitKneeDb);

gainDb = -negatedCutDb;
loopGain = rawSlope .* boostSlope .* cutSlope;
end

function [gainDb, slope] = targetCorner(errorDb, law)
%TARGETCORNER Gain at Threshold: slopeDown above, slopeUp below, one smooth corner.
%   The two straight lines (gain = slopeDown*error above Threshold and
%   slopeUp*error below it) meet at Threshold. Between error = -kneeAboveDb
%   and error = +kneeBelowDb they are replaced by a quadratic Bezier
%   curve whose control point is that meeting point, so the curve touches
%   both lines at its ends and its slope moves smoothly from slopeDown to
%   slopeUp. Outside the corner the curve is the straight lines themselves.
aboveDb = max(law.kneeAboveDb, 1e-6);       % avoids a division by zero for a hard knee
belowDb = max(law.kneeBelowDb, 1e-6);

% Distance into the corner from its upper-level end (0 to aboveDb + belowDb).
insideDb = min(max(errorDb + aboveDb, 0), aboveDb + belowDb);

% Curve parameter t (0 at the upper-level end, 1 at the lower-level end):
% the root in [0, 1] of the Bezier abscissa equation
% (belowDb - aboveDb)*t^2 + 2*aboveDb*t = insideDb, written in a form that
% stays accurate when the two sides are equal.
t = insideDb ./ (aboveDb + sqrt(aboveDb^2 + (belowDb - aboveDb) .* insideDb));

% Gain on the curve, plus the straight lines beyond each end of the corner.
gainDb = -law.slopeDown * aboveDb .* (1 - t).^2 + law.slopeUp * belowDb .* t.^2 ...
    + law.slopeDown .* min(errorDb + aboveDb, 0) ...
    + law.slopeUp   .* max(errorDb - belowDb, 0);

% Slope of the curve (dGain/dError): a weighted mean of the two slopes,
% equal to slopeDown or slopeUp outside the corner.
slope = (law.slopeDown * aboveDb .* (1 - t) + law.slopeUp * belowDb .* t) ./ ...
        (aboveDb .* (1 - t) + belowDb .* t);
end

function [limited, slope] = softUpperLimit(value, limit, kneeDb)
%SOFTUPPERLIMIT Limits value to limit with a quadratic transition of width kneeDb.
%   slope is the derivative of limited with respect to value (1 below the
%   knee, 0 above it).
kneePosition = min(max(value - (limit - kneeDb/2), 0), kneeDb);
limited = value - kneePosition.^2 ./ (2*kneeDb) - max(value - (limit + kneeDb/2), 0);
slope = 1 - kneePosition ./ kneeDb;
end
