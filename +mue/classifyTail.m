function tailProbability = classifyTail(belowDb, slopeDbPerS, classifierOn, weights)
%CLASSIFYTAIL Probability that a quiet passage is a tail or steady sound, not a starting note.
%   tailProbability = mue.classifyTail(belowDb, slopeDbPerS, classifierOn, weights)
%
%   A fixed Floor level acts on every quiet sound, including the start of a
%   quiet new note. This function lets the Floor hold back while a band's
%   level rises clearly, and act fully on decaying sound (reverb tails) and
%   on steady sound (hiss).
%
%   Inputs:
%     belowDb        how far the band input is below Floor, dB (positive below)
%     slopeDbPerS    smoothed slope of the band input level, dB per second
%                    (negative while a sound decays)
%     classifierOn   false: returns 1 everywhere (the floor is a plain
%                    threshold rule); true: logistic regression below
%     weights        [bias, weight of belowDb, weight of slopeDbPerS]
%
%   Output:
%     tailProbability   0..1, same size as belowDb; the Floor acts in
%                       proportion to it (see mue.computeFloor)
%
%   The weights in config.internalValues were fitted by
%   scripts/trainTailClassifier.m on synthesized notes, hiss and added
%   reverberation; that script prints the accuracy on clips it did not use
%   for the fit. FEATURES.md, row F25, states the measured numbers and the
%   limits (for example, a held quiet note is treated like hiss once its
%   level has stopped rising).
%
%   More inputs (for example the slope of the full-band level) are added as
%   further elements of weights here and further columns of features in
%   mue.computeFloor.
%
%   See also mue.computeFloor, config.internalValues.

if classifierOn
    activation = weights(1) + weights(2) .* belowDb + weights(3) .* slopeDbPerS;
    tailProbability = 1 ./ (1 + exp(-activation));
else
    tailProbability = ones(size(belowDb));
end
end
