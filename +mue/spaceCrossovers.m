function freqHz = spaceCrossovers(knobHz, fs)
%SPACECROSSOVERS Crossover frequencies kept in knob order and at least one critical band apart.
%   freqHz = mue.spaceCrossovers(knobHz, fs) turns the crossover knob
%   values into the crossover frequencies the DSP uses.
%
%   Inputs:
%     knobHz   crossover knob values in Hz, size [numStages, 1]; knob 1 is
%              meant as the lowest crossover
%     fs       sample rate in Hz
%
%   Output:
%     freqHz   crossover frequencies in Hz, size [numStages, 1], rising with
%              the stage number, neighbours at least minXoverGapBark apart
%
%   While the knobs are far enough apart, freqHz equals knobHz. When two
%   knobs come closer than the gap, or cross, the two crossovers move apart
%   by the same amount from their common centre on the Bark scale, so a
%   knob that is turned into its neighbour pushes the neighbour along
%   (both crossovers then follow the knob at half its rate). The result is
%   the spaced set closest to the knob values in the least-squares sense on
%   the Bark scale. It depends only on the knob values, never on which
%   knob moved last, so a saved session reopens with the same sound.
%
%   Method: with w(i) = z(i) - (i-1)*gap, where z is the knob value in
%   Bark, the spacing condition becomes "w does not fall". The closest
%   such w is the isotonic regression of w (pool-adjacent-violators
%   algorithm), clipped to the usable frequency range.
%
%   Bark scale: H. Traunmueller, "Analytical expressions for the tonotopic
%   sensory scale," J. Acoust. Soc. Am. 88(1), 1990, pp. 97-100:
%   z = 26.81 f / (1960 + f) - 0.53, f in Hz.
%
%   See also mue.processFrame, mue.designCrossover.

internal = coder.const(config.internalValues());
numStages = numel(knobHz);
gapBark = internal.minXoverGapBark;
offsets = (0:numStages-1)' * gapBark;

% Usable range: the same limits mue.designCrossover applies.
lowestBark = hzToBark(internal.minXoverHz);
highestBark = hzToBark(internal.maxXoverFractionOfFs * fs);

shifted = hzToBark(knobHz(:)) - offsets;
shifted = poolAdjacentViolators(shifted);
shifted = min(max(shifted, lowestBark), highestBark - offsets(end));
freqHz = barkToHz(shifted + offsets);
end

function z = hzToBark(f)
%HZTOBARK Critical-band rate in Bark (Traunmueller 1990).
z = 26.81 * f ./ (1960 + f) - 0.53;
end

function f = barkToHz(z)
%BARKTOHZ Inverse of hzToBark.
f = 1960 * (z + 0.53) ./ (26.28 - z);
end

function w = poolAdjacentViolators(w)
%POOLADJACENTVIOLATORS Closest non-falling sequence to w (least squares, equal weights).
%   Neighbouring values that fall are merged into one block at their mean,
%   until no block mean falls.
n = numel(w);
blockMean = zeros(n, 1);
blockSize = zeros(n, 1);
numBlocks = 0;
for i = 1:n
    numBlocks = numBlocks + 1;
    blockMean(numBlocks) = w(i);
    blockSize(numBlocks) = 1;
    while numBlocks > 1 && blockMean(numBlocks - 1) > blockMean(numBlocks)
        merged = blockSize(numBlocks - 1) + blockSize(numBlocks);
        blockMean(numBlocks - 1) = (blockMean(numBlocks - 1) * blockSize(numBlocks - 1) ...
            + blockMean(numBlocks) * blockSize(numBlocks)) / merged;
        blockSize(numBlocks - 1) = merged;
        numBlocks = numBlocks - 1;
    end
end
i = 0;
for b = 1:numBlocks
    for k = 1:blockSize(b)
        i = i + 1;
        w(i) = blockMean(b);
    end
end
end
