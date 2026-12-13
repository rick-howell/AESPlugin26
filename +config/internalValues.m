function v = internalValues()
%INTERNALVALUES Fixed settings of MUE that are not user controls.
%   v = config.internalValues() returns a struct. Every value here is a
%   design decision of the team, kept in one place so that a later knob or
%   model can replace it. User controls (defaults and ranges) are defined
%   in MUE.m, not here.
%
%   Output:
%     v   struct with the fields listed below (units in each comment)
%
%   See also config.componentSpread, mue.processFrame.

% --- Size of the processor -------------------------------------------------
v.numBands    = 3;      % bands; EXTENSION POINT F36: 4 or 5 bands
v.numChannels = 2;      % stereo in, stereo out

% --- Gain law (mue.computeGainDb, mue.makeLoopParams) ----------------------
v.depthPct     = 100;   % percent; scales every band's gain change.
                        % EXTENSION POINT F44: Depth knob, -200 to +200 %.
v.useFeedback  = true;  % true: detector reads the gain element's output.
                        % false: detector reads the band input (feedforward),
                        % kept for tests and comparison plots.
v.kneeWidthDb  = 6;     % dB; width of input level over which the corner at Threshold
                        % is smoothed (mue.makeGainLaw), and width of the
                        % smoothed corners at the largest boost and cut
v.maxBoostDb   = 15;    % dB; largest upward gain the gain element can give.
                        % It is also about how far a note start jumps out
                        % after a quiet passage: the boost is still in place
                        % when the note arrives. 18 dB sounded too poppy on a
                        % drum bus (Sahan, December 13); 12 dB took away too
                        % much punch once Auto Gain and the last saturation
                        % worked correctly; 15 dB was chosen by listening.
v.maxCutDb     = 36;    % dB; largest downward gain reduction

% --- Detector (mue.runGainLoop) --------------------------------------------
v.compensateLoopTimes = true;  % true: Attack and Release knobs give the
                               % closed-loop times. false: times shorten as
                               % the ratio rises, as in analog feedback units.
v.maxSmoothingCoeff   = 0.5;   % upper limit of the one-pole coefficient per
                               % sample; keeps the feedback loop stable
v.maxMeanSquareTimeMs    = 5;     % ms; longest time constant of the short
                                  % mean-square average before the dB smoothing
v.meanSquareTimeFraction = 0.25;  % the mean-square time constant is this
                                  % fraction of the shorter of Attack and
                                  % Release, so the level measurement is
                                  % always faster than the loop it feeds
v.lufsOffsetDb        = -0.691; % dB; offset of the K-weighted level (ITU-R BS.1770)
v.stereoLinkPct       = 100;   % percent; 100: both channels detect the same
                               % (mean) power, so the stereo image stays in
                               % place. EXTENSION POINT F24: Stereo link knob.

% --- Floor (mue.computeFloor) ----------------------------------------------
v.floorExpansionRatio = 2;   % :1 downward expansion below Floor
v.floorKneeDb         = 6;   % dB; width of the transition around Floor
v.maxFloorCutDb       = 40;  % dB; largest cut the floor can apply
v.floorAttackMs       = 2;   % ms; how fast the floor detector follows a rising input
v.floorReleaseMs      = 80;  % ms; how fast it follows a falling input
v.slopeSmoothingMs    = 50;  % ms; smoothing of the level slope (dB per second)
v.tailClassifierOn      = true;     % F25: on, because the weights below reached 90.1 % test
                                    % accuracy in scripts/trainTailClassifier.m ("always
                                    % tail", the Floor with the classifier off: 50.0 %) and
                                    % pass the two classifier tests in tests/computeFloorTest.m
v.tailClassifierWeights = [2.022 0.04607 -0.08627];  % [bias, per dB below Floor, per dB/s
                                    % of slope], fitted by scripts/trainTailClassifier.m on
                                    % synthesized notes, hiss and reverberation. The Floor
                                    % holds back only while the level rises clearly.

% --- Saturation (mue.saturate) ---------------------------------------------
v.saturationCeilingDb = 0;   % dBFS; level the saturation approaches

% --- Auto gain (mue.applyAutoGain) -----------------------------------------
v.autoGainTimeS  = 1.0;   % s; averaging time of the two loudness measurements
v.maxAutoGainDb  = 24;    % dB; largest loudness correction in either direction

% --- Crossover (mue.designCrossover) ---------------------------------------
v.minXoverHz           = 10;    % Hz; lowest crossover frequency used by the DSP
v.maxXoverFractionOfFs = 0.45;  % highest crossover frequency as a fraction of fs
v.minXoverGapBark      = 1;     % Bark; least distance between two crossovers
                                % (one critical band, mue.spaceCrossovers)

% --- Panel in MATLAB (mueview.openPanel) ----------------------------
v.displayBufferSamples = 8192;  % samples; length of the input kept for the
                                % spectrum of the panel. 8192 samples give
                                % bins 5.4 Hz apart at 44.1 kHz, enough to
                                % draw the spectrum down to 20 Hz.

% --- Temperature drift (mue.stepDrift) -------------------------------------
v.driftTimeConstantS  = 30;    % s; how slowly the temperature offset changes
v.driftStdC           = 3;     % degC; standard deviation of the temperature offset
v.nominalTempK        = 300;   % K; temperature at which all parts are nominal
v.thresholdTempcoDbPerC  = 0.05;  % dB per degC; shift of Threshold with temperature
end
