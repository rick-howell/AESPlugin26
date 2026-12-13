function ok = checkControls()
%CHECKCONTROLS Measures whether each of the 26 controls of MUE does what its name says.
%   ok = checkControls() creates MUE plug-in objects, sets their controls
%   through the public properties and sends test signals through them as a
%   host does: setSampleRate, reset, then one call of process per frame of
%   512 samples (48 kHz, stereo). For each control it processes a test
%   signal with the control at two or three values and compares the
%   measured change of the output with the change that the name of the
%   control promises.
%
%   Input:
%     none; every setting is a named value in the local function
%     measurementSettings, the first local function of this file
%
%   Output:
%     ok   logical scalar, true when all 26 rows are PASS
%
%   Printed in the Command Window and written as plain text to
%   scripts/output/controlCheck.txt:
%     - the host settings and the starting settings of every measurement
%     - one table row per control, in three groups: the control, the
%       values tried, each measured quantity with its unit, the expected
%       quantity next to it, and PASS or CHECK. CHECK means that a
%       measured quantity is outside its expected range; a person then
%       examines the numbers of that row and the plug-in code.
%     - the number of PASS rows and CHECK rows, and the run time in s
%
%   Conventions:
%     - Levels are RMS levels in dB re full scale (dBFS): 0 dBFS is an RMS
%       value of 1, so a sine with a peak value of 1 has -3.01 dBFS.
%     - Every measurement uses a new MUE object with the starting settings
%       (cfg.start in measurementSettings) plus the changes that its row
%       names. The starting settings are the defaults of MUE.m on
%       December 12, 2026, except that Saturation, ComponentVariation and
%       LRMismatch are off. All 26 are set by this file, so the results
%       stay the same when the team changes a default in MUE.m.
%     - A steady level is measured over the last 0.5 s of a 1 s signal,
%       after the gain loops have stopped changing.
%     - The rows ComponentVariation, LRMismatch and TempComp contain
%       numbers that differ on every call, because each MUE object draws
%       its own part deviations and its own temperature sequence, with a
%       seed taken from the clock.
%
%   Run time: about 1 minute. Call from any folder:
%     addpath scripts; ok = checkControls();
%   Uses Audio Toolbox (integratedLoudness), DSP System Toolbox
%   (dsp.ColoredNoise) and Signal Processing Toolbox (freqz).
%
%   See also MUE, mue.processFrame, plotStepResponse, plotStaticCurve, checkAll.

% MUE.m and its enumerations are in the folder above this file. The path
% entry is removed again when the function ends.
scriptFolder = fileparts(mfilename('fullpath'));
previousPath = addpath(fileparts(scriptFolder));
restorePath = onCleanup(@() path(previousPath));

cfg = measurementSettings();
startTime = tic;
headerLines = describeSettings(cfg);
fprintf('%s\n', headerLines);

groupTitles = ["Group A: Crossover and analog model", ...
               "Group B: Compressor loop", ...
               "Group C: Floor, levels and output"];
groupChecks = {@checkCrossoverAndAnalogModel, @checkCompressorLoop, ...
               @checkFloorLevelsAndOutput};

% Each group is printed as soon as it is measured, so that the person who
% waits sees the progress.
numGroups = numel(groupTitles);
groupLines = cell(numGroups, 1);
isPassOfGroup = cell(numGroups, 1);
for groupIndex = 1:numGroups
    rows = groupChecks{groupIndex}(cfg);
    groupLines{groupIndex} = formatGroup(groupTitles(groupIndex), rows, cfg);
    isPassOfGroup{groupIndex} = [rows.isPass]';
    fprintf('%s\n', groupLines{groupIndex});
end

isPass = vertcat(isPassOfGroup{:});
ok = all(isPass);
summaryLines = describeSummary(isPass, toc(startTime));
fprintf('%s\n', summaryLines);

outputFolder = fullfile(scriptFolder, 'output');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end
outputPath = fullfile(outputFolder, cfg.outputFileName);
writelines([headerLines; vertcat(groupLines{:}); summaryLines], outputPath);
fprintf('Wrote %s\n', outputPath);
end

%% Settings
function cfg = measurementSettings()
%MEASUREMENTSETTINGS Every fixed value of checkControls, with its unit.
%   cfg   struct; the comment after each field gives the unit and the reason

% --- Host ------------------------------------------------------------------
cfg.fs = 48000;                 % Hz; sample rate of every measurement
cfg.frameSamples = 512;         % samples per call of process

% --- Starting settings of every measurement ----------------------------------
% One value for each of the 26 controls: the defaults of MUE.m on
% December 12, 2026, except that Saturation, ComponentVariation and
% LRMismatch are off, so that the plug-in adds no distortion and gives the
% same output on every call. The values are typed here and not read from a
% MUE object, so that the results stay the same when the team changes a
% default in MUE.m.
start.XoverType = MueXoverType.LinkwitzRiley24;
start.LowXoverHz = 120;         % Hz
start.HighXoverHz = 2500;       % Hz
start.XoverP1 = 0.5;            % Q
start.XoverP2 = 0.5;            % Q
start.Weighting = MueWeighting.KWeighted;
start.UpwardRatio = 2;          % :1
start.DownwardRatio = 4;        % :1
start.AttackMs = 10;            % ms
start.ReleaseMs = 100;          % ms
start.FloorDb = -60;            % dB
start.LowThresholdDb = -24;        % dB
start.MidThresholdDb = -24;        % dB
start.HighThresholdDb = -24;       % dB
start.LowGainDb = 0;            % dB
start.MidGainDb = 0;            % dB
start.HighGainDb = 0;           % dB
start.LowMute = false;
start.MidMute = false;
start.HighMute = false;
start.Saturation = false;
start.ComponentVariation = false;
start.LRMismatch = false;
start.TempComp = true;
start.AutoGain = false;
start.OutputGainDb = 0;         % dB
cfg.start = start;

% --- Changes to the starting settings that several rows use -------------------
% "No gain change": ratios of 1:1 give a gain of 0 dB at every level, and
% the lowest Floor value keeps the floor from lowering a band that the
% crossover has made quiet. Only the crossover then changes the signal.
cfg.noGainChange = struct('UpwardRatio', 1, 'DownwardRatio', 1, 'FloorDb', -90);
% "Mid band alone": the crossover sends 2.5 % of the amplitude of a 1 kHz
% tone (32 dB below the tone) to the high band, and the high band's loop
% raises that part. With the low and the high band muted, the output is
% the output of the mid band's loop alone.
cfg.midBandAlone = struct('LowMute', true, 'HighMute', true);

% --- Steady levels ---------------------------------------------------------------
cfg.settleS = 0.5;              % s; start of a signal that is not measured. After
                                % this time the output level of every test tone
                                % is within 0.001 dB of its level after 2.5 s
                                % (measured on December 12, 2026).
cfg.measureS = 0.5;             % s; measured part at the end of a signal. Every
                                % tone frequency below is a multiple of
                                % 1/measureS = 2 Hz, so the part contains a whole
                                % number of periods of every tone.
cfg.smallestAmplitude = 1e-12;  % linear amplitude; a tone that is absent gets a
                                % level of -240 dBFS instead of -Inf

% --- Test tones --------------------------------------------------------------------
cfg.midToneHz = 1000;           % Hz; tone inside the mid band. At 1 kHz the
                                % K-weighted level equals the RMS level.
cfg.belowThresholdDb = 10;         % dB; distance below Threshold of the tone for UpwardRatio.
                                   % At ratio 4 the loop then needs 7.5 dB of boost,
                                   % inside the largest boost (maxBoostDb = 12 dB)
cfg.aboveThresholdDb = 12;         % dB; distance above Threshold of the tone for DownwardRatio
cfg.bandToneHz = [40 500 8000]; % Hz; one tone inside each band (low, mid, high)
cfg.bandToneLevelDb = -38;      % dBFS; level of each of the three tones: 14 dB
                                % below Threshold and 22 dB above Floor
cfg.xoverToneLevelDb = -30;     % dBFS; level of each tone in the crossover rows.
                                % The sum of the ten tones for XoverType then has
                                % a peak below 0.45 (full scale is 1).

% --- Group A: crossover ------------------------------------------------------------
cfg.sumToneHz = [30 60 120 250 500 1000 2500 5000 10000 16000];   % Hz; tones for
                                % the level of the sum of the bands
cfg.slopeToneHz = [480 960];    % Hz; two and three octaves above the low crossover
cfg.typeSlopeDbPerOctave = [24 12];   % dB per octave; the numbers in the names
                                % LinkwitzRiley24 and StateVariable12
cfg.slopeToleranceDb = 1;       % dB per octave; allowed difference from those numbers
cfg.lowXoverTryHz = [120 500];      % Hz; values tried for LowXoverHz
cfg.highXoverTryHz = [2500 6000];   % Hz; values tried for HighXoverHz
cfg.crossoverLevelDb = 20 * log10(0.5);   % dB; a Linkwitz-Riley band has half the
                                % input amplitude at its crossover frequency
cfg.resonanceTry = [0.5 2];     % Q; values tried for XoverP1 and XoverP2
cfg.resonanceToleranceDb = 1;   % dB; allowed difference from 20*log10(2 / 0.5) dB

% --- Group A: saturation, part switches, temperature ------------------------------
cfg.loudPeakDb = 6;             % dBFS; peak level of the loud tone, 6 dB above the
                                % level that the saturation approaches (0 dBFS)
cfg.quietPeakDb = -36;          % dBFS; peak level of the quiet tone
cfg.sinePeakToRmsDb = 20 * log10(sqrt(2));   % dB; peak level minus RMS level of a sine
cfg.smallestThdRisePct = 1;     % percent; Saturation on must add at least this much
                                % harmonic distortion to the loud tone
cfg.quietToleranceDb = 0.1;     % dB; largest level change of the quiet tone
cfg.seedPauseS = 0.01;          % s; wait between the creation of two MUE objects.
                                % The seed of an object's part deviations is the
                                % clock in milliseconds (MUE.makeSeed), so two
                                % objects created within the same millisecond
                                % would be the same unit.
cfg.smallestPartDifferenceDb = 0.001;   % dB; smallest level difference that counts
                                % as a measured difference between two units
cfg.largestPartDifferenceDb = 2;        % dB; the part tolerances (1 % resistors,
                                % 5 % capacitors, 2 mV transistor pairs) move a
                                % level by less than this
cfg.driftS = 5;                 % s; duration over which the level is observed
                                % for TempComp. The modeled temperature has a time
                                % constant of 30 s (driftTimeConstantS); in 5 s it
                                % changes by about 1.6 degC (standard deviation).
cfg.driftWindowS = 0.1;         % s; the level is measured once per this duration
cfg.steadyRangeDb = 0.001;      % dB; a level that stays inside this range is constant
cfg.driftRangeDb = 0.005;       % dB; a level that leaves this range has changed

% --- Group B: loop -----------------------------------------------------------------
cfg.weightingToneHz = [40 8000];    % Hz; one low and one high tone (low and high band)
cfg.weightingToneLevelDb = -40;     % dBFS; level of each of the two tones
cfg.upwardTry = [1 2 4];        % :1; values tried for UpwardRatio
cfg.downwardTry = [1 4 20];     % :1; values tried for DownwardRatio
cfg.loopToleranceDb = 1;        % dB; allowed difference between a measured level
                                % and the plain ratio formula. The formula leaves
                                % out the knee of the gain law (kneeWidthDb = 6 dB)
                                % and the 0.2 dB by which the crossover lowers a
                                % 1 kHz tone in the mid band.
cfg.attackTryMs = [2 20 200];       % ms; values tried for AttackMs
cfg.releaseTryMs = [5 100 2000];    % ms; values tried for ReleaseMs
cfg.timeFactorRange = [0.5 2];  % measured time divided by knob value: allowed range
cfg.completedFraction = 0.63;   % share of the level change that defines the measured
                                % time (a one-pole filter completes 63 % of a step
                                % in one time constant), as in plotStepResponse
cfg.levelWindowMs = 2;          % ms; RMS window of the level curve: two periods of
                                % the 1 kHz tone. Trade-off: times near or below
                                % the window length are not resolved (measured:
                                % Attack 1 ms gives 1.9 ms, Release 2 ms gives
                                % 0 ms), so no such knob value is tried.
cfg.shortestStepBlockS = 0.5;   % s; shortest duration before and after the step
cfg.stepBlockTimeConstants = 8; % the signal lasts this many knob values before and
                                % after the step, so that the level stops changing
cfg.settleCheckMs = 50;         % ms; the level counts as settled when it changed
cfg.settledToleranceDb = 0.1;   % dB; by less than this over the last settleCheckMs
cfg.smallestMeanSquare = 1e-12; % mean-square value (full scale is 1); digital
                                % silence gets a level of -120 dB in the level
                                % curve instead of -Inf
cfg.thresholdStepDb = 6;           % dB; change of a Threshold knob

% --- Group C: floor, levels, output --------------------------------------------------
cfg.floorToneLevelDb = -70;     % dBFS; level of the 1 kHz tone for FloorDb
cfg.floorTryDb = [-90 -60 -40]; % dB; values tried for FloorDb: 20 dB below the
                                % tone, 10 dB above it, 30 dB above it
cfg.gainStepDb = 6;             % dB; change of a band Gain knob
cfg.exactToleranceDb = 0.1;     % dB; allowed difference where the control sets a
                                % gain or a level directly
cfg.unchangedToleranceDb = 0.2; % dB; largest change of a tone that the control
                                % under test is not meant to change
cfg.smallestMuteDropDb = 30;    % dB; the tone of a muted band must fall by at least
                                % this much. It is not removed completely: the
                                % 24 dB/octave crossover sends a part of it, 38 dB
                                % to 50 dB below the tone, to the next band.
cfg.noiseLevelDb = -30;         % dBFS; level of the pink noise for AutoGain
cfg.noiseSeed = 1;              % seed of the noise; every call uses the same noise
cfg.autoGainSettleS = 3;        % s; not measured: three times the 1 s averaging
                                % time of the two loudness averages (autoGainTimeS)
cfg.loudnessS = 2;              % s; part at the end over which loudness is measured
cfg.autoGainToleranceDb = 0.5;  % dB; largest loudness difference with AutoGain on
cfg.autoGainOffDb = 1;          % dB; with AutoGain off the loudness must differ by
                                % more than this, or the switch has nothing to correct
cfg.outputGainTryDb = [-12 0 6];    % dB; values tried for OutputGainDb

% --- Comparison of two outputs ----------------------------------------------------
cfg.sameOutputTolerance = 1e-12;    % linear amplitude (full scale is 1); two outputs
                                % whose samples differ by less are the same output

% --- Table ---------------------------------------------------------------------------
cfg.columnWidths = [18 16 46 40];   % characters: control, values tried, measured, expected
cfg.columnGap = "  ";               % text between two columns
cfg.outputFileName = 'controlCheck.txt';
end

%% Groups
function rows = checkCrossoverAndAnalogModel(cfg)
%CHECKCROSSOVERANDANALOGMODEL The nine rows of group A.
exchanged = measureExchangedKnobs(cfg);
rows = [checkXoverType(cfg), ...
        checkXoverFrequency("LowXoverHz", exchanged, cfg), ...
        checkXoverFrequency("HighXoverHz", exchanged, cfg), ...
        checkResonance(cfg), ...
        checkSaturation(cfg), ...
        checkPartSwitches(cfg), ...
        checkTempComp(cfg)];
end

function rows = checkCompressorLoop(cfg)
%CHECKCOMPRESSORLOOP The eight rows of group B.
rows = [checkWeighting(cfg), ...
        checkRatio("UpwardRatio", cfg), ...
        checkRatio("DownwardRatio", cfg), ...
        checkStepTime("AttackMs", cfg), ...
        checkStepTime("ReleaseMs", cfg), ...
        checkBandControls("ThresholdDb", cfg)];
end

function rows = checkFloorLevelsAndOutput(cfg)
%CHECKFLOORLEVELSANDOUTPUT The nine rows of group C.
rows = [checkFloor(cfg), ...
        checkBandControls("GainDb", cfg), ...
        checkBandControls("Mute", cfg), ...
        checkAutoGain(cfg), ...
        checkOutputGain(cfg)];
end

%% Group A: crossover
function row = checkXoverType(cfg)
%CHECKXOVERTYPE Row for XoverType: level of the sum of the bands, and slope of one band.
types = [MueXoverType.LinkwitzRiley24, MueXoverType.StateVariable12];
[largestChangeDb, slopeDbPerOctave] = measureXoverType(types, cfg);

measured = [ ...
    sprintf("%d tones from %g Hz to %g Hz, all bands, no gain change; largest " + ...
        "difference between output level and input level: %s dB", numel(cfg.sumToneHz), ...
        cfg.sumToneHz(1), cfg.sumToneHz(end), listNumbers(largestChangeDb, "%.3f")); ...
    sprintf("low band alone, tones at %g Hz and %g Hz; fall of the level per " + ...
        "octave: %s dB", cfg.slopeToneHz(1), cfg.slopeToneHz(2), ...
        listNumbers(slopeDbPerOctave, "%.1f"))];
expected = [ ...
    sprintf("at most %g dB for both types: the sum of the bands has the level " + ...
        "of the input", cfg.exactToleranceDb); ...
    sprintf("%s dB (+/-%g dB): the numbers in the names of the two types", ...
        listNumbers(cfg.typeSlopeDbPerOctave, "%g"), cfg.slopeToleranceDb)];
isPass = [all(largestChangeDb <= cfg.exactToleranceDb), ...
    all(abs(slopeDbPerOctave - cfg.typeSlopeDbPerOctave) <= cfg.slopeToleranceDb)];
row = makeRow("XoverType", join(string(types), ", "), measured, expected, isPass);
end

function [largestChangeDb, slopeDbPerOctave] = measureXoverType(types, cfg)
%MEASUREXOVERTYPE Level of the sum of the bands and slope of the low band, per crossover type.
%   types              crossover types to measure (MueXoverType), [1, numTypes]
%   largestChangeDb    largest difference between the output level and the
%                      input level of a tone with all bands on, dB, [1, numTypes]
%   slopeDbPerOctave   fall of the low band's level per octave above the low
%                      crossover frequency, dB per octave, [1, numTypes]
sumTones = makeSteadyTones(cfg.sumToneHz, cfg.xoverToneLevelDb, cfg);
slopeTones = makeSteadyTones(cfg.slopeToneHz, cfg.xoverToneLevelDb, cfg);
octaves = log2(cfg.slopeToneHz(2) / cfg.slopeToneHz(1));

largestChangeDb = zeros(1, numel(types));
slopeDbPerOctave = zeros(1, numel(types));
for typeIndex = 1:numel(types)
    settings = cfg.noGainChange;
    settings.XoverType = types(typeIndex);
    changeDb = outputToneLevelsDb(settings, sumTones, cfg.sumToneHz, cfg) ...
        - cfg.xoverToneLevelDb;
    largestChangeDb(typeIndex) = max(abs(changeDb));

    settings.MidMute = true;
    settings.HighMute = true;
    bandDb = outputToneLevelsDb(settings, slopeTones, cfg.slopeToneHz, cfg);
    slopeDbPerOctave(typeIndex) = (bandDb(1) - bandDb(2)) / octaves;
end
end

function exchanged = measureExchangedKnobs(cfg)
%MEASUREEXCHANGEDKNOBS Where the crossovers sit with the two knob values exchanged.
%   With LowXoverHz above HighXoverHz the knobs push each other: both
%   crossovers sit one critical band apart around the knobs' centre on the
%   Bark scale (mue.spaceCrossovers). A tone at each expected crossover
%   frequency goes through the band next to it alone.
%   exchanged.freqHz     expected crossover frequencies, Hz, [low high]
%   exchanged.gapBark    their distance on the Bark scale
%   exchanged.changeDb   output level minus input level of each tone, dB
%   exchanged.expectedDb expected value of changeDb: -6.02 dB at each
%                        crossover; the high band also passes the high-pass
%                        of the low crossover, which matters when the two
%                        are close (Linkwitz-Riley high-pass: r^4/(1+r^4)
%                        with r = frequency / crossover frequency)
knobHz = [cfg.start.HighXoverHz; cfg.start.LowXoverHz];
freqHz = mue.spaceCrossovers(knobHz, cfg.fs)';
toBark = @(f) 26.81 * f ./ (1960 + f) - 0.53;   % Traunmueller 1990, as in mue.spaceCrossovers
mutedBands = {["MidMute", "HighMute"], ["LowMute", "MidMute"]};
changeDb = zeros(1, 2);
for stage = 1:2
    settings = cfg.noGainChange;
    settings.LowXoverHz = knobHz(1);
    settings.HighXoverHz = knobHz(2);
    settings.(mutedBands{stage}(1)) = true;
    settings.(mutedBands{stage}(2)) = true;
    tone = makeSteadyTones(freqHz(stage), cfg.xoverToneLevelDb, cfg);
    changeDb(stage) = outputToneLevelsDb(settings, tone, freqHz(stage), cfg) ...
        - cfg.xoverToneLevelDb;
end
exchanged.freqHz = freqHz;
exchanged.gapBark = diff(toBark(freqHz));
exchanged.changeDb = changeDb;
ratio = freqHz(2) / freqHz(1);
exchanged.expectedDb = cfg.crossoverLevelDb + [0, 20*log10(ratio^4 / (1 + ratio^4))];
end

function row = checkXoverFrequency(control, exchanged, cfg)
%CHECKXOVERFREQUENCY Row for LowXoverHz or HighXoverHz.
%   control     "LowXoverHz" or "HighXoverHz"
%   exchanged   from measureExchangedKnobs
if control == "LowXoverHz"
    knobHz = cfg.lowXoverTryHz;
    stage = 1;
    bandName = "low";
    mutedBands = ["MidMute", "HighMute"];
else
    knobHz = cfg.highXoverTryHz;
    stage = 2;
    bandName = "high";
    mutedBands = ["LowMute", "MidMute"];
end

% A sine at the crossover frequency goes through the band next to that
% crossover; the other two bands are muted.
changeDb = zeros(size(knobHz));
for valueIndex = 1:numel(knobHz)
    settings = cfg.noGainChange;
    settings.(control) = knobHz(valueIndex);
    settings.(mutedBands(1)) = true;
    settings.(mutedBands(2)) = true;
    tone = makeSteadyTones(knobHz(valueIndex), cfg.xoverToneLevelDb, cfg);
    changeDb(valueIndex) = outputToneLevelsDb(settings, tone, knobHz(valueIndex), cfg) ...
        - cfg.xoverToneLevelDb;
end
row = describeXoverFrequencyRow(control, knobHz, bandName, changeDb, exchanged, stage, cfg);
end

function row = describeXoverFrequencyRow(control, knobHz, bandName, changeDb, ...
        exchanged, stage, cfg)
%DESCRIBEXOVERFREQUENCYROW Texts and result of the row for LowXoverHz or HighXoverHz.
%   knobHz                values tried, Hz
%   bandName              "low" or "high": the band that was measured alone
%   changeDb              output level minus input level of the tone at each
%                         knob value, dB
%   exchanged             from measureExchangedKnobs
%   stage                 1 for the low crossover, 2 for the high crossover
gapBark = config.internalValues().minXoverGapBark;
valuesTried = listNumbers(knobHz, "%g") + " Hz; exchanged knob values";
measured = [ ...
    sprintf("tone at the knob frequency, %s band alone, no gain change; output " + ...
        "level minus input level: %s dB", bandName, listNumbers(changeDb, "%+.2f")); ...
    sprintf("LowXoverHz = %g and HighXoverHz = %g (exchanged knob values): crossovers " + ...
        "at %s Hz, %.3f Bark apart; tone at the %s crossover, %s band alone: %+.2f dB", ...
        cfg.start.HighXoverHz, cfg.start.LowXoverHz, listNumbers(exchanged.freqHz, "%.0f"), ...
        exchanged.gapBark, bandName, bandName, exchanged.changeDb(stage))];
expected = [ ...
    sprintf("%+.2f dB (+/-%g dB): a band of the Linkwitz-Riley type has half " + ...
        "the input amplitude at its crossover frequency", cfg.crossoverLevelDb, ...
        cfg.exactToleranceDb); ...
    sprintf("%g Bark apart, and %+.2f dB (+/-%g dB) at that crossover: the knobs " + ...
        "push each other instead of crossing", gapBark, exchanged.expectedDb(stage), ...
        cfg.exactToleranceDb)];
isPass = [all(abs(changeDb - cfg.crossoverLevelDb) <= cfg.exactToleranceDb), ...
    abs(exchanged.gapBark - gapBark) <= 1e-9 ...
        && abs(exchanged.changeDb(stage) - exchanged.expectedDb(stage)) <= cfg.exactToleranceDb];
row = makeRow(control, valuesTried, measured, expected, isPass);
end

function rows = checkResonance(cfg)
%CHECKRESONANCE Rows for XoverP1 and XoverP2 (state variable type).
%   Two tones, one at each crossover frequency, go through all bands.
controls = ["XoverP1", "XoverP2"];
toneHz = [cfg.start.LowXoverHz, cfg.start.HighXoverHz];
tones = makeSteadyTones(toneHz, cfg.xoverToneLevelDb, cfg);

settings = cfg.noGainChange;
settings.XoverType = MueXoverType.StateVariable12;
settings.XoverP1 = cfg.resonanceTry(1);
settings.XoverP2 = cfg.resonanceTry(1);
referenceDb = outputToneLevelsDb(settings, tones, toneHz, cfg);

rows = repmat(makeRow("", "", "", "", false), 1, numel(controls));
for stage = 1:numel(controls)
    otherStage = numel(controls) + 1 - stage;
    changed = settings;
    changed.(controls(stage)) = cfg.resonanceTry(2);
    changeDb = outputToneLevelsDb(changed, tones, toneHz, cfg) - referenceDb;
    rows(stage) = describeResonanceRow(controls(stage), toneHz([stage, otherStage]), ...
        changeDb([stage, otherStage]), cfg);
end
end

function row = describeResonanceRow(control, toneHz, changeDb, cfg)
%DESCRIBERESONANCEROW Texts and result of the row for XoverP1 or XoverP2.
%   toneHz     [frequency of the knob's own crossover, frequency of the
%              other crossover], Hz
%   changeDb   level of the tone at each of the two frequencies with the
%              higher resonance minus its level with the lower one, dB

% A second-order resonant filter has an amplitude proportional to its
% resonance (Q) at its own frequency.
expectedDb = 20 * log10(cfg.resonanceTry(2) / cfg.resonanceTry(1));

measured = [ ...
    sprintf("StateVariable12, all bands, no gain change, tone at this crossover " + ...
        "(%g Hz); level with %s = %g minus level with %s = %g: %+.2f dB", toneHz(1), ...
        control, cfg.resonanceTry(2), control, cfg.resonanceTry(1), changeDb(1)); ...
    sprintf("the same for a tone at the other crossover (%g Hz): %+.2f dB", ...
        toneHz(2), changeDb(2))];
expected = [ ...
    sprintf("%+.2f dB (+/-%g dB): the amplitude at the crossover frequency is " + ...
        "proportional to the resonance", expectedDb, cfg.resonanceToleranceDb); ...
    sprintf("0 dB (+/-%g dB)", cfg.unchangedToleranceDb)];
isPass = [abs(changeDb(1) - expectedDb) <= cfg.resonanceToleranceDb, ...
    abs(changeDb(2)) <= cfg.unchangedToleranceDb];
row = makeRow(control, listNumbers(cfg.resonanceTry, "%g") + " (Q)", measured, expected, isPass);
end

%% Group A: saturation, part switches, temperature
function row = checkSaturation(cfg)
%CHECKSATURATION Row for Saturation: peak and distortion of a loud tone, level of a quiet tone.
internal = config.internalValues();
[peakDb, thdPct, quietChangeDb] = measureSaturation(cfg);

measured = [ ...
    sprintf("%g Hz tone with a peak of %+g dBFS, no gain change; peak of the " + ...
        "output: %+.2f dBFS (Off), %+.2f dBFS (On)", cfg.midToneHz, cfg.loudPeakDb, ...
        peakDb(1), peakDb(2)); ...
    sprintf("harmonic distortion of that tone: %.2f %% (Off), %.2f %% (On)", ...
        thdPct(1), thdPct(2)); ...
    sprintf("%g Hz tone with a peak of %g dBFS; level On minus level Off: %+.4f dB", ...
        cfg.midToneHz, cfg.quietPeakDb, quietChangeDb)];
expected = [ ...
    sprintf("Off: %+g dBFS (+/-%g dB), the peak of the input. On: at most %g " + ...
        "dBFS (saturationCeilingDb)", cfg.loudPeakDb, cfg.exactToleranceDb, ...
        internal.saturationCeilingDb); ...
    sprintf("On is higher than Off by at least %g %%", cfg.smallestThdRisePct); ...
    sprintf("0 dB (+/-%g dB): a quiet signal passes without change", ...
        cfg.quietToleranceDb)];
isPass = [abs(peakDb(1) - cfg.loudPeakDb) <= cfg.exactToleranceDb ...
        && peakDb(2) <= internal.saturationCeilingDb, ...
    thdPct(2) - thdPct(1) >= cfg.smallestThdRisePct, ...
    abs(quietChangeDb) <= cfg.quietToleranceDb];
row = makeRow("Saturation", "Off, On", measured, expected, isPass);
end

function [peakDb, thdPct, quietChangeDb] = measureSaturation(cfg)
%MEASURESATURATION A loud and a quiet tone with Saturation off and on.
%   peakDb          peak of the output for the loud tone, dBFS, [off, on]
%   thdPct          harmonic distortion of the loud tone, percent, [off, on]
%   quietChangeDb   output level of the quiet tone with Saturation on minus
%                   its level with Saturation off, dB
%
%   The ratios are 1:1 (no gain change), so the gain loops leave the peak
%   of the loud tone above the level that the saturation approaches.
toneHz = cfg.midToneHz;
loudTone = makeSteadyTones(toneHz, cfg.loudPeakDb - cfg.sinePeakToRmsDb, cfg);
quietTone = makeSteadyTones(toneHz, cfg.quietPeakDb - cfg.sinePeakToRmsDb, cfg);

switchValues = [false true];
peakDb = zeros(size(switchValues));
thdPct = zeros(size(switchValues));
quietDb = zeros(size(switchValues));
for valueIndex = 1:numel(switchValues)
    settings = cfg.noGainChange;
    settings.Saturation = switchValues(valueIndex);
    loudPart = lastPart(processOnce(settings, loudTone, cfg), cfg.measureS, cfg);
    peakDb(valueIndex) = 20 * log10(max(abs(loudPart), [], 'all'));
    thdPct(valueIndex) = measureThdPct(loudPart(:, 1), toneHz, cfg);
    quietDb(valueIndex) = outputToneLevelsDb(settings, quietTone, toneHz, cfg);
end
quietChangeDb = quietDb(2) - quietDb(1);
end

function rows = checkPartSwitches(cfg)
%CHECKPARTSWITCHES Rows for ComponentVariation and LRMismatch.
%   Two MUE objects are two units with their own part deviations. The same
%   three tones go through both, with the same signal in both channels.
toneHz = cfg.bandToneHz;
tones = makeSteadyTones(toneHz, cfg.bandToneLevelDb, cfg);
first = createPlugin(cfg);
pause(cfg.seedPauseS);
second = createPlugin(cfg);

nominalParts = struct('ComponentVariation', false, 'LRMismatch', false);
sameBothChannels = struct('ComponentVariation', true, 'LRMismatch', false);
ownPerChannel = struct('ComponentVariation', true, 'LRMismatch', true);

unitDifferenceOff = largestDifference(processWith(first, nominalParts, tones, cfg), ...
    processWith(second, nominalParts, tones, cfg));
firstOutput = processWith(first, sameBothChannels, tones, cfg);
secondOutput = processWith(second, sameBothChannels, tones, cfg);
firstDb = toneLevelsDb(lastPart(firstOutput, cfg.measureS, cfg), toneHz, cfg);
secondDb = toneLevelsDb(lastPart(secondOutput, cfg.measureS, cfg), toneHz, cfg);
unitDifferenceOnDb = max(abs(firstDb(:, 1) - secondDb(:, 1)));

channelDifferenceOff = largestDifference(firstOutput(:, 1), firstOutput(:, 2));
mismatchOutput = processWith(first, ownPerChannel, tones, cfg);
mismatchDb = toneLevelsDb(lastPart(mismatchOutput, cfg.measureS, cfg), toneHz, cfg);
channelDifferenceOnDb = max(abs(mismatchDb(:, 1) - mismatchDb(:, 2)));

rows = [describePartRow("ComponentVariation", "two MUE objects", ...
            "the outputs of the two objects", unitDifferenceOff, unitDifferenceOnDb, cfg), ...
        describePartRow("LRMismatch", "ComponentVariation on", ...
            "the left and the right output", channelDifferenceOff, channelDifferenceOnDb, cfg)];
end

function row = describePartRow(control, condition, pairName, differenceOff, differenceOnDb, cfg)
%DESCRIBEPARTROW Texts and result of the row for ComponentVariation or LRMismatch.
%   condition        what the two compared outputs have in common, as text
%   pairName         the two outputs that are compared, as text
%   differenceOff    largest sample difference with the switch off, linear amplitude
%   differenceOnDb   largest difference of a tone's level with the switch on, dB
measured = [ ...
    sprintf("Off, %s, three tones, the same signal in both channels; largest " + ...
        "difference between %s: %.2g (full scale is 1)", condition, pairName, differenceOff); ...
    sprintf("On; largest difference between %s in the level of one tone: %.3f dB", ...
        pairName, differenceOnDb)];
expected = [ ...
    sprintf("at most %g (the same output)", cfg.sameOutputTolerance); ...
    sprintf("%g dB to %g dB: measurable, and small as the part tolerances are. " + ...
        "A different number on every call, because each MUE object draws its own " + ...
        "part deviations", cfg.smallestPartDifferenceDb, cfg.largestPartDifferenceDb)];
isPass = [differenceOff <= cfg.sameOutputTolerance, ...
    differenceOnDb >= cfg.smallestPartDifferenceDb ...
        && differenceOnDb <= cfg.largestPartDifferenceDb];
row = makeRow(control, "Off, On", measured, expected, isPass);
end

function row = checkTempComp(cfg)
%CHECKTEMPCOMP Row for TempComp: level of a steady tone over several seconds.
toneHz = cfg.midToneHz;
toneDb = cfg.start.MidThresholdDb + cfg.aboveThresholdDb;
tone = makeTones(toneHz, toneDb, cfg.settleS + cfg.driftS, cfg);
windowSamples = round(cfg.driftWindowS * cfg.fs);

% Index 1: TempComp off (the modeled temperature changes), index 2: on.
switchValues = [false true];
rangeDb = zeros(size(switchValues));
for valueIndex = 1:numel(switchValues)
    settings = cfg.midBandAlone;
    settings.TempComp = switchValues(valueIndex);
    outputSignal = processOnce(settings, tone, cfg);

    % One column per window of driftWindowS; the level of the tone in each.
    observed = lastPart(outputSignal(:, 1), cfg.driftS, cfg);
    windowDb = toneLevelsDb(reshape(observed, windowSamples, []), toneHz, cfg);
    rangeDb(valueIndex) = max(windowDb) - min(windowDb);
end

measured = sprintf("%g Hz tone at %g dBFS, mid band alone, observed for %g s; " + ...
    "highest minus lowest output level, measured every %g s: %.4f dB (Off), " + ...
    "%.4f dB (On)", toneHz, toneDb, cfg.driftS, cfg.driftWindowS, rangeDb(1), rangeDb(2));
expected = sprintf("Off: more than %g dB, because the level changes with the " + ...
    "modeled temperature (a different number on every call). On: less than %g dB", ...
    cfg.driftRangeDb, cfg.steadyRangeDb);
isPass = rangeDb(1) > cfg.driftRangeDb && rangeDb(2) < cfg.steadyRangeDb;
row = makeRow("TempComp", "Off, On", measured, expected, isPass);
end

%% Group B: compressor loop
function row = checkWeighting(cfg)
%CHECKWEIGHTING Row for Weighting: output level of a low and a high tone with both weightings.
toneHz = cfg.weightingToneHz;
tones = makeSteadyTones(toneHz, cfg.weightingToneLevelDb, cfg);
kWeightedDb = outputToneLevelsDb(struct('Weighting', MueWeighting.KWeighted), tones, toneHz, cfg);
flatDb = outputToneLevelsDb(struct('Weighting', MueWeighting.FlatRMS), tones, toneHz, cfg);
changeDb = kWeightedDb - flatDb;

% A detector that reads a tone higher by some dB has the same effect as
% a Threshold that is lower by the same dB. Both tones are below Threshold, where
% the output level changes by (1 - 1/UpwardRatio) dB per dB of Threshold.
% (With Attack shorter than Release the detector reads the 40 Hz tone
% above its mean-square level, a known limit of MUE for tones below about
% 100 Hz. It does so with both weightings, so the difference is not
% affected.)
readingDb = kWeightingReadingDb(toneHz, cfg);
expectedDb = -readingDb * (1 - 1 / cfg.start.UpwardRatio);

measured = sprintf("tones at %s Hz, each at %g dBFS; output level with KWeighted " + ...
    "minus output level with FlatRMS: %s dB", listNumbers(toneHz, "%g"), ...
    cfg.weightingToneLevelDb, listNumbers(changeDb, "%+.2f"));
expected = sprintf("%s dB (+/-%g dB): K-weighting reads the two tones %s dB " + ...
    "relative to flat RMS; at UpwardRatio = %g the output changes by (1 - 1/%g) of " + ...
    "that, in the opposite direction", listNumbers(expectedDb, "%+.2f"), ...
    cfg.loopToleranceDb, listNumbers(readingDb, "%+.1f"), cfg.start.UpwardRatio, ...
    cfg.start.UpwardRatio);
isPass = all(abs(changeDb - expectedDb) <= cfg.loopToleranceDb) ...
    && all(sign(changeDb) == sign(expectedDb));
row = makeRow("Weighting", "KWeighted, FlatRMS", measured, expected, isPass);
end

function readingDb = kWeightingReadingDb(toneHz, cfg)
%KWEIGHTINGREADINGDB K-weighted level of a sine minus its RMS level, in dB.
%   toneHz      frequencies in Hz, [1, numTones]
%   readingDb   [1, numTones]; negative where K-weighting reads lower than flat RMS
internal = config.internalValues();
[b, a] = mue.designKWeighting(cfg.fs);
response = freqz(b(1, :), a(1, :), toneHz, cfg.fs) .* freqz(b(2, :), a(2, :), toneHz, cfg.fs);
readingDb = 20 * log10(abs(response)) + internal.lufsOffsetDb;
end

function row = checkRatio(control, cfg)
%CHECKRATIO Row for UpwardRatio or DownwardRatio: steady output level of one tone.
%   control   "UpwardRatio" or "DownwardRatio"
thresholdDb = cfg.start.MidThresholdDb;
if control == "UpwardRatio"
    ratios = cfg.upwardTry;
    inputDb = thresholdDb - cfg.belowThresholdDb;
    position = sprintf("%g dB below", cfg.belowThresholdDb);
else
    ratios = cfg.downwardTry;
    inputDb = thresholdDb + cfg.aboveThresholdDb;
    position = sprintf("%g dB above", cfg.aboveThresholdDb);
end
tone = makeSteadyTones(cfg.midToneHz, inputDb, cfg);

outputDb = zeros(size(ratios));
for valueIndex = 1:numel(ratios)
    settings = cfg.midBandAlone;
    settings.(control) = ratios(valueIndex);
    outputDb(valueIndex) = outputToneLevelsDb(settings, tone, cfg.midToneHz, cfg);
end
expectedDb = predictLevelDb(inputDb, thresholdDb, ratios);

measured = sprintf("%g Hz tone at %g dBFS (%s MidThresholdDb), mid band alone; output " + ...
    "level: %s dBFS", cfg.midToneHz, inputDb, position, listNumbers(outputDb, "%.2f"));
expected = sprintf("%s dBFS (+/-%g dB): the distance to Threshold at the output is " + ...
    "the distance at the input divided by the ratio (plain formula, without the " + ...
    "knee of the gain law)", listNumbers(expectedDb, "%.2f"), cfg.loopToleranceDb);
isPass = all(abs(outputDb - expectedDb) <= cfg.loopToleranceDb);
row = makeRow(control, listNumbers(ratios, "%g") + " (:1)", measured, expected, isPass);
end

function outputDb = predictLevelDb(inputDb, thresholdDb, ratio)
%PREDICTLEVELDB Steady output level of a band by the plain ratio formula.
%   inputDb    level of the band input, dBFS
%   thresholdDb   Threshold of the band, dB
%   ratio      ratio that applies on the input's side of Threshold (:1), any size
%   outputDb   output level in dBFS: its distance to Threshold is the distance
%              of the input divided by the ratio. The gain element gives at
%              most maxBoostDb of boost and maxCutDb of cut
%              (config.internalValues). The formula has no knee.
internal = config.internalValues();
gainDb = (thresholdDb - inputDb) .* (1 - 1 ./ ratio);
gainDb = min(max(gainDb, -internal.maxCutDb), internal.maxBoostDb);
outputDb = inputDb + gainDb;
end

function row = checkStepTime(control, cfg)
%CHECKSTEPTIME Row for AttackMs or ReleaseMs: time of the level change after a level step.
%   control   "AttackMs" (the level of the tone rises at once) or
%             "ReleaseMs" (it falls at once)
lowDb = cfg.start.MidThresholdDb - cfg.belowThresholdDb;
highDb = cfg.start.MidThresholdDb + cfg.aboveThresholdDb;
if control == "AttackMs"
    knobMs = cfg.attackTryMs;
    blockLevelsDb = [lowDb, highDb];
else
    knobMs = cfg.releaseTryMs;
    blockLevelsDb = [highDb, lowDb];
end

measuredMs = zeros(size(knobMs));
isSettled = false(size(knobMs));
for valueIndex = 1:numel(knobMs)
    [measuredMs(valueIndex), isSettled(valueIndex)] = ...
        measureStepTimeMs(control, knobMs(valueIndex), blockLevelsDb, cfg);
end

allowedMs = knobMs(:) * cfg.timeFactorRange;
measured = sprintf("%g Hz tone whose level changes at once from %g dBFS to %g dBFS, " + ...
    "mid band alone; time until the output level has completed %g %% of its change " + ...
    "in dB: %s ms", cfg.midToneHz, blockLevelsDb(1), blockLevelsDb(2), ...
    100 * cfg.completedFraction, listNumbers(measuredMs, "%.1f"));
if ~all(isSettled)
    measured = measured + " (the level was still changing when the signal ended)";
end
expected = sprintf("%g to %g times the knob value: %s ms. Knob values near or " + ...
    "below the %g ms length of the level window are not tried, because the window " + ...
    "does not resolve such short times", cfg.timeFactorRange(1), cfg.timeFactorRange(2), ...
    join(compose("%g-%g", allowedMs), ", "), cfg.levelWindowMs);
isPass = all(measuredMs(:) >= allowedMs(:, 1) & measuredMs(:) <= allowedMs(:, 2)) ...
    && all(isSettled);
row = makeRow(control, listNumbers(knobMs, "%g") + " ms", measured, expected, isPass);
end

function [timeMs, isSettled] = measureStepTimeMs(control, knobMs, blockLevelsDb, cfg)
%MEASURESTEPTIMEMS Time the output level takes to complete 63 % of its change after a level step.
%   control         "AttackMs" or "ReleaseMs": the knob under test
%   knobMs          value of that knob, ms
%   blockLevelsDb   [level before the step, level after the step], dBFS
%   timeMs          time from the step, in ms
%   isSettled       true when the level had stopped changing at the end of the signal
%
%   The method is that of scripts/plotStepResponse.m: right after the step
%   the gain has not changed yet, so the output level is the settled level
%   before the step plus the input step. The time is counted until the
%   level has completed cfg.completedFraction of the way from there to its
%   level at the end of the signal.

settings = cfg.midBandAlone;
settings.(control) = knobMs;

% Before the step the level rises from silence, which takes the Attack
% time of this measurement; after the step the level change takes the
% time of the knob under test.
if control == "AttackMs"
    attackMs = knobMs;
else
    attackMs = cfg.start.AttackMs;
end
beforeS = max(cfg.shortestStepBlockS, cfg.stepBlockTimeConstants * attackMs * 1e-3);
afterS = max(cfg.shortestStepBlockS, cfg.stepBlockTimeConstants * knobMs * 1e-3);
% A whole number of periods before the step: the tone then continues
% without a jump of its phase, and only its level changes.
beforeS = ceil(beforeS * cfg.midToneHz) / cfg.midToneHz;

inputSignal = [makeTones(cfg.midToneHz, blockLevelsDb(1), beforeS, cfg); ...
               makeTones(cfg.midToneHz, blockLevelsDb(2), afterS, cfg)];
outputSignal = processOnce(settings, inputSignal, cfg);

windowSamples = round(cfg.levelWindowMs * 1e-3 * cfg.fs);
levelDb = measureLevelCurveDb(outputSignal, windowSamples, cfg);
firstAfterStep = round(beforeS * cfg.fs) + 1;
[timeMs, isSettled] = measureCompletionTime(levelDb, firstAfterStep, ...
    diff(blockLevelsDb), windowSamples, cfg);
end

function levelDb = measureLevelCurveDb(signal, windowSamples, cfg)
%MEASURELEVELCURVEDB Short-time RMS level of both channels together, in dB.
%   signal          [numSamples, numChannels], linear amplitude
%   windowSamples   length in samples of the averaging window, which is
%                   centered on each sample
%   levelDb         [numSamples, 1]; 0 dB is an RMS value of 1 (full scale)

% Power of each sample averaged over the channels, then over the window.
meanSquare = movmean(mean(signal.^2, 2), windowSamples);
levelDb = 10 * log10(max(meanSquare, cfg.smallestMeanSquare));
end

function [timeMs, isSettled] = measureCompletionTime(levelDb, firstAfterStep, ...
        inputStepDb, windowSamples, cfg)
%MEASURECOMPLETIONTIME Time the output level takes for a share of its change after a level step.
%   levelDb          output level curve in dB, [numSamples, 1]
%   firstAfterStep   index of the first sample after the step
%   inputStepDb      size of the input level step in dB (positive: step up)
%   windowSamples    length of the RMS window of levelDb, in samples
%   timeMs           time in ms after which the level stays beyond the threshold
%   isSettled        true when the level had stopped changing at the end
halfWindowSamples = ceil(windowSamples / 2);

% Last samples whose RMS window lies fully before the step, and fully
% inside the signal.
lastBeforeStep = firstAfterStep - halfWindowSamples;
lastSample = numel(levelDb) - halfWindowSamples;

% The gain cannot change at once, so right after the step the output
% level is the level before the step plus the input step.
startDb = levelDb(lastBeforeStep) + inputStepDb;
endDb = levelDb(lastSample);
settleCheckSamples = round(cfg.settleCheckMs * 1e-3 * cfg.fs);
isSettled = abs(endDb - levelDb(lastSample - settleCheckSamples)) <= cfg.settledToleranceDb;

% The search starts at the end of the signal and finds the last sample
% that has not yet completed the fraction. This leaves out the first
% milliseconds after the step, where the RMS window still contains samples
% from before the step and the crossover filters still respond to the step.
completed = (levelDb(firstAfterStep:lastSample) - startDb) / (endDb - startDb);
samplesUntilCompleted = find(completed < cfg.completedFraction, 1, 'last');
if isempty(samplesUntilCompleted)
    samplesUntilCompleted = 0;
end
timeMs = samplesUntilCompleted / cfg.fs * 1e3;
end

%% Groups B and C: the three controls of each band
function rows = checkBandControls(kind, cfg)
%CHECKBANDCONTROLS Three rows (low, mid, high band) for Threshold, Gain or Mute.
%   kind   "ThresholdDb", "GainDb" or "Mute": the end of the three property names
%
%   Three tones, one inside each band, go through the plug-in together.
%   One control of one band changes; the level of that band's tone must
%   change as the control says, and the other two tones must keep their level.
bandNames = ["Low", "Mid", "High"];
toneHz = cfg.bandToneHz;
tones = makeSteadyTones(toneHz, cfg.bandToneLevelDb, cfg);
referenceDb = outputToneLevelsDb(struct(), tones, toneHz, cfg);

rows = repmat(makeRow("", "", "", "", false), 1, numel(bandNames));
for band = 1:numel(bandNames)
    control = bandNames(band) + kind;
    switch kind
        case "ThresholdDb"
            newValue = cfg.start.(control) + cfg.thresholdStepDb;
        case "GainDb"
            newValue = cfg.start.(control) + cfg.gainStepDb;
        otherwise
            newValue = true;
    end
    settings = struct();
    settings.(control) = newValue;
    changeDb = outputToneLevelsDb(settings, tones, toneHz, cfg) - referenceDb;
    ownChangeDb = changeDb(band);
    otherChangeDb = max(abs(changeDb((1:numel(bandNames)) ~= band)));
    rows(band) = describeBandRow(kind, control, toneHz(band), ownChangeDb, otherChangeDb, cfg);
end
end

function row = describeBandRow(kind, control, toneHz, ownChangeDb, otherChangeDb, cfg)
%DESCRIBEBANDROW Texts and result of one row for a band's Threshold, Gain or Mute.
%   kind            "ThresholdDb", "GainDb" or "Mute"
%   control         property name, for example "LowThresholdDb"
%   toneHz          frequency of the tone inside this band, Hz
%   ownChangeDb     change of that tone's output level, dB
%   otherChangeDb   largest change of the other two tones' output levels, dB
switch kind
    case "ThresholdDb"
        % The three tones are below Threshold, where the output level changes
        % by (1 - 1/UpwardRatio) dB per dB of Threshold.
        expectedDb = cfg.thresholdStepDb * (1 - 1 / cfg.start.UpwardRatio);
        valuesTried = sprintf("%g, %g dB", cfg.start.(control), ...
            cfg.start.(control) + cfg.thresholdStepDb);
        expectedOwn = sprintf("%+.2f dB (+/-%g dB): the change of Threshold times " + ...
            "(1 - 1/UpwardRatio)", expectedDb, cfg.loopToleranceDb);
        isOwnPass = abs(ownChangeDb - expectedDb) <= cfg.loopToleranceDb;
    case "GainDb"
        valuesTried = sprintf("%g, %g dB", cfg.start.(control), ...
            cfg.start.(control) + cfg.gainStepDb);
        expectedOwn = sprintf("%+.2f dB (+/-%g dB)", cfg.gainStepDb, cfg.exactToleranceDb);
        isOwnPass = abs(ownChangeDb - cfg.gainStepDb) <= cfg.exactToleranceDb;
    otherwise
        valuesTried = "Off, On";
        expectedOwn = sprintf("%g dB or lower. The tone is not removed completely: " + ...
            "the crossover sends a part of it to the next band", -cfg.smallestMuteDropDb);
        isOwnPass = ownChangeDb <= -cfg.smallestMuteDropDb;
end
measured = [ ...
    sprintf("three tones at %g dBFS, one inside each band; change of the output " + ...
        "level of this band's tone (%g Hz): %+.2f dB", cfg.bandToneLevelDb, toneHz, ...
        ownChangeDb); ...
    sprintf("largest change of the other two tones: %.2f dB", otherChangeDb)];
expected = [expectedOwn; sprintf("at most %g dB", cfg.unchangedToleranceDb)];
row = makeRow(control, valuesTried, measured, expected, ...
    [isOwnPass, otherChangeDb <= cfg.unchangedToleranceDb]);
end

%% Group C: floor, auto gain, output gain
function row = checkFloor(cfg)
%CHECKFLOOR Row for FloorDb: steady output level of a quiet tone with Floor below and above it.
internal = config.internalValues();
toneHz = cfg.midToneHz;
inputDb = cfg.floorToneLevelDb;
tone = makeSteadyTones(toneHz, inputDb, cfg);

floorDb = cfg.floorTryDb;
outputDb = zeros(size(floorDb));
for valueIndex = 1:numel(floorDb)
    settings = struct('FloorDb', floorDb(valueIndex));
    outputDb(valueIndex) = outputToneLevelsDb(settings, tone, toneHz, cfg);
end

% Floor below the tone: the loop raises the tone as far as UpwardRatio
% asks, limited by the largest boost. Floor above the tone: no boost, and
% the tone is lowered.
isBelowTone = floorDb < inputDb;
raisedDb = predictLevelDb(inputDb, cfg.start.MidThresholdDb, cfg.start.UpwardRatio);

measured = sprintf("%g Hz tone at %g dBFS; output level: %s dBFS", toneHz, inputDb, ...
    listNumbers(outputDb, "%.2f"));
expected = sprintf("FloorDb below the tone (%s dB): %.2f dBFS (+/-%g dB), the tone " + ...
    "raised by the largest boost of %g dB. FloorDb above the tone (%s dB): lower " + ...
    "than the %g dBFS of the input", listNumbers(floorDb(isBelowTone), "%g"), raisedDb, ...
    cfg.loopToleranceDb, internal.maxBoostDb, listNumbers(floorDb(~isBelowTone), "%g"), ...
    inputDb);
isPass = all(abs(outputDb(isBelowTone) - raisedDb) <= cfg.loopToleranceDb) ...
    && all(outputDb(~isBelowTone) < inputDb);
row = makeRow("FloorDb", listNumbers(floorDb, "%g") + " dB", measured, expected, isPass);
end

function row = checkAutoGain(cfg)
%CHECKAUTOGAIN Row for AutoGain: loudness of the output against loudness of the input.
noise = makeNoise(cfg);
inputLoudness = integratedLoudness(lastPart(noise, cfg.loudnessS, cfg), cfg.fs);

% Index 1: AutoGain off, index 2: on. integratedLoudness (Audio Toolbox)
% is the K-weighted loudness of ITU-R BS.1770 in LUFS; the difference of
% two loudness values is in dB.
switchValues = [false true];
differenceDb = zeros(size(switchValues));
for valueIndex = 1:numel(switchValues)
    outputSignal = processOnce(struct('AutoGain', switchValues(valueIndex)), noise, cfg);
    differenceDb(valueIndex) = ...
        integratedLoudness(lastPart(outputSignal, cfg.loudnessS, cfg), cfg.fs) - inputLoudness;
end

measured = sprintf("pink noise at %g dBFS, last %g s of %g s; loudness of the " + ...
    "output minus loudness of the input (ITU-R BS.1770): %+.2f dB (Off), %+.2f dB (On)", ...
    cfg.noiseLevelDb, cfg.loudnessS, cfg.autoGainSettleS + cfg.loudnessS, ...
    differenceDb(1), differenceDb(2));
expected = sprintf("On: 0 dB (+/-%g dB). Off: more than %g dB away from 0 dB, " + ...
    "because the compressor changes the loudness", cfg.autoGainToleranceDb, ...
    cfg.autoGainOffDb);
isPass = abs(differenceDb(2)) <= cfg.autoGainToleranceDb ...
    && abs(differenceDb(1)) > cfg.autoGainOffDb;
row = makeRow("AutoGain", "Off, On", measured, expected, isPass);
end

function row = checkOutputGain(cfg)
%CHECKOUTPUTGAIN Row for OutputGainDb: RMS level of the whole output.
tones = makeSteadyTones(cfg.bandToneHz, cfg.bandToneLevelDb, cfg);
gainDb = cfg.outputGainTryDb;
outputDb = zeros(size(gainDb));
for valueIndex = 1:numel(gainDb)
    outputSignal = processOnce(struct('OutputGainDb', gainDb(valueIndex)), tones, cfg);
    outputDb(valueIndex) = 10 * log10(mean(lastPart(outputSignal, cfg.measureS, cfg).^2, 'all'));
end

% Level against the level at the starting value of the knob.
isStart = gainDb == cfg.start.OutputGainDb;
changeDb = outputDb(~isStart) - outputDb(isStart);
expectedDb = gainDb(~isStart) - cfg.start.OutputGainDb;

measured = sprintf("three tones at %g dBFS; RMS level of the output minus its RMS " + ...
    "level at OutputGainDb = %g: %s dB", cfg.bandToneLevelDb, cfg.start.OutputGainDb, ...
    listNumbers(changeDb, "%+.2f"));
expected = sprintf("%s dB (+/-%g dB)", listNumbers(expectedDb, "%+.2f"), ...
    cfg.exactToleranceDb);
isPass = all(abs(changeDb - expectedDb) <= cfg.exactToleranceDb);
row = makeRow("OutputGainDb", listNumbers(gainDb, "%g") + " dB", measured, expected, isPass);
end

%% Plug-in objects and processing
function plugin = createPlugin(cfg)
%CREATEPLUGIN New MUE object with the starting settings, at the sample rate of the measurements.
plugin = MUE;
applySettings(plugin, cfg.start);
setSampleRate(plugin, cfg.fs);
end

function applySettings(plugin, settings)
%APPLYSETTINGS Sets the controls named by the fields of settings.
%   plugin     MUE object (a handle, so the caller's object changes)
%   settings   struct; each field name is a MUE property name and each
%              value has the class of that property
names = fieldnames(settings);
for nameIndex = 1:numel(names)
    plugin.(names{nameIndex}) = settings.(names{nameIndex});
end
end

function outputSignal = processWith(plugin, settings, inputSignal, cfg)
%PROCESSWITH Sets controls, clears the plug-in's memory and processes a signal frame by frame.
%   plugin                      MUE object
%   settings                    controls to set first (struct, see applySettings)
%   inputSignal, outputSignal   [numSamples, 2], linear amplitude
applySettings(plugin, settings);
reset(plugin);      % as a host does before playback starts
numSamples = size(inputSignal, 1);
outputSignal = zeros(size(inputSignal));
for firstSample = 1:cfg.frameSamples:numSamples
    frame = firstSample:min(firstSample + cfg.frameSamples - 1, numSamples);
    outputSignal(frame, :) = process(plugin, inputSignal(frame, :));
end
end

function outputSignal = processOnce(settings, inputSignal, cfg)
%PROCESSONCE Processes a signal with a new MUE object: starting settings plus the given changes.
outputSignal = processWith(createPlugin(cfg), settings, inputSignal, cfg);
end

function levelDb = outputToneLevelsDb(settings, inputSignal, toneHz, cfg)
%OUTPUTTONELEVELSDB Steady level of each tone at the output of a new MUE object, left channel.
%   settings      changes to the starting settings (struct)
%   inputSignal   [numSamples, 2]; the same signal in both channels
%   toneHz        frequencies of the tones to measure, Hz, [1, numTones]
%   levelDb       [1, numTones], dBFS, measured over the last cfg.measureS seconds
outputSignal = processOnce(settings, inputSignal, cfg);
levelsDb = toneLevelsDb(lastPart(outputSignal, cfg.measureS, cfg), toneHz, cfg);
levelDb = levelsDb(:, 1)';
end

%% Test signals
function signal = makeTones(toneHz, levelDb, durationS, cfg)
%MAKETONES Sum of sines, the same in the left and the right channel.
%   toneHz      frequencies in Hz, [1, numTones]
%   levelDb     RMS level of each tone in dBFS (one value for all tones, or
%               [1, numTones])
%   durationS   duration in s
%   signal      [numSamples, 2], linear amplitude
timeS = (0:round(durationS * cfg.fs) - 1)' / cfg.fs;
% A sine with an RMS value of 1 (0 dBFS) has a peak value of sqrt(2).
peakAmplitude = sqrt(2) * 10.^(levelDb / 20) .* ones(size(toneHz));
mono = sin(2 * pi * timeS * toneHz) * peakAmplitude';
signal = [mono, mono];
end

function signal = makeSteadyTones(toneHz, levelDb, cfg)
%MAKESTEADYTONES makeTones with the duration of a steady-level measurement.
signal = makeTones(toneHz, levelDb, cfg.settleS + cfg.measureS, cfg);
end

function noise = makeNoise(cfg)
%MAKENOISE Pink noise, independent in the two channels, the same samples on every call.
%   noise   [numSamples, 2], RMS level cfg.noiseLevelDb in dBFS
numSamples = round((cfg.autoGainSettleS + cfg.loudnessS) * cfg.fs);
% The noise source has its own random generator with a fixed seed, so
% MATLAB's global random state is not changed.
source = dsp.ColoredNoise('Color', 'pink', 'SamplesPerFrame', numSamples, ...
    'NumChannels', 2, 'RandomStream', 'mt19937ar with seed', 'Seed', cfg.noiseSeed);
noise = source();
noise = noise * 10^(cfg.noiseLevelDb / 20) / sqrt(mean(noise.^2, 'all'));
end

%% Measurements on a signal
function part = lastPart(signal, durationS, cfg)
%LASTPART The last durationS seconds of a signal ([numSamples, numChannels]).
part = signal(end - round(durationS * cfg.fs) + 1:end, :);
end

function levelDb = toneLevelsDb(part, toneHz, cfg)
%TONELEVELSDB RMS level of single tones in a signal that contains whole periods of each.
%   part      [numSamples, numColumns], linear amplitude
%   toneHz    frequencies in Hz, [1, numTones]; numSamples must contain a
%             whole number of periods of every tone that is in the signal
%   levelDb   [numTones, numColumns], dBFS
numSamples = size(part, 1);
timeS = (0:numSamples - 1)' / cfg.fs;
% The correlation with a complex exponential at a tone's frequency gives
% the amplitude of that tone alone: over a whole number of periods, tones
% at the other frequencies and all harmonics average to zero.
amplitude = abs(exp(-2i * pi * timeS * toneHz).' * part) * 2 / numSamples;
levelDb = 20 * log10(amplitude / sqrt(2) + cfg.smallestAmplitude);
end

function thdPct = measureThdPct(part, toneHz, cfg)
%MEASURETHDPCT Total harmonic distortion of a tone in percent.
%   part     [numSamples, 1], whole periods of the tone
%   toneHz   frequency of the tone, Hz
%   thdPct   RMS sum of the harmonics below half the sample rate, divided
%            by the amplitude of the tone, times 100
harmonicHz = toneHz * (2:floor((cfg.fs / 2 - 1) / toneHz));
amplitude = 10.^(toneLevelsDb(part, [toneHz, harmonicHz], cfg) / 20);
thdPct = 100 * sqrt(sum(amplitude(2:end).^2)) / amplitude(1);
end

function difference = largestDifference(firstSignal, secondSignal)
%LARGESTDIFFERENCE Largest difference between the samples of two signals, linear amplitude.
difference = max(abs(firstSignal - secondSignal), [], 'all');
end

%% Table
function row = makeRow(control, valuesTried, measured, expected, isPass)
%MAKEROW One table row.
%   control       name of the control (property name of MUE)
%   valuesTried   the values of the control that were tried, as text
%   measured      one text per measured quantity, [numQuantities, 1]
%   expected      the expectation for each measured quantity, same size
%   isPass        true or false per quantity, same number of elements; the
%                 row is PASS when all are true
row.control = string(control);
row.valuesTried = string(valuesTried);
row.measured = string(measured(:));
row.expected = string(expected(:));
row.isQuantityPass = logical(isPass(:))';
row.isPass = all(isPass);
if numel(row.expected) ~= numel(row.measured) || numel(isPass) ~= numel(row.measured)
    error('checkControls:rowSize', ['The row of %s needs one expectation and one ' ...
        'result for each measured quantity.'], row.control);
end
end

function lines = describeSettings(cfg)
%DESCRIBESETTINGS Text lines above the table: host settings, starting settings, conventions.
tableWidth = sum(cfg.columnWidths) + strlength("Result") ...
    + numel(cfg.columnWidths) * strlength(cfg.columnGap);
indent = "  ";
% One piece per setting, so that the name and the value of a setting stay
% on the same line.
settingTexts = describeChanges(cfg.start) + ",";
settingTexts(end) = replace(settingTexts(end), ",", ".");
settingLines = fillLines(settingTexts, tableWidth - strlength(indent));
lines = [ ...
    sprintf("MUE control check (scripts/checkControls.m), %s", ...
        string(datetime('now'), 'yyyy-MM-dd HH:mm')); ...
    sprintf("Host: sample rate %g Hz, %d samples per call of process, stereo.", ...
        cfg.fs, cfg.frameSamples); ...
    "Starting settings of every measurement (a row changes only the controls " + ...
        "that it names):"; ...
    indent + settingLines; ...
    indent + "Of these, the following differ from the defaults that MUE.m has now: " ...
        + listChangedDefaults(cfg.start) + "."; ...
    "Levels are RMS levels in dB re full scale (dBFS); a sine with a peak value " + ...
        "of 1 has -3.01 dBFS."; ...
    sprintf("A steady level is measured over the last %g s of a %g s signal, unless " + ...
        "the row states another duration.", cfg.measureS, cfg.settleS + cfg.measureS); ...
    sprintf("""No gain change"" means %s.", join(describeChanges(cfg.noGainChange), ", ")); ...
    sprintf("""Mid band alone"" means %s.", join(describeChanges(cfg.midBandAlone), ", ")); ...
    "PASS: every measured quantity of the row is inside its expected range. " + ...
        "CHECK: at least one is outside; a number after CHECK names the quantity."; ...
    ""];
end

function text = listChangedDefaults(settings)
%LISTCHANGEDDEFAULTS Names of the settings whose value differs from the default of a new MUE object.
%   settings   struct; field names are MUE property names
%   text       the names, separated by commas, or "none"
defaults = MUE;
names = string(fieldnames(settings));
isChanged = false(size(names));
for nameIndex = 1:numel(names)
    isChanged(nameIndex) = ~isequal(settings.(names(nameIndex)), defaults.(names(nameIndex)));
end
if any(isChanged)
    text = join(names(isChanged), ", ");
else
    text = "none";
end
end

function texts = describeChanges(settings)
%DESCRIBECHANGES The fields of a settings struct as texts of the form "Name = value".
%   settings   struct; field names are MUE property names
%   texts      string column, one element per field. A switch is written
%              as Off or On, as the plug-in window shows it.
names = string(fieldnames(settings));
texts = strings(numel(names), 1);
for nameIndex = 1:numel(names)
    value = settings.(names(nameIndex));
    if islogical(value)
        switchNames = ["Off", "On"];
        valueText = switchNames(value + 1);
    else
        valueText = string(value);
    end
    texts(nameIndex) = names(nameIndex) + " = " + valueText;
end
end

function lines = describeSummary(isPass, runTimeS)
%DESCRIBESUMMARY Text lines below the table: numbers of PASS and CHECK rows, run time.
lines = [ ...
    sprintf("PASS rows: %d of %d. CHECK rows: %d.", nnz(isPass), numel(isPass), nnz(~isPass)); ...
    sprintf("Run time: %.0f s.", runTimeS)];
end

function lines = formatGroup(groupTitle, rows, cfg)
%FORMATGROUP Text lines of one group: title, column titles, then the lines of each row.
%   rows    struct array from makeRow
%   lines   string column
resultTitle = "Result";
titles = makeRow("Control", "Values tried", "Measured", "Expected", true);
ruleWidths = [cfg.columnWidths, strlength(resultTitle)];
ruleLine = join(arrayfun(@(width) string(repmat('-', 1, width)), ruleWidths), cfg.columnGap);

rowLines = cell(numel(rows), 1);
for rowIndex = 1:numel(rows)
    isQuantityPass = rows(rowIndex).isQuantityPass;
    if all(isQuantityPass)
        result = "PASS";
    elseif isscalar(isQuantityPass)
        result = "CHECK";
    else
        % The numbers of the quantities that are outside their range.
        result = "CHECK " + join("(" + find(~isQuantityPass) + ")", " ");
    end
    % An empty line after each row separates it from the next row.
    rowLines{rowIndex} = [formatRow(rows(rowIndex), result, cfg); ""];
end
lines = [groupTitle; formatRow(titles, resultTitle, cfg); ruleLine; vertcat(rowLines{:})];
end

function lines = formatRow(row, result, cfg)
%FORMATROW Text lines of one table row; a long cell text continues on the next line.
%   row      struct from makeRow
%   result   text of the last column ("PASS", "CHECK" or the column title)
%   lines    string column. Each measured quantity starts on the same line
%            as its expectation.
widths = cfg.columnWidths;
numQuantities = numel(row.measured);
measuredParts = cell(numQuantities, 1);
expectedParts = cell(numQuantities, 1);
for quantityIndex = 1:numQuantities
    % A number in front shows which expectation belongs to which quantity.
    if numQuantities > 1
        number = sprintf("(%d) ", quantityIndex);
    else
        number = "";
    end
    measuredPart = wrapText(number + row.measured(quantityIndex), widths(3));
    expectedPart = wrapText(number + row.expected(quantityIndex), widths(4));
    numPartLines = max(numel(measuredPart), numel(expectedPart));
    measuredParts{quantityIndex} = extendLines(measuredPart, numPartLines);
    expectedParts{quantityIndex} = extendLines(expectedPart, numPartLines);
end
measuredLines = vertcat(measuredParts{:});
expectedLines = vertcat(expectedParts{:});
controlLines = wrapText(row.control, widths(1));
valueLines = wrapText(row.valuesTried, widths(2));

numLines = max([numel(measuredLines), numel(controlLines), numel(valueLines)]);
columns = [pad(extendLines(controlLines, numLines), widths(1)), ...
           pad(extendLines(valueLines, numLines), widths(2)), ...
           pad(extendLines(measuredLines, numLines), widths(3)), ...
           pad(extendLines(expectedLines, numLines), widths(4)), ...
           extendLines(result, numLines)];
lines = strip(join(columns, cfg.columnGap, 2), 'right');
end

function lines = extendLines(lines, numLines)
%EXTENDLINES Adds empty lines to a string column until it has numLines elements.
lines = [lines; strings(numLines - numel(lines), 1)];
end

function lines = wrapText(text, width)
%WRAPTEXT Cuts a text at its spaces into lines of at most width characters.
%   text    string scalar
%   width   largest number of characters per line
%   lines   string column. These stay on one line when they fit: a number
%           and the word after it (its unit), a list of numbers with
%           commas, and a setting written as "Name = value".
words = split(text);

% A number as the table prints it: 12, -6.02, +/-0.1, (20, 1e-12 or the
% range 2.5-10.
digits = digitsPattern + optionalPattern("." + digitsPattern);
number = optionalPattern("(") + optionalPattern("+/-") + optionalPattern("+" | "-") ...
    + digits + optionalPattern("e-" + digitsPattern) + optionalPattern("-" + digits);

% A word joins the word before it when that word is a number (with or
% without a comma after it) or an equals sign, and when the word itself is
% an equals sign.
previousWords = [""; words(1:end - 1)];
joinsPrevious = matches(previousWords, number) | matches(previousWords, number + ",") ...
    | previousWords == "=" | words == "=";
joinsPrevious(1) = false;
pieceOfWord = cumsum(~joinsPrevious);
pieces = strings(pieceOfWord(end), 1);
for wordIndex = 1:numel(words)
    piece = pieceOfWord(wordIndex);
    pieces(piece) = strip(pieces(piece) + " " + words(wordIndex));
end

% Joined words that are longer than a line are cut at every space instead.
if any(strlength(pieces) > width)
    pieces = words;
end
lines = fillLines(pieces, width);
end

function lines = fillLines(pieces, width)
%FILLLINES Joins text pieces with single spaces into lines of at most width characters.
%   pieces   string column; a line ends only between two pieces
%   width    largest number of characters per line (a single piece that is
%            longer stays whole)
%   lines    string column
lines = strings(numel(pieces), 1);
numLines = 1;
for pieceIndex = 1:numel(pieces)
    extended = strip(lines(numLines) + " " + pieces(pieceIndex));
    if strlength(extended) <= width || lines(numLines) == ""
        lines(numLines) = extended;
    else
        numLines = numLines + 1;
        lines(numLines) = pieces(pieceIndex);
    end
end
lines = lines(1:numLines);
end

function text = listNumbers(values, format)
%LISTNUMBERS Numbers as one text, separated by commas.
%   values   numeric array
%   format   format of one number for compose, for example "%.1f"
text = join(compose(format, values(:)), ", ");
end
