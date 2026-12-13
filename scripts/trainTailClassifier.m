%TRAINTAILCLASSIFIER Fits and tests the weights of MUE's tail-or-note classifier.
%   trainTailClassifier builds labeled audio without any external file,
%   fits the logistic regression of mue.classifyTail to it (feature F25),
%   and measures how often the fitted classifier is right on clips that
%   the fit has not seen.
%
%   Why: MUE's Floor removes the upward boost while a band's input level is
%   below the Floor level, so that reverb tails and hiss are not raised. A
%   level threshold alone also holds down the start of a quiet NEW note.
%   mue.classifyTail returns the probability that the Floor should act,
%   from the two values that mue.computeFloor measures at every sample of
%   a band:
%     belowDb       how far the band input level is below Floor (dB,
%                   positive below)
%     slopeDbPerS   smoothed slope of that level (dB per second, negative
%                   while a sound decays)
%   The Floor acts in proportion to that probability. The team's
%   requirement: the classifier may hold the Floor back only while the
%   level rises clearly (a sound is starting). Steady sound (hiss, a held
%   quiet tone) and decaying sound (a reverb tail) keep the full action of
%   the Floor.
%
%   Steps:
%     1. Dry clips at 48 kHz: plucked tones, noise bursts, tones that fade
%        in, percussive hits and held quiet tones, at random levels and
%        random times, with silence between them. About half of the clips
%        also contain steady white or pink hiss, 3 to 40 dB below Floor.
%     2. Wet clips: the dry clip plus reverberation from Audio Toolbox's
%        reverberator. Decay time, high-frequency damping and level of the
%        reverberation differ from clip to clip.
%     3. The clips are split into MUE's three bands (mue.designCrossover,
%        mue.splitBands), and mue.computeFloor measures the two features
%        on every wet band.
%     4. Labels. A sound is starting while its level rises by at least
%        20 dB per second and for 50 ms after that.
%        "start" (0): the short-time level of the starting sound in the
%        band is within 3 dB of the level of the wet band, so the starting
%        sound is at least as strong as all other sound in the band.
%        "tail" (1), which stands for all steady or decaying sound: the
%        starting sound is more than 12 dB below the wet band, and no
%        sound has risen during the last 250 ms.
%        Discarded: samples between the two cases; the 250 ms after a
%        rise, which the Floor's slope reading needs to fall back; samples
%        where the Floor does not act (level above Floor + 3 dB); silence
%        (wet band below -110 dB); the first second of every clip.
%     5. 70 % of the clips are used for the fit and 30 % for the test
%        (whole clips, so that no test sample is a neighbor of a fitted
%        one). The test set has equal numbers of both classes. The
%        training set has three "tail" samples per "start" sample,
%        because a steady sound that is raised is the worse error.
%     6. Logistic regression with a bias and the two features, fitted by
%        gradient descent.
%
%   Inputs:
%     none; the settings are the named variables in the first five
%     sections. The script draws every random number from its own random
%     stream with a fixed seed, so each run gives the same numbers and
%     MATLAB's global random state stays as it was.
%
%   Outputs:
%     Command Window   number of samples of each class in the training and
%                      the test set, the three weights, the test accuracy,
%                      the four confusion counts, and the accuracy of the
%                      rule "always tail" (what the Floor does while the
%                      classifier is off)
%     scripts/output/tailClassifier.png
%                      the test samples in the plane of the two features,
%                      colored by label, with the line on which the
%                      probability is 0.5
%
%   The plug-in uses the weights only after they are copied into
%   tailClassifierWeights in config.internalValues and tailClassifierOn is
%   true there. The team's rule for that is in the fifth settings section;
%   tests/computeFloorTest.m holds the team's two further conditions.
%   The clips are synthesized, so the accuracy says how well the two
%   features separate the two classes in such clips, not in recordings.
%
%   Run with run('scripts/trainTailClassifier.m') or, when scripts is on
%   the path, trainTailClassifier. The script adds the project folder to
%   the MATLAB path. It needs Audio Toolbox and takes about half a minute.
%
%   See also mue.classifyTail, mue.computeFloor, config.internalValues,
%   reverberator.

%% Settings: clips and dry events
fs = 48000;                             % Hz; sample rate of all clips
randomSeed = 1;                         % seed of the script's own random stream
numClips = 100;                         % clips; with 4 events each: 400 events
trainingShare = 0.7;                    % share of the clips used for the fit
controls.floorDb = -60;                 % dB; MUE's default Floor
controls.mlFloorOn = true;              % the classifier's switch, as by default

eventSettings.eventsPerClip = 4;        % dry events in one clip
eventSettings.leadInS = 1;              % s; stretch without events at the start of a clip.
                                        % It gives no samples: the floor detector starts in
                                        % silence and first has to settle on the hiss.
eventSettings.slotS = 2;                % s; every event has its own stretch of the clip,
                                        % longer than the longest event plus minSilenceS
eventSettings.minSilenceS = 0.3;        % s; shortest silence after an event in its slot
eventSettings.peakRangeDb = [-65 -6];   % dBFS; peak level of an event. With the Floor at
                                        % -60 dB many events are near or below the Floor.
eventSettings.toneRangeHz = [50 8000];  % Hz; pitch of all tones
eventSettings.pluckLengthRangeS = [0.1 1.2];   % s; length of a plucked tone
eventSettings.numPluckHarmonics = 3;    % a plucked tone has harmonics 1, 2, 3 with
                                        % amplitudes 1, 1/2, 1/3
eventSettings.burstLengthRangeS = [0.05 0.5];  % s; length of a noise burst
eventSettings.fadeInRangeS = [0.1 0.6]; % s; time over which a fading-in tone rises
eventSettings.holdRangeS = [0.1 0.4];   % s; time a fading-in tone stays at its peak level
eventSettings.hitLengthRangeS = [0.03 0.2];    % s; length of a percussive hit
eventSettings.decayRangeDb = 60;        % dB; plucked tones and hits fall by this much
                                        % over their length
eventSettings.quietLengthRangeS = [0.5 1.2];   % s; length of a held quiet tone
eventSettings.quietPeakRangeDb = controls.floorDb - [40 3];   % dBFS; peak level of a held
                                        % quiet tone: 3 to 40 dB below the Floor
eventSettings.edgeMs = 2;               % ms; linear ramp at event edges that would
                                        % otherwise click
eventSettings.clearRiseDbPerS = 20;     % dB per second; a level that rises at least this
                                        % fast is rising clearly
eventSettings.startHoldMs = 50;         % ms; a sound still counts as starting for this time
                                        % after its level stopped rising clearly (the
                                        % smoothing time of the Floor's slope reading)
eventSettings.settleMs = 250;           % ms; time after the end of a rise that belongs to
                                        % neither class, because the Floor's slope reading
                                        % needs it to fall back (five smoothing times)

%% Settings: steady hiss
hissSettings.clipShare = 0.5;           % probability that a clip has hiss under its events
hissSettings.pinkShare = 0.5;           % probability that this hiss is pink (the same power
                                        % in every octave); otherwise it is white
hissSettings.levelRangeDb = controls.floorDb - [40 3];   % dBFS RMS; constant level of the
                                        % hiss: 3 to 40 dB below the Floor
hissSettings.pinkLowestHz = 20;         % Hz; pink hiss has no content below this frequency

%% Settings: reverberation
% The reverberator returns reverberation only (WetDryMix = 1) and the
% script adds it to the dry clip.
reverbSettings.decayFactorRange = [0.3 0.9];   % reverberator DecayFactor: 0.3 decays by
                                               % 60 dB in about 3.6 s, 0.9 in about 0.7 s
reverbSettings.dampingRange = [0 0.5];         % reverberator HighFrequencyDamping; higher
                                               % values shorten the decay of high frequencies
reverbSettings.gainRangeDb = [-15 -3];         % dB; gain of the reverberation in the wet clip

%% Settings: bands, features and labels
xoverHz = [120; 2500];        % Hz; MUE's default crossover frequencies
xoverResonance = [0.5; 0.5];  % Q of the crossovers; not used by the Linkwitz-Riley type
xoverType = 1;                % 1 = Linkwitz-Riley, MUE's default
levelWindowMs = 20;           % ms; the short-time level of the labels is the RMS level
                              % over the last 20 ms (one period of the lowest tone)
startWithinDb = 3;            % dB; "start": the level of the starting sound and the level
                              % of the wet band differ by at most this (the starting sound
                              % is at least as strong as all other sound in the band)
tailBelowDb = 12;             % dB; "tail": the level of the starting sound is more than
                              % this below the level of the wet band
silenceDb = -110;             % dB; a wet band below this short-time level is silence
sampleStepMs = 1;             % ms; one labeled sample is kept per step, because the
                              % two features change little from one sample to the next

%% Settings: fit, rule for use in the plug-in, figure
tailsPerStart = 3;            % "tail" samples per "start" sample in the fit; the clips
                              % hold about 25. With 1 the fitted classifier left a steady
                              % tone 15 dB below Floor about 15 % of its boost; the team
                              % allows 10 % (tests/computeFloorTest.m).
numIterations = 6000;         % gradient descent steps; on this data more steps change
                              % the weights by less than 0.0001 %
learningRate = 3;             % step size. The fit runs on standardized features, for
                              % which every step size below 4 is stable.
weightDigits = 4;             % significant digits of the weights; the test uses the
                              % rounded weights, so the printed weights are the tested ones
minAccuracyPct = 80;          % team rule: the classifier is switched on in the plug-in
minGainPct = 10;              % only with at least this test accuracy and this many
                              % percentage points above "always tail", both measured
                              % on test samples with equal numbers of both classes
numPlottedPerClass = 2000;    % test samples of each class shown in the figure
plotRangeBelowDb = [-5 50];   % dB; horizontal range of the figure
plotRangeSlopeDbPerS = [-80 200];      % dB per second; vertical range of the figure
tailColor = [37 125 224] / 255;        % RGB; blue
startColor = [244 114 48] / 255;       % RGB; orange
markerAreaPt = 10;                     % square points; area of one plotted sample
markerOpacity = 0.35;                  % 0 clear to 1 solid; overlapping samples stay visible
lineColor = [0.1 0.1 0.1];             % RGB; near black, for the decision line
lineWidthPt = 1.5;                     % points; width of the decision line
figurePositionPx = [100 100 1000 700]; % pixels; left, bottom, width, height
exportResolutionDpi = 150;             % dots per inch of the saved PNG

%% Folders
% MUE's functions are in the folder above this script.
scriptFolder = fileparts(mfilename('fullpath'));
addpath(fileparts(scriptFolder));
outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end

%% Crossover, floor and label settings shared by all clips
internal = config.internalValues();
numBands = internal.numBands;
numChannels = 1;                        % the clips are mono
memory = mue.initState(numBands, numChannels, fs);

analysis.coeffs = mue.designCrossover(xoverHz, xoverResonance, fs, xoverType);
analysis.xoverMemory = memory.xover;    % cleared filter memory: every clip starts in silence
analysis.floorMemory = memory.floor;    % cleared floor memory, size [3, 1, numBands]
analysis.floorParams = mue.makeFloorParams(controls, fs);
analysis.levelWindowSamples = round(levelWindowMs * 1e-3 * fs);
analysis.stepSamples = round(sampleStepMs * 1e-3 * fs);
analysis.leadInSamples = round(eventSettings.leadInS * fs);
analysis.startWithinDb = startWithinDb;
analysis.tailBelowDb = tailBelowDb;
analysis.silenceDb = silenceDb;
% The Floor changes the gain only where belowDb is above minus half its
% knee width (3 dB with the 6 dB knee): above Floor + 3 dB the classifier's
% answer is not used, so those samples are left out.
analysis.floorMarginDb = analysis.floorParams.kneeDb / 2;

%% Clips: dry events, hiss, reverberation, features and labels
stream = RandStream('mt19937ar', 'Seed', randomSeed);
samplesOfClip = cell(numClips, 1);
for clip = 1:numClips
    [eventClip, isStarting, isNearStart] = makeEventClip(stream, fs, eventSettings);
    dryClip = eventClip + makeHiss(stream, numel(eventClip), fs, hissSettings);
    wetClip = addReverb(dryClip, stream, fs, reverbSettings);
    samplesOfClip{clip} = labelClip(eventClip, isStarting, isNearStart, wetClip, analysis);
end

%% Training clips and test clips
% Whole clips go to one set or the other. Samples of one clip are close
% in time and similar, so a split by samples would test on near copies of
% the fitted samples.
numTrainingClips = round(trainingShare * numClips);
clipOrder = randperm(stream, numClips);
trainingSamples = vertcat(samplesOfClip{clipOrder(1:numTrainingClips)});
testSamples = vertcat(samplesOfClip{clipOrder(numTrainingClips + 1:end)});

% Columns of both matrices: belowDb, slopeDbPerS, label (1 tail, 0 start).
labeledCounts = [countClasses(trainingSamples(:, 3)); countClasses(testSamples(:, 3))];
trainingSamples = keepClassRatio(trainingSamples, tailsPerStart, stream);
equalNumbers = 1;                       % one "tail" sample per "start" sample in the test
testSamples = keepClassRatio(testSamples, equalNumbers, stream);
usedCounts = [countClasses(trainingSamples(:, 3)); countClasses(testSamples(:, 3))];

%% Fit
weights = fitLogisticRegression(trainingSamples(:, 1:2), trainingSamples(:, 3), ...
    numIterations, learningRate);
weights = round(weights, weightDigits, 'significant');

%% Test
% The test calls the plug-in's own classifier function with the fitted
% weights. A sample is called "tail" when its probability is 0.5 or more.
testBelowDb = testSamples(:, 1);
testSlopeDbPerS = testSamples(:, 2);
isTail = testSamples(:, 3) == 1;
isCalledTail = mue.classifyTail(testBelowDb, testSlopeDbPerS, true, weights) >= 0.5;

tailCalledTail = nnz(isTail & isCalledTail);
tailCalledStart = nnz(isTail & ~isCalledTail);
startCalledTail = nnz(~isTail & isCalledTail);
startCalledStart = nnz(~isTail & ~isCalledTail);
accuracyPct = 100 * (tailCalledTail + startCalledStart) / numel(isTail);
% "Always tail" is right for every "tail" sample and wrong for every
% "start" sample.
alwaysTailPct = 100 * nnz(isTail) / numel(isTail);
meetsRule = accuracyPct >= minAccuracyPct && accuracyPct - alwaysTailPct >= minGainPct;

%% Report
fprintf('Tail-or-note classifier: %d clips (%d training, %d test), %d dry events\n', ...
    numClips, numTrainingClips, numClips - numTrainingClips, ...
    numClips * eventSettings.eventsPerClip);
fprintf('Classes: "tail" = steady or decaying sound, "start" = a sound whose level rises clearly\n');
fprintf('Labeled samples (one per %g ms in each band):\n', sampleStepMs);
fprintf('  training clips: %7d tail, %7d start\n', labeledCounts(1, :));
fprintf('  test clips:     %7d tail, %7d start\n', labeledCounts(2, :));
fprintf('Samples used (random subset of class "tail": %d per "start" in the fit, 1 in the test):\n', ...
    tailsPerStart);
fprintf('  training:       %7d tail, %7d start\n', usedCounts(1, :));
fprintf('  test:           %7d tail, %7d start\n', usedCounts(2, :));
fprintf('Weights [bias, per dB below Floor, per dB/s of slope]: %s\n', ...
    mat2str(weights, weightDigits));
fprintf('Test accuracy: %.1f %% of %d samples\n', accuracyPct, numel(isTail));
fprintf('  tail called tail:  %7d    tail called start:  %7d\n', tailCalledTail, tailCalledStart);
fprintf('  start called tail: %7d    start called start: %7d\n', startCalledTail, startCalledStart);
fprintf('Accuracy of "always tail" (the Floor while the classifier is off): %.1f %%\n', ...
    alwaysTailPct);
if meetsRule
    ruleResult = "met";
else
    ruleResult = "not met";
end
fprintf('Rule for use in the plug-in (accuracy >= %g %%, >= %g points above "always tail"): %s\n', ...
    minAccuracyPct, minGainPct, ruleResult);

%% Figure
% A fixed light theme gives the same PNG on every computer.
figureHandle = figure('Name', 'MUE tail-or-note classifier', 'Theme', 'light', ...
    'Position', figurePositionPx);
axesHandle = axes(figureHandle);
shownTail = pickRows(find(isTail), numPlottedPerClass, stream);
shownStart = pickRows(find(~isTail), numPlottedPerClass, stream);
tailPoints = scatter(axesHandle, testBelowDb(shownTail), testSlopeDbPerS(shownTail), ...
    markerAreaPt, tailColor, 'filled', 'MarkerFaceAlpha', markerOpacity);
hold(axesHandle, 'on');
startPoints = scatter(axesHandle, testBelowDb(shownStart), testSlopeDbPerS(shownStart), ...
    markerAreaPt, startColor, 'filled', 'MarkerFaceAlpha', markerOpacity);

% On the decision line the probability is 0.5, which means
% weights(1) + weights(2) * belowDb + weights(3) * slopeDbPerS = 0.
lineSlopeDbPerS = -(weights(1) + weights(2) * plotRangeBelowDb) / weights(3);
decisionLine = plot(axesHandle, plotRangeBelowDb, lineSlopeDbPerS, '--', ...
    'Color', lineColor, 'LineWidth', lineWidthPt);
hold(axesHandle, 'off');

grid(axesHandle, 'on');
xlim(axesHandle, plotRangeBelowDb);
ylim(axesHandle, plotRangeSlopeDbPerS);
xlabel(axesHandle, 'Band input level below Floor (dB)');
ylabel(axesHandle, 'Slope of the band input level (dB per second)');
title(axesHandle, sprintf( ...
    'MUE tail-or-note classifier on synthesized test clips: %.1f %% of %d samples correct', ...
    accuracyPct, numel(isTail)));
shownSlopeDbPerS = testSlopeDbPerS([shownTail; shownStart]);
numOutside = nnz(shownSlopeDbPerS < plotRangeSlopeDbPerS(1) ...
    | shownSlopeDbPerS > plotRangeSlopeDbPerS(2));
subtitle(axesHandle, sprintf( ...
    '%d samples of each label are shown; %d of them lie outside the slope range of the plot', ...
    numel(shownTail), numOutside));
legend(axesHandle, [tailPoints, startPoints, decisionLine], ...
    {'Label "tail": steady or decaying sound (hiss, held tones, reverberation)', ...
     sprintf('Label "start": a sound whose level rises by at least %g dB per second', ...
        eventSettings.clearRiseDbPerS), ...
     'Probability 0.5 (below the line the Floor acts, above it the Floor holds back)'}, ...
    'Location', 'southoutside');

figurePath = fullfile(outputFolder, 'tailClassifier.png');
exportgraphics(figureHandle, figurePath, 'Resolution', exportResolutionDpi);
fprintf('Saved %s\n', figurePath);

%% Local functions
function [eventClip, isStarting, isNearStart] = makeEventClip(stream, fs, eventSettings)
%MAKEEVENTCLIP One clip of dry events with silence between them.
%   stream          random stream of the script
%   fs              sample rate in Hz
%   eventSettings   struct of the event settings (first settings section)
%   eventClip       [numSamples, 1], linear amplitude; 1 is full scale
%   isStarting      [numSamples, 1], true while an event is starting: while
%                   its level rises clearly and for startHoldMs after that
%   isNearStart     [numSamples, 1], true from the start of an event until
%                   settleMs after its level stopped rising
%
%   After the lead-in the clip is cut into one slot per event. Each event
%   starts at a random time in its slot and ends at least minSilenceS
%   before the slot does.
leadInSamples = round(eventSettings.leadInS * fs);
slotSamples = round(eventSettings.slotS * fs);
silenceSamples = round(eventSettings.minSilenceS * fs);
holdSamples = round(eventSettings.startHoldMs * 1e-3 * fs);
settleSamples = round(eventSettings.settleMs * 1e-3 * fs);
eventClip = zeros(leadInSamples + eventSettings.eventsPerClip * slotSamples, 1);
isStarting = false(size(eventClip));
isNearStart = false(size(eventClip));
for slot = 1:eventSettings.eventsPerClip
    [event, riseSamples, clearRiseSamples] = makeEvent(stream, fs, eventSettings);
    latestStart = slotSamples - numel(event) - silenceSamples;
    firstSample = leadInSamples + (slot - 1) * slotSamples + randi(stream, latestStart);
    eventClip(firstSample:firstSample + numel(event) - 1) = event;
    isStarting(firstSample:firstSample + clearRiseSamples + holdSamples - 1) = true;
    isNearStart(firstSample:firstSample + riseSamples + settleSamples - 1) = true;
end
end

function [event, riseSamples, clearRiseSamples] = makeEvent(stream, fs, eventSettings)
%MAKEEVENT One dry event of a random kind at a random peak level.
%   event              [numSamples, 1]; its largest absolute value is the
%                      drawn peak level
%   riseSamples        number of samples at the start over which its level rises
%   clearRiseSamples   number of those samples over which it rises clearly
%                      (by at least clearRiseDbPerS)
numKinds = 5;
peakRangeDb = eventSettings.peakRangeDb;
switch randi(stream, numKinds)
    case 1
        [event, riseSamples] = makePluckedTone(stream, fs, eventSettings);
    case 2
        [event, riseSamples] = makeNoiseBurst(stream, fs, eventSettings);
    case 3
        [event, riseSamples] = makeFadeInTone(stream, fs, eventSettings);
    case 4
        [event, riseSamples] = makeHit(stream, fs, eventSettings);
    otherwise
        [event, riseSamples] = makeQuietTone(stream, fs, eventSettings);
        peakRangeDb = eventSettings.quietPeakRangeDb;
end
peakDb = drawUniform(stream, peakRangeDb);
event = event / max(abs(event)) * 10^(peakDb / 20);

% Every rise is a linear amplitude ramp. Its level rises by 20*log10(e)/t
% dB per second at the time t after its start, which is at least
% clearRiseDbPerS until t = 20*log10(e)/clearRiseDbPerS.
clearRiseS = 20 * log10(exp(1)) / eventSettings.clearRiseDbPerS;
clearRiseSamples = min(riseSamples, round(clearRiseS * fs));
end

function [event, riseSamples] = makePluckedTone(stream, fs, eventSettings)
%MAKEPLUCKEDTONE Tone with harmonics that starts at once and decays exponentially.
toneHz = drawLogUniform(stream, eventSettings.toneRangeHz);
lengthS = drawLogUniform(stream, eventSettings.pluckLengthRangeS);
timeS = (0:round(lengthS * fs) - 1)' / fs;

% Harmonics at or above half the sample rate would alias and are left out.
harmonics = 1:eventSettings.numPluckHarmonics;
harmonics = harmonics(harmonics * toneHz < fs / 2);
wave = sin(2 * pi * toneHz * timeS * harmonics) * (1 ./ harmonics');

decayDb = -eventSettings.decayRangeDb * timeS / lengthS;
[event, riseSamples] = rampEdges(wave .* 10.^(decayDb / 20), fs, ...
    eventSettings.edgeMs, eventSettings.edgeMs);
end

function [event, riseSamples] = makeNoiseBurst(stream, fs, eventSettings)
%MAKENOISEBURST White noise at a constant level.
lengthS = drawLogUniform(stream, eventSettings.burstLengthRangeS);
wave = randn(stream, round(lengthS * fs), 1);
[event, riseSamples] = rampEdges(wave, fs, eventSettings.edgeMs, eventSettings.edgeMs);
end

function [event, riseSamples] = makeFadeInTone(stream, fs, eventSettings)
%MAKEFADEINTONE Sine whose amplitude rises linearly, then stays at its peak level.
toneHz = drawLogUniform(stream, eventSettings.toneRangeHz);
fadeInS = drawUniform(stream, eventSettings.fadeInRangeS);
holdS = drawUniform(stream, eventSettings.holdRangeS);
timeS = (0:round((fadeInS + holdS) * fs) - 1)' / fs;
wave = sin(2 * pi * toneHz * timeS);
[event, riseSamples] = rampEdges(wave, fs, fadeInS * 1e3, eventSettings.edgeMs);
end

function [event, riseSamples] = makeHit(stream, fs, eventSettings)
%MAKEHIT White noise that starts at full level and decays fast (percussive hit).
lengthS = drawLogUniform(stream, eventSettings.hitLengthRangeS);
timeS = (0:round(lengthS * fs) - 1)' / fs;
decayDb = -eventSettings.decayRangeDb * timeS / lengthS;
wave = randn(stream, numel(timeS), 1) .* 10.^(decayDb / 20);
noRampMs = 0;                   % a hit starts with its loudest sample
[event, riseSamples] = rampEdges(wave, fs, noRampMs, eventSettings.edgeMs);
end

function [event, riseSamples] = makeQuietTone(stream, fs, eventSettings)
%MAKEQUIETTONE Sine that starts at once and is held at a constant level.
toneHz = drawLogUniform(stream, eventSettings.toneRangeHz);
lengthS = drawUniform(stream, eventSettings.quietLengthRangeS);
timeS = (0:round(lengthS * fs) - 1)' / fs;
wave = sin(2 * pi * toneHz * timeS);
[event, riseSamples] = rampEdges(wave, fs, eventSettings.edgeMs, eventSettings.edgeMs);
end

function [wave, riseSamples] = rampEdges(wave, fs, riseMs, fallMs)
%RAMPEDGES Linear amplitude ramp from 0 at the start and to 0 at the end of a wave.
%   riseMs, fallMs   ramp lengths in ms; 0 leaves that edge as it is
%   riseSamples      length of the ramp at the start in samples
riseSamples = round(riseMs * 1e-3 * fs);
fallSamples = round(fallMs * 1e-3 * fs);
wave(1:riseSamples) = wave(1:riseSamples) .* (0:riseSamples - 1)' / riseSamples;
wave(end - fallSamples + 1:end) = wave(end - fallSamples + 1:end) ...
    .* (fallSamples - 1:-1:0)' / fallSamples;
end

function value = drawUniform(stream, range)
%DRAWUNIFORM Random number between range(1) and range(2), all values equally likely.
value = range(1) + (range(2) - range(1)) * rand(stream);
end

function value = drawLogUniform(stream, range)
%DRAWLOGUNIFORM Random number between range(1) and range(2), all ratios equally likely.
%   Used for frequencies and lengths, which are heard as ratios.
value = range(1) * (range(2) / range(1))^rand(stream);
end

function hiss = makeHiss(stream, numSamples, fs, hissSettings)
%MAKEHISS Steady white or pink noise for a whole clip, or silence.
%   hiss   [numSamples, 1]; all zeros for the clips that get no hiss
hiss = zeros(numSamples, 1);
if rand(stream) >= hissSettings.clipShare
    return
end
noise = randn(stream, numSamples, 1);
if rand(stream) < hissSettings.pinkShare
    % Pink noise has the same power in every octave: its power per Hz
    % falls in proportion to 1/frequency. So the amplitude of every
    % frequency of the white noise is divided by the square root of that
    % frequency.
    binHz = min(0:numSamples - 1, numSamples:-1:1)' * fs / numSamples;
    shaping = zeros(numSamples, 1);
    isKept = binHz >= hissSettings.pinkLowestHz;
    shaping(isKept) = 1 ./ sqrt(binHz(isKept));
    noise = real(ifft(fft(noise) .* shaping));
end
levelDb = drawUniform(stream, hissSettings.levelRangeDb);
hiss = noise / sqrt(mean(noise.^2)) * 10^(levelDb / 20);
end

function wetClip = addReverb(dryClip, stream, fs, reverbSettings)
%ADDREVERB Dry clip plus reverberation with randomly drawn decay settings.
%   dryClip, wetClip   [numSamples, 1]
%   reverbSettings     struct of the ranges (third settings section)
allReverberation = 1;           % WetDryMix = 1: the reverberator returns no dry signal
reverb = reverberator('SampleRate', fs, 'WetDryMix', allReverberation, ...
    'DecayFactor', drawUniform(stream, reverbSettings.decayFactorRange), ...
    'HighFrequencyDamping', drawUniform(stream, reverbSettings.dampingRange));
reverberation = reverb(dryClip);            % [numSamples, 2]: left and right
gain = 10^(drawUniform(stream, reverbSettings.gainRangeDb) / 20);
leftChannel = 1;                % the floor works on one channel at a time
wetClip = dryClip + gain * reverberation(:, leftChannel);
end

function samples = labelClip(eventClip, isStarting, isNearStart, wetClip, analysis)
%LABELCLIP Features and labels of the samples of one clip that the fit can use.
%   eventClip     dry events without hiss and reverberation, [numSamples, 1]
%   isStarting    true while an event is starting, [numSamples, 1]
%   isNearStart   true from the start of an event until the Floor's slope
%                 reading has fallen back, [numSamples, 1]
%   wetClip       events, hiss and reverberation together, [numSamples, 1]
%   analysis      struct of crossover, floor and label settings
%   samples       [numKept, 3]: belowDb, slopeDbPerS, label (1 tail,
%                 0 start), from all bands
numBands = size(analysis.floorMemory, 3);
eventBands = mue.splitBands(eventClip, analysis.xoverMemory, analysis.coeffs);
wetBands = mue.splitBands(wetClip, analysis.xoverMemory, analysis.coeffs);

isOnStep = false(size(wetClip));
isOnStep(analysis.stepSamples:analysis.stepSamples:end) = true;
isOnStep(1:analysis.leadInSamples) = false;

samplesOfBand = cell(numBands, 1);
for b = 1:numBands
    % The two features, measured by the plug-in's own floor on the wet band.
    [~, ~, ~, features] = mue.computeFloor(wetBands(:, 1, b), ...
        analysis.floorMemory(:, 1, b), analysis.floorParams);

    % The starting sound of this band: the band's share of the events,
    % only while an event is starting.
    startLevelDb = measureLevelDb(eventBands(:, 1, b) .* isStarting, ...
        analysis.levelWindowSamples);
    wetLevelDb = measureLevelDb(wetBands(:, 1, b), analysis.levelWindowSamples);
    [isTail, isUsable] = labelSamples(startLevelDb, wetLevelDb, features(:, 1), ...
        isNearStart, analysis);

    isKept = isUsable & isOnStep;
    samplesOfBand{b} = [features(isKept, :), double(isTail(isKept))];
end
samples = vertcat(samplesOfBand{:});
end

function levelDb = measureLevelDb(signal, windowSamples)
%MEASURELEVELDB Short-time RMS level in dB over the last windowSamples samples.
%   signal    [numSamples, 1], linear amplitude
%   levelDb   [numSamples, 1]; 0 dB is an RMS value of 1 (full scale)
%
%   The window ends at the current sample. The level at one moment then
%   contains no sound that starts later, as in the plug-in.
smallestMeanSquare = 1e-20;     % keeps digital silence at -200 dB instead of -Inf
meanSquare = movmean(signal.^2, [windowSamples - 1, 0]);
levelDb = 10 * log10(meanSquare + smallestMeanSquare);
end

function [isTail, isUsable] = labelSamples(startLevelDb, wetLevelDb, belowDb, isNearStart, analysis)
%LABELSAMPLES Label of every sample of one band, and whether the fit can use it.
%   startLevelDb   short-time level of the starting sound in the band, dB
%   wetLevelDb     short-time level of the wet band, dB
%   belowDb        how far the floor measured the wet band below Floor, dB
%   isNearStart    true from the start of an event until the Floor's slope
%                  reading has fallen back
%   isTail         true: steady or decaying sound (label 1); false: start
%                  (label 0)
%   isUsable       false: neither of the two classes, or the Floor does
%                  not act, or silence
startMinusWetDb = startLevelDb - wetLevelDb;
isStart = abs(startMinusWetDb) <= analysis.startWithinDb;
isTail = startMinusWetDb < -analysis.tailBelowDb & ~isNearStart;
doesFloorAct = belowDb > -analysis.floorMarginDb;
isSilent = wetLevelDb < analysis.silenceDb;
isUsable = (isStart | isTail) & doesFloorAct & ~isSilent;
end

function counts = countClasses(labels)
%COUNTCLASSES Number of samples of each class: [tail, start].
counts = [nnz(labels == 1), nnz(labels == 0)];
end

function samples = keepClassRatio(samples, tailsPerStart, stream)
%KEEPCLASSRATIO Random subset with a set number of "tail" samples per "start" sample.
%   samples         [numSamples, 3]; column 3 is the label (1 tail, 0 start)
%   tailsPerStart   whole number of "tail" samples kept for each "start" sample
tailRows = find(samples(:, 3) == 1);
startRows = find(samples(:, 3) == 0);
numStart = min(numel(startRows), floor(numel(tailRows) / tailsPerStart));
keptRows = [pickRows(tailRows, tailsPerStart * numStart, stream); ...
    pickRows(startRows, numStart, stream)];
samples = samples(sort(keptRows), :);
end

function rows = pickRows(rows, numPicked, stream)
%PICKROWS Random subset of numPicked of the given row numbers (all when there are fewer).
numPicked = min(numPicked, numel(rows));
order = randperm(stream, numel(rows), numPicked);
rows = rows(order(:));
end

function weights = fitLogisticRegression(features, labels, numIterations, learningRate)
%FITLOGISTICREGRESSION Weights of a logistic regression, found by gradient descent.
%   features   [numSamples, 2]: belowDb, slopeDbPerS
%   labels     [numSamples, 1]: 1 tail, 0 start
%   weights    [bias, weight of belowDb, weight of slopeDbPerS], as
%              mue.classifyTail expects them
%
%   The fit lowers the mean cross-entropy between the labels and the
%   probability 1 / (1 + exp(-(bias + features * weights))). Each step
%   moves the weights against the gradient of that mean.
%
%   Gradient descent needs inputs of similar size, so it runs on features
%   shifted to mean 0 and scaled to standard deviation 1. The weights are
%   converted back to the units of the features at the end.
center = mean(features, 1);
spread = std(features, 0, 1);
numSamples = size(features, 1);
inputs = [ones(numSamples, 1), (features - center) ./ spread];

scaledWeights = zeros(3, 1);
for iteration = 1:numIterations
    probability = 1 ./ (1 + exp(-inputs * scaledWeights));
    gradient = inputs' * (probability - labels) / numSamples;
    scaledWeights = scaledWeights - learningRate * gradient;
end

featureWeights = scaledWeights(2:3)' ./ spread;
bias = scaledWeights(1) - sum(featureWeights .* center);
weights = [bias, featureWeights];
end
