%PLOTSTEPRESPONSE Attack and release of MUE on a tone that changes level in steps.
%   plotStepResponse builds a 1 kHz stereo tone made of blocks with
%   different peak levels, processes it with MUE frame by frame, and plots
%   the short-time RMS level of the input and of the output against time.
%   After a step up of the input level the output level first jumps up and
%   then falls while the gain loops turn the gain down (attack). After a
%   step down the output level drops and then rises again (release).
%
%   Convention for the measured time of a step: right after the step the
%   gain has not moved yet, so the output level is the settled level before
%   the step plus the size of the input step. The script measures the time
%   from the step until the output level has covered 63 % of the way, in
%   dB, from that level to its level at the end of the block. It prints
%   this time next to the Attack or Release knob value.
%
%   Inputs:
%     none; the settings are the named variables in the first section.
%     All MUE controls keep their defaults, except that Component
%     Variation is off, so that every run gives the same numbers.
%
%   Outputs:
%     scripts/output/stepResponse.png   input and output level in dB re
%                                       full scale against time in s; a dot
%                                       marks each measured time
%     Command Window                    the file path and a table: step,
%                                       knob, knob value in ms, measured
%                                       time in ms, and whether the output
%                                       level had settled when the block ended
%
%   Run with run('scripts/plotStepResponse.m') or, when scripts is on the
%   path, plotStepResponse. The script adds the project folder to the
%   MATLAB path.
%
%   See also MUE, mue.runGainLoop, plotStaticCurve.

%% Settings
fs = 48000;                           % Hz; sample rate
toneHz = 1000;                        % Hz; frequency of the tone
blockPeakDb = [-40 -12 -40 -6 -40];   % dBFS; peak level of each block
blockS = 0.5;                         % s; duration of each block
frameSamples = 512;                   % samples per call of process
levelWindowMs = 5;                    % ms; RMS window of the level curves. It holds a
                                      % whole number of tone periods, so a steady
                                      % tone reads as a constant level. Trade-off:
                                      % times below half the window are not resolved.
coveredFraction = 0.63;               % share of the level change that defines the
                                      % measured time (a one-pole filter covers
                                      % 63 % of a step in one time constant)
settleCheckMs = 50;                   % ms; the level counts as settled when it changed
settledToleranceDb = 0.1;             % dB; by less than this over the last settleCheckMs
smallestChangeDb = 0.5;               % dB; smaller level changes are not timed
plotRangeDb = [-60 0];                % dB; vertical range of the plot
inputLineWidth = 1;                   % points; line width of the input level curve
outputLineWidth = 1.5;                % points; line width of the output level curve
figurePositionPx = [100 100 1000 600];   % pixels; left, bottom, width, height
exportResolutionDpi = 150;            % dots per inch of the saved PNG

%% Folders
% MUE.m and its functions are in the folder above this script.
scriptFolder = fileparts(mfilename('fullpath'));
addpath(fileparts(scriptFolder));
outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

%% Test signal: one tone, one peak level per block
blockSamples = round(blockS * fs);
numBlocks = numel(blockPeakDb);
timeS = (0:numBlocks * blockSamples - 1)' / fs;

% Peak level in dBFS to linear amplitude, held for the length of its block.
peakAmplitude = repelem(10.^(blockPeakDb(:) / 20), blockSamples);
tone = peakAmplitude .* sin(2 * pi * toneHz * timeS);
inputSignal = [tone, tone];

%% Process with MUE
plugin = MUE;
plugin.ComponentVariation = false;    % nominal parts: every run gives the same result
plugin.TempComp = true;               % no temperature drift, for the same reason
setSampleRate(plugin, fs);
reset(plugin);
outputSignal = processInFrames(plugin, inputSignal, frameSamples);

%% Level curves
windowSamples = round(levelWindowMs * 1e-3 * fs);
inputLevelDb = measureLevelDb(inputSignal, windowSamples);
outputLevelDb = measureLevelDb(outputSignal, windowSamples);

%% Measured time of each level step
timing.fs = fs;
timing.halfWindowSamples = ceil(windowSamples / 2);
timing.coveredFraction = coveredFraction;
timing.settleCheckSamples = round(settleCheckMs * 1e-3 * fs);
timing.settledToleranceDb = settledToleranceDb;
timing.smallestChangeDb = smallestChangeDb;

numSteps = numBlocks - 1;
stepTimeS = (1:numSteps)' * blockS;
inputStepDb = diff(blockPeakDb(:));
measuredMs = zeros(numSteps, 1);
thresholdDb = zeros(numSteps, 1);
isSettled = false(numSteps, 1);
for stepIndex = 1:numSteps
    firstSample = stepIndex * blockSamples + 1;
    blockRange = [firstSample, firstSample + blockSamples - 1];
    [measuredMs(stepIndex), thresholdDb(stepIndex), isSettled(stepIndex)] = ...
        measureCoverTime(outputLevelDb, blockRange, inputStepDb(stepIndex), timing);
end

% A rising input level is answered with the Attack time, a falling one
% with the Release time.
isAttack = inputStepDb > 0;
knobNames = repmat("Release", numSteps, 1);
knobNames(isAttack) = "Attack";
knobMs = repmat(plugin.ReleaseMs, numSteps, 1);
knobMs(isAttack) = plugin.AttackMs;
settledNames = repmat("no", numSteps, 1);
settledNames(isSettled) = "yes";

% The RMS window cannot show a level change that is over within half its
% length, so shorter times are reported as below that limit.
resolutionMs = levelWindowMs / 2;
isResolved = measuredMs >= resolutionMs;
measuredNames = compose("%.1f ms", measuredMs);
measuredNames(~isResolved) = sprintf("< %.1f ms", resolutionMs);
measuredNames(isnan(measuredMs)) = "no change";

%% Table
coveredPct = round(100 * coveredFraction);
fprintf('Time until the output level has covered %d %% of its change in dB after a step\n', ...
    coveredPct);
fprintf('  %-24s %-8s %12s %14s   %s\n', ...
    'Step', 'Knob', 'Knob value', 'Measured time', 'Settled at block end');
for stepIndex = 1:numSteps
    stepName = sprintf('%.1f s: %g to %g dBFS', stepTimeS(stepIndex), ...
        blockPeakDb(stepIndex), blockPeakDb(stepIndex + 1));
    fprintf('  %-24s %-8s %9.1f ms %14s   %s\n', stepName, knobNames(stepIndex), ...
        knobMs(stepIndex), measuredNames(stepIndex), settledNames(stepIndex));
end
if ~all(isSettled)
    fprintf('  "no": the output level was still moving when the block ended, so the\n');
    fprintf('  time to cover %d %% of the full change is longer than the measured time.\n', ...
        coveredPct);
end
fprintf('  Times below %.1f ms (half the RMS window) are not resolved.\n', resolutionMs);

%% Figure
% A fixed light theme gives the same PNG on every computer; the default
% theme follows the light or dark mode of the operating system.
figureHandle = figure('Name', 'MUE step response', 'Theme', 'light', ...
    'Position', figurePositionPx);
axesHandle = axes(figureHandle);
plot(axesHandle, timeS, inputLevelDb, 'LineWidth', inputLineWidth);
hold(axesHandle, 'on');
plot(axesHandle, timeS, outputLevelDb, 'LineWidth', outputLineWidth);
% A time that was not resolved gets no dot (NaN is not drawn).
dotTimeS = stepTimeS + measuredMs * 1e-3;
dotTimeS(~isResolved) = NaN;
plot(axesHandle, dotTimeS, thresholdDb, 'ko', 'MarkerFaceColor', 'k');
hold(axesHandle, 'off');
grid(axesHandle, 'on');
ylim(axesHandle, plotRangeDb);
xlabel(axesHandle, 'Time (s)');
ylabel(axesHandle, sprintf('RMS level over %g ms (dB re full scale)', levelWindowMs));
title(axesHandle, sprintf('MUE step response: %g Hz tone, Attack %g ms, Release %g ms', ...
    toneHz, plugin.AttackMs, plugin.ReleaseMs));
legend(axesHandle, ...
    {sprintf('Input level (block peaks %s dBFS)', join(string(blockPeakDb), ', ')), ...
    'Output level', ...
    sprintf('Output level has covered %d %% of its change', coveredPct)}, ...
    'Location', 'southoutside');

figurePath = fullfile(outputFolder, 'stepResponse.png');
exportgraphics(figureHandle, figurePath, 'Resolution', exportResolutionDpi);
fprintf('Saved %s\n', figurePath);

%% Local functions
function outputSignal = processInFrames(plugin, inputSignal, frameSamples)
%PROCESSINFRAMES Sends a signal through the plug-in frame by frame, as a host does.
%   plugin                      MUE object; it keeps its filter and detector
%                               memory from one frame to the next
%   inputSignal, outputSignal   [numSamples, 2], linear amplitude
%   frameSamples                samples per call of process (the last frame
%                               may be shorter)
numSamples = size(inputSignal, 1);
outputSignal = zeros(size(inputSignal));
for firstSample = 1:frameSamples:numSamples
    frame = firstSample:min(firstSample + frameSamples - 1, numSamples);
    outputSignal(frame, :) = process(plugin, inputSignal(frame, :));
end
end

function levelDb = measureLevelDb(signal, windowSamples)
%MEASURELEVELDB Short-time RMS level of both channels together, in dB.
%   signal          [numSamples, numChannels], linear amplitude
%   windowSamples   length in samples of the averaging window, which is
%                   centered on each sample
%   levelDb         [numSamples, 1]; 0 dB is an RMS value of 1 (full scale)
smallestMeanSquare = 1e-12;     % keeps digital silence at -120 dB instead of -Inf

% Power of each sample averaged over the channels, then over the window.
meanSquare = movmean(mean(signal.^2, 2), windowSamples);
levelDb = 10 * log10(max(meanSquare, smallestMeanSquare));
end

function [coverTimeMs, thresholdDb, isSettled] = measureCoverTime( ...
        levelDb, blockRange, inputStepDb, timing)
%MEASURECOVERTIME Time the output level takes to cover part of its change after a step.
%   levelDb        output level curve in dB, [numSamples, 1]
%   blockRange     [first, last] sample of the block that follows the step
%   inputStepDb    size of the input level step in dB (positive: step up)
%   timing         struct with fs (Hz), halfWindowSamples, coveredFraction
%                  (0 to 1), settleCheckSamples, settledToleranceDb,
%                  smallestChangeDb
%   coverTimeMs    time from the step until the level stays beyond the
%                  threshold, in ms (NaN when the level change is smaller
%                  than timing.smallestChangeDb)
%   thresholdDb    output level at which coveredFraction of the change is covered
%   isSettled      true when the level no longer moved at the end of the block
firstSample = blockRange(1);

% Last samples whose RMS window lies fully before the step, and fully
% inside the block.
lastBeforeStep = firstSample - timing.halfWindowSamples;
lastInBlock = blockRange(2) - timing.halfWindowSamples;

% The gain cannot jump, so right after the step the output level is the
% level before the step moved by the input step.
startDb = levelDb(lastBeforeStep) + inputStepDb;
endDb = levelDb(lastInBlock);
thresholdDb = startDb + timing.coveredFraction * (endDb - startDb);
isSettled = abs(endDb - levelDb(lastInBlock - timing.settleCheckSamples)) ...
    <= timing.settledToleranceDb;

if abs(endDb - startDb) < timing.smallestChangeDb
    coverTimeMs = NaN;
    return
end

% The search runs backward from the end of the block to the last sample
% that has not yet covered the fraction. This skips the first milliseconds
% after the step, where the RMS window still holds samples from before
% the step and the crossover filters ring.
coverage = (levelDb(firstSample:lastInBlock) - startDb) / (endDb - startDb);
samplesUntilCovered = find(coverage < timing.coveredFraction, 1, 'last');
if isempty(samplesUntilCovered)
    samplesUntilCovered = 0;
end
coverTimeMs = samplesUntilCovered / timing.fs * 1e3;
end
