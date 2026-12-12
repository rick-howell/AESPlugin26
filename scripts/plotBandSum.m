%PLOTBANDSUM Magnitude of each MUE crossover band and of the sum of the bands.
%   plotBandSum sends a unit impulse through the crossover alone
%   (mue.designCrossover and mue.splitBands; no floor, gain loop or
%   saturation) and plots the magnitude response of the low, mid and high
%   band and of their sum for three crossover settings:
%     1. Linkwitz-Riley, 24 dB/octave (type 1)
%     2. state variable, 12 dB/octave (type 2), resonance 0.5
%     3. state variable, 12 dB/octave (type 2), resonance 2
%   A sum that stays at 0 dB means that the crossover alone does not change
%   the level of any frequency.
%
%   Inputs:
%     none; the settings are the named variables in the first section
%
%   Outputs:
%     scripts/output/bandSum.png   one figure with three plots, magnitude
%                                  in dB against frequency in Hz
%     Command Window               the file path, and for each setting the
%                                  largest deviation of the sum from 0 dB
%                                  (in dB) and the frequency where it occurs (Hz)
%
%   Run with run('scripts/plotBandSum.m') or, when scripts is on the path,
%   plotBandSum. The script adds the project folder to the MATLAB path.
%
%   See also mue.designCrossover, mue.splitBands, plotStaticCurve.

%% Settings
fs = 48000;                     % Hz; sample rate
numSamples = 32768;             % samples; length of the impulse and of its FFT
xoverHz = [120; 2500];          % Hz; crossover frequencies (the MUE defaults)
plotRangeHz = [20 20000];       % Hz; range of the plot and of the deviation
plotRangeDb = [-60 20];         % dB; vertical range of the plot
bandLineWidth = 1;              % points; line width of the band curves
sumLineWidth = 2;               % points; line width of the sum curve
figurePositionPx = [100 100 900 1000];   % pixels; left, bottom, width, height
exportResolutionDpi = 150;      % dots per inch of the saved PNG

% One entry per plotted setting. Type code of mue.designCrossover:
% 1 = Linkwitz-Riley, 2 = state variable. The resonance (Q) of both
% crossovers is used only by type 2.
xoverTypes = [1 2 2];
resonances = [0.5 0.5 2];
settingNames = ["Linkwitz-Riley, 24 dB/octave", ...
                "State variable, 12 dB/octave, resonance 0.5", ...
                "State variable, 12 dB/octave, resonance 2"];
lineNames = ["Low band", "Mid band", "High band", "Sum of the bands"];

%% Folders
% MUE's functions are in the folder above this script.
scriptFolder = fileparts(mfilename('fullpath'));
addpath(fileparts(scriptFolder));
outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

%% Impulse responses and magnitudes of the bands
numSettings = numel(xoverTypes);
numBands = numel(xoverHz) + 1;
numChannels = 1;
impulse = [1; zeros(numSamples - 1, 1)];

% Frequencies of the FFT bins from 0 Hz to fs/2.
numBins = numSamples/2 + 1;
frequencyHz = (0:numBins - 1)' * fs / numSamples;
isInRange = frequencyHz >= plotRangeHz(1) & frequencyHz <= plotRangeHz(2);
frequencyInRangeHz = frequencyHz(isInRange);

% magnitudeDb(:, 1:numBands, setting) are the bands of one setting,
% magnitudeDb(:, numBands + 1, setting) is their sum.
magnitudeDb = zeros(numBins, numBands + 1, numSettings);
for settingIndex = 1:numSettings
    resonance = resonances(settingIndex) * ones(size(xoverHz));
    coeffs = mue.designCrossover(xoverHz, resonance, fs, xoverTypes(settingIndex));

    % Cleared filter memory, so that the output is the impulse response.
    state = mue.initState(numBands, numChannels, fs);
    bands = mue.splitBands(impulse, state.xover, coeffs);

    % The FFT of an impulse response is the frequency response.
    bandResponses = reshape(bands, numSamples, numBands);
    spectrum = fft([bandResponses, sum(bandResponses, 2)]);
    magnitudeDb(:, :, settingIndex) = 20 * log10(abs(spectrum(1:numBins, :)));
end

%% Largest deviation of each sum from 0 dB
fprintf('Largest deviation of the sum of the bands from 0 dB, %g Hz to %g Hz:\n', ...
    plotRangeHz(1), plotRangeHz(2));
for settingIndex = 1:numSettings
    sumInRangeDb = magnitudeDb(isInRange, numBands + 1, settingIndex);
    [~, worstBin] = max(abs(sumInRangeDb));
    fprintf('  %-45s %+.3g dB at %.0f Hz\n', settingNames(settingIndex) + ":", ...
        sumInRangeDb(worstBin), frequencyInRangeHz(worstBin));
end

%% Figure
% A fixed light theme gives the same PNG on every computer; the default
% theme follows the light or dark mode of the operating system.
figureHandle = figure('Name', 'MUE crossover: bands and their sum', 'Theme', 'light', ...
    'Position', figurePositionPx);
layout = tiledlayout(figureHandle, numSettings, 1, 'TileSpacing', 'compact');
title(layout, sprintf('MUE crossover alone, crossovers at %g Hz and %g Hz, fs = %g Hz', ...
    xoverHz(1), xoverHz(2), fs));

for settingIndex = 1:numSettings
    axesHandle = nexttile(layout);
    lineHandles = semilogx(axesHandle, frequencyHz, magnitudeDb(:, :, settingIndex), ...
        'LineWidth', bandLineWidth);
    lineHandles(end).Color = 'k';
    lineHandles(end).LineWidth = sumLineWidth;
    grid(axesHandle, 'on');
    xlim(axesHandle, plotRangeHz);
    ylim(axesHandle, plotRangeDb);
    xlabel(axesHandle, 'Frequency (Hz)');
    ylabel(axesHandle, 'Magnitude (dB)');
    title(axesHandle, settingNames(settingIndex));
end

% The three plots use the same four curves, so one legend serves all.
legendHandle = legend(axesHandle, lineNames, 'Orientation', 'horizontal');
legendHandle.Layout.Tile = 'south';

figurePath = fullfile(outputFolder, 'bandSum.png');
exportgraphics(figureHandle, figurePath, 'Resolution', exportResolutionDpi);
fprintf('Saved %s\n', figurePath);
