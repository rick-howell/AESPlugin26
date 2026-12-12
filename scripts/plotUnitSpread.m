%PLOTUNITSPREAD Spread of 100 randomly drawn MUE units (Monte Carlo part model).
%   plotUnitSpread draws the part deviations of 100 units with
%   mue.drawComponentSet (one seed is one unit; every MUE instance is one
%   such unit) and shows how far the units differ from nominal parts:
%     (a) static gain curve of each unit's mid band, left channel: gain in
%         dB against detected level in dB, with the curve of nominal parts
%     (b) histogram of the Target offsets in dB
%     (c) histogram of the attack time multipliers
%     (d) histogram of the crossover frequency multipliers
%   The histograms contain every band (or crossover) and both channels of
%   every unit.
%
%   Inputs:
%     none; the settings are the named variables in the first section
%
%   Outputs:
%     scripts/output/unitSpread.png   one figure with the four plots
%     Command Window                  the file path and the standard
%                                     deviation of the Target offset (dB)
%                                     and of the loop gain, attack time and
%                                     crossover frequency multipliers
%                                     (no unit; 0.01 is 1 %)
%
%   Run with run('scripts/plotUnitSpread.m') or, when scripts is on the
%   path, plotUnitSpread. The script adds the project folder to the MATLAB
%   path.
%
%   See also mue.drawComponentSet, mue.makeGainLaw, mue.computeGainDb,
%   config.componentSpread.

%% Settings
seeds = 1:100;                  % generator seeds; one seed gives one unit
targetDb = -24;                 % dB; Target knob value of the gain curves
upwardRatio = 2;                % :1 below Target
downwardRatio = 4;              % :1 above Target
isFeedback = true;              % the detector reads the gain element's output, as in the plug-in
levelDb = (-80:0.25:0)';        % dB; detected levels of the gain curves
curveBand = 2;                  % band of the gain curves: 2 = mid
curveChannel = 1;               % channel of the gain curves: 1 = left
numHistogramBins = 25;          % bins per histogram
unitLineColor = [0.55 0.65 0.85];   % RGB; color of the thin unit curves

%% Folders
% MUE's functions are in the folder above this script.
scriptFolder = fileparts(mfilename('fullpath'));
addpath(fileparts(scriptFolder));
outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

%% Draw the units
internal = config.internalValues();
spread = config.componentSpread();
numBands = internal.numBands;
numChannels = internal.numChannels;
numUnits = numel(seeds);

targetOffsetDb = zeros(numBands, numChannels, numUnits);
loopGainScale = zeros(numBands, numChannels, numUnits);
attackScale = zeros(numBands, numChannels, numUnits);
xoverFreqScale = zeros(numBands - 1, numChannels, numUnits);
for u = 1:numUnits
    components = mue.drawComponentSet(seeds(u), numBands, numChannels, spread);
    targetOffsetDb(:, :, u) = components.targetOffsetDb;
    loopGainScale(:, :, u) = components.loopGainScale;
    attackScale(:, :, u) = components.attackScale;
    xoverFreqScale(:, :, u) = components.xoverFreqScale;
end

%% Static gain curves of one band and channel
% A unit's Target offset moves its curve along the level axis; its loop
% gain multiplier changes the slope of the curve on both sides of Target.
unitGainDb = zeros(numel(levelDb), numUnits);
for u = 1:numUnits
    law = mue.makeGainLaw(targetDb + targetOffsetDb(curveBand, curveChannel, u), ...
        upwardRatio, downwardRatio, isFeedback, loopGainScale(curveBand, curveChannel, u));
    unitGainDb(:, u) = mue.computeGainDb(levelDb, law);
end
nominalLaw = mue.makeGainLaw(targetDb, upwardRatio, downwardRatio, isFeedback, 1);
nominalGainDb = mue.computeGainDb(levelDb, nominalLaw);

%% Standard deviations
targetOffsetStdDb = std(targetOffsetDb(:));
loopGainScaleStd = std(loopGainScale(:));
attackScaleStd = std(attackScale(:));
xoverFreqScaleStd = std(xoverFreqScale(:));

fprintf('Standard deviations over %d units (seeds %d to %d):\n', ...
    numUnits, seeds(1), seeds(end));
fprintf('  Target offset:                  %.4f dB  (%d values)\n', ...
    targetOffsetStdDb, numel(targetOffsetDb));
fprintf('  Loop gain multiplier:           %.5f     (%d values)\n', ...
    loopGainScaleStd, numel(loopGainScale));
fprintf('  Attack time multiplier:         %.5f     (%d values)\n', ...
    attackScaleStd, numel(attackScale));
fprintf('  Crossover frequency multiplier: %.5f     (%d values)\n', ...
    xoverFreqScaleStd, numel(xoverFreqScale));

%% Figure
figureHandle = figure('Name', 'MUE unit spread', 'Color', 'w', ...
    'Position', [100 100 1100 800]);
layout = tiledlayout(figureHandle, 2, 2, 'TileSpacing', 'compact');
title(layout, sprintf('Part deviations of %d drawn MUE units', numUnits));

% (a) gain curves
axesHandle = nexttile(layout);
unitLines = plot(axesHandle, levelDb, unitGainDb, 'Color', unitLineColor, 'LineWidth', 0.5);
hold(axesHandle, 'on');
nominalLine = plot(axesHandle, levelDb, nominalGainDb, 'k', 'LineWidth', 2);
hold(axesHandle, 'off');
grid(axesHandle, 'on');
xlabel(axesHandle, 'Detected level (dB)');
ylabel(axesHandle, 'Gain (dB)');
title(axesHandle, sprintf('(a) Gain curves, mid band, left channel (Target %g dB, %g:1 up, %g:1 down)', ...
    targetDb, upwardRatio, downwardRatio));
legend(axesHandle, [unitLines(1), nominalLine], ...
    {sprintf('%d drawn units', numUnits), 'Nominal parts'}, 'Location', 'southwest');

% (b) to (d) histograms
plotHistogram(nexttile(layout), targetOffsetDb(:), numHistogramBins, ...
    'Target offset (dB)', '(b) Target offset, all bands and channels', ...
    sprintf('%d values, standard deviation %.3f dB', numel(targetOffsetDb), targetOffsetStdDb));
plotHistogram(nexttile(layout), attackScale(:), numHistogramBins, ...
    'Attack time multiplier (1 = nominal)', '(c) Attack time, all bands and channels', ...
    sprintf('%d values, standard deviation %.4f', numel(attackScale), attackScaleStd));
plotHistogram(nexttile(layout), xoverFreqScale(:), numHistogramBins, ...
    'Crossover frequency multiplier (1 = nominal)', ...
    '(d) Crossover frequency, both crossovers and channels', ...
    sprintf('%d values, standard deviation %.4f', numel(xoverFreqScale), xoverFreqScaleStd));

figurePath = fullfile(outputFolder, 'unitSpread.png');
exportgraphics(figureHandle, figurePath, 'Resolution', 150);
fprintf('Saved %s\n', figurePath);

%% Local functions
function plotHistogram(axesHandle, values, numBins, xLabelText, titleText, legendText)
%PLOTHISTOGRAM Histogram of one deviation with labels, title and legend.
%   values       deviations of all units, column vector
%   numBins      number of histogram bins
%   xLabelText   x-axis label with the unit of the values
%   legendText   legend entry: number of values and their standard deviation
histogram(axesHandle, values, numBins);
grid(axesHandle, 'on');
xlabel(axesHandle, xLabelText);
ylabel(axesHandle, 'Number of values');
title(axesHandle, titleText);
legend(axesHandle, legendText, 'Location', 'northoutside');
end
