function y = saturate(x, ceilingLin)
%SATURATE Soft saturation after the gain element; acts as peak compression.
%   y = mue.saturate(x, ceilingLin) leaves small signals unchanged and bends
%   large ones smoothly toward +/- ceilingLin, so that the short level
%   overshoot at the start of a note (before the detector has reacted) is
%   compressed instead of clipped.
%
%   Inputs:
%     x            signal (any size), linear amplitude
%     ceilingLin   level the output approaches, linear amplitude (> 0)
%
%   Output:
%     y            same size as x, |y| < ceilingLin
%
%   The curve is ceiling * tanh(x / ceiling): slope 1 at zero, so levels
%   well below the ceiling pass without change.
%
%   EXTENSION POINT F26: replace tanh with the transfer curve of the
%   modeled transistor stage.
%   EXTENSION POINT F34: lower ceilingLin while the gain reduction is large
%   (power-supply sag), or raise the drive with gain reduction.
%   EXTENSION POINT F35: this memoryless curve creates harmonics above half
%   the sample rate; add oversampling or antiderivative anti-aliasing here.
%
%   See also mue.processFrame.

y = ceilingLin .* tanh(x ./ ceilingLin);
end
