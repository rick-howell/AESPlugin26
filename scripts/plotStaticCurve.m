%PLOTSTATICCURVE Output level of MUE against input level for a steady 1 kHz sine.
%   plotStaticCurve processes a 1 kHz stereo sine with MUE at input levels
%   from -90 to 0 dBFS RMS and measures the RMS level of the output after
%   the gain loops have settled. It repeats this for three settings of
%   (Upward ratio, Downward ratio): (1, 1), (2, 4) and (4, 10), and plots
%   output level against input level, with a dashed line for output = input
%   and vertical lines at the mid band's Threshold and at Floor.
%
%   Attack and Release are both set to the same value, because the detector
%   then reads the true mean-square (RMS) level of the sine; with a shorter
%   Attack it reads higher. Component Variation is off, so that every run
%   gives the same numbers. All other controls keep their defaults.
%
%   The measured level is that of the whole output. A 1 kHz sine is mostly
%   in the mid band, but a small part of it is in the low and the high
%   band, where it is far below Threshold; the gain that those two bands apply
%   to that part is included in the curve.
%
%   Inputs:
%     none; the settings are the named variables in the first section
%
%   Outputs:
%     scripts/output/staticCurve.png   output level against input level,
%                                      both in dBFS RMS, one curve per setting
%     Command Window                   the file path and a table of the
%                                      measured output levels in dBFS RMS
%
%   Run with run('scripts/plotStaticCurve.m') or, when scripts is on the
%   path, plotStaticCurve. The script adds the project folder to the MATLAB
%   path. It takes between one and two minutes.
%
%   See also MUE, mue.computeGainDb, mue.computeFloor, plotStepResponse.

%% Settings
fs = 48000;                         % Hz; sample rate
toneHz = 1000;                      % Hz; frequency of the sine
inputLevelDb = (-90:3:0)';          % dBFS RMS; input levels (0 dB is an RMS value of 1)
toneS = 1.5;                        % s; duration of the sine at each level
measureS = 0.3;                     % s; the output RMS is taken over this last part,
                                    % a whole number of periods of the sine
detectorTimeMs = 20;                % ms; value of both Attack and Release
ratioSettings = [1 1; 2 4; 4 10];   % one row per curve: [UpwardRatio, DownwardRatio]
curveLineWidth = 1.5;               % points; line width of the measured curves
referenceLineWidth = 1;             % points; line width of the three reference lines
markerSize = 12;                    % points; size of the dot at each measured level
figurePositionPx = [100 100 800 800];   % pixels; left, bottom, width, height
exportResolutionDpi = 150;          % dots per inch of the saved PNG

%% Folders
% MUE.m and its functions are in the folder above this script.
scriptFolder = fileparts(mfilename('fullpath'));
addpath(fileparts(scriptFolder));
outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

%% Plug-in
plugin = MUE;
plugin.ComponentVariation = false;  % nominal parts: every run gives the same result
plugin.TempComp = true;             % no temperature drift, for the same reason
plugin.AttackMs = detectorTimeMs;
plugin.ReleaseMs = detectorTimeMs;
setSampleRate(plugin, fs);

%% Measure the output level at every input level and ratio setting
numLevels = numel(inputLevelDb);
numSettings = size(ratioSettings, 1);
timeS = (0:round(toneS * fs) - 1)' / fs;
measureSamples = round(measureS * fs);

% A sine with an RMS value of 1 (0 dBFS RMS) has a peak value of sqrt(2).
unitRmsSine = sqrt(2) * sin(2 * pi * toneHz * timeS);

outputLevelDb = zeros(numLevels, numSettings);
for settingIndex = 1:numSettings
    plugin.UpwardRatio = ratioSettings(settingIndex, 1);
    plugin.DownwardRatio = ratioSettings(settingIndex, 2);
    for levelIndex = 1:numLevels
        % Cleared memory, so that no level depends on the level before it.
        reset(plugin);
        sine = 10^(inputLevelDb(levelIndex) / 20) * unitRmsSine;

        % The whole sine goes through in one call: the output of MUE does
        % not depend on how the audio is cut into frames.
        outputSignal = process(plugin, [sine, sine]);

        % Mean-square level of the settled part, both channels together.
        settledPart = outputSignal(end - measureSamples + 1:end, :);
        outputLevelDb(levelIndex, settingIndex) = 10 * log10(mean(settledPart.^2, 'all'));
    end
end

%% Table
curveNames = compose("Upward %g:1, Downward %g:1", ratioSettings(:, 1), ratioSettings(:, 2));
fprintf('Output level in dBFS RMS, %g Hz sine, Attack = Release = %g ms\n', ...
    toneHz, detectorTimeMs);
fprintf('  %-12s', 'Input level');
fprintf(' %26s', curveNames);
fprintf('\n');
for levelIndex = 1:numLevels
    fprintf('  %-12.1f', inputLevelDb(levelIndex));
    fprintf(' %26.2f', outputLevelDb(levelIndex, :));
    fprintf('\n');
end

%% Figure
% A fixed light theme gives the same PNG on every computer; the default
% theme follows the light or dark mode of the operating system.
figureHandle = figure('Name', 'MUE static curve', 'Theme', 'light', ...
    'Position', figurePositionPx);
axesHandle = axes(figureHandle);
plot(axesHandle, inputLevelDb, outputLevelDb, '.-', ...
    'LineWidth', curveLineWidth, 'MarkerSize', markerSize);
hold(axesHandle, 'on');
plot(axesHandle, inputLevelDb, inputLevelDb, 'k--', 'LineWidth', referenceLineWidth);
xline(axesHandle, plugin.MidThresholdDb, '-.', 'LineWidth', referenceLineWidth);
xline(axesHandle, plugin.FloorDb, ':', 'LineWidth', referenceLineWidth);
hold(axesHandle, 'off');
grid(axesHandle, 'on');
xlim(axesHandle, [inputLevelDb(1), inputLevelDb(end)]);
xlabel(axesHandle, 'Input level (dBFS RMS)');
ylabel(axesHandle, 'Output level (dBFS RMS)');
title(axesHandle, sprintf('MUE static curve: %g Hz sine, Attack = Release = %g ms', ...
    toneHz, detectorTimeMs));
legend(axesHandle, [curveNames; "Output = input"; ...
    sprintf("Mid Threshold (%g dB)", plugin.MidThresholdDb); ...
    sprintf("Floor (%g dB)", plugin.FloorDb)], 'Location', 'southeast');

figurePath = fullfile(outputFolder, 'staticCurve.png');
exportgraphics(figureHandle, figurePath, 'Resolution', exportResolutionDpi);
fprintf('Saved %s\n', figurePath);
