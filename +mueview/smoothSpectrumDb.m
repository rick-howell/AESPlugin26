function levelDb = smoothSpectrumDb(samples, fs, centerHz, widthOct)
%SMOOTHSPECTRUMDB Level of a signal in frequency bands of constant width in octaves.
%   levelDb = mueview.smoothSpectrumDb(samples, fs, centerHz, widthOct)
%   returns, for each center frequency, the level of the part of the
%   signal that lies within widthOct octaves around it.
%
%   Inputs:
%     samples    signal, size [numSamples, 1]
%     fs         sample rate in Hz
%     centerHz   center frequencies in Hz, any size
%     widthOct   width of each band in octaves (for example 1/3)
%
%   Output:
%     levelDb    level of each band in dBFS (mean-square level, so a sine
%                of amplitude 1 reads -3 dB), same size as centerHz
%
%   Why bands of constant width in octaves: the display has a logarithmic
%   frequency axis and compares the spectrum with the Threshold of a band,
%   which is the level of a wide band. A plain FFT line would lie far
%   below such a level and would thin out toward low frequencies.
%   Where a band is narrower than the distance between two FFT bins, the
%   nearest bin is used.
%
%   See also mueview.openBandDisplay, mueview.keepLatestSamples.

numSamples = size(samples, 1);
silenceDb = -120;                       % dB; level shown for a band without signal

% Hann window against leakage from strong tones into quiet bands.
window = 0.5 - 0.5 * cos(2 * pi * (0:numSamples - 1)' / numSamples);
spectrum = fft(samples .* window);

% Power of each bin from 0 Hz to fs/2, scaled so that the sum of all bins
% is the mean-square value of the signal.
numBins = floor(numSamples / 2) + 1;
binPower = 2 * abs(spectrum(1:numBins)).^2 / (numSamples * sum(window.^2));
binHz = (0:numBins - 1)' * fs / numSamples;

levelDb = silenceDb * ones(size(centerHz));
for k = 1:numel(centerHz)
    lowHz = centerHz(k) * 2^(-widthOct / 2);
    highHz = centerHz(k) * 2^(widthOct / 2);
    isInBand = binHz >= lowHz & binHz <= highHz;
    if any(isInBand)
        bandPower = sum(binPower(isInBand));
    else
        [~, nearestBin] = min(abs(binHz - centerHz(k)));
        bandPower = binPower(nearestBin);
    end
    levelDb(k) = max(10 * log10(bandPower + 1e-12), silenceDb);
end
end
