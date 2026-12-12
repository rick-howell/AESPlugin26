function tailProbability = classifyTail(belowDb, slopeDbPerS, classifierOn, weights)
%CLASSIFYTAIL Probability that a quiet passage is a decaying tail, not a new note.
%   tailProbability = mue.classifyTail(belowDb, slopeDbPerS, classifierOn, weights)
%
%   A fixed Floor level cuts every quiet sound, including a quiet new note.
%   This function lets the floor act only when the passage looks like a
%   decaying tail.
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
%     tailProbability   0..1, same size as belowDb
%
%   EXTENSION POINT F25: scripts/trainTailClassifier.m (to be written) fits
%   the weights on dry notes with added reverb and stores them in
%   config.internalValues; then classifierOn is switched on. More features
%   (for example the slope of the full-band level) are added as extra
%   inputs here and extra columns of features in mue.computeFloor.
%
%   See also mue.computeFloor.

if classifierOn
    activation = weights(1) + weights(2) .* belowDb + weights(3) .* slopeDbPerS;
    tailProbability = 1 ./ (1 + exp(-activation));
else
    tailProbability = ones(size(belowDb));
end
end
