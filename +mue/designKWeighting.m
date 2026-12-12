function [b, a] = designKWeighting(fs)
%DESIGNKWEIGHTING K-weighting filter (the weighting LUFS uses) for any sample rate.
%   [b, a] = mue.designKWeighting(fs) returns two biquads: a high shelf
%   (about +4 dB above 1.7 kHz) followed by a high-pass at about 38 Hz.
%   Together they are the K-weighting of ITU-R BS.1770, which the standard
%   states as coefficients at 48 kHz only.
%
%   Input:
%     fs   sample rate in Hz (> 4 kHz)
%
%   Outputs:
%     b    numerator coefficients, size [2, 3] (row 1 shelf, row 2 high-pass)
%     a    denominator coefficients, size [2, 3], a(:,1) = 1
%
%   Method: each biquad is described by an analog prototype (frequency, Q
%   and shelf gain chosen so that the result at 48 kHz equals the published
%   coefficients) and mapped with the bilinear transform at the requested
%   sample rate. tests/tDesignKWeighting.m checks the 48 kHz result against
%   the coefficients printed in ITU-R BS.1770.
%
%   EXTENSION POINT F30: level-dependent equal-loudness weighting and a
%   user low-cut and high-cut for the detector go next to this function.
%
%   See also mue.runGainLoop, mue.initState.

% High shelf prototype.
shelfHz = 1681.974450955533;
shelfGainDb = 3.999843853973347;
shelfQ = 0.7071752369554196;
warped = tan(pi * shelfHz / fs);
gainHigh = 10^(shelfGainDb / 20);
gainBand = gainHigh^0.4996667741545416;
normalizer = 1 / (1 + warped/shelfQ + warped^2);
shelfB = [gainHigh + gainBand*warped/shelfQ + warped^2, ...
          2*(warped^2 - gainHigh), ...
          gainHigh - gainBand*warped/shelfQ + warped^2] * normalizer;
shelfA = [1, 2*(warped^2 - 1)*normalizer, (1 - warped/shelfQ + warped^2)*normalizer];

% High-pass prototype.
highpassHz = 38.13547087602444;
highpassQ = 0.5003270373238773;
warped = tan(pi * highpassHz / fs);
normalizer = 1 / (1 + warped/highpassQ + warped^2);
highpassB = [1, -2, 1];
highpassA = [1, 2*(warped^2 - 1)*normalizer, (1 - warped/highpassQ + warped^2)*normalizer];

b = [shelfB; highpassB];
a = [shelfA; highpassA];
end
