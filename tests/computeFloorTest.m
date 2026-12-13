classdef computeFloorTest < matlab.unittest.TestCase
%COMPUTEFLOORTEST Tests of the floor (mue.computeFloor, mue.classifyTail).

    properties (Constant)
        Fs = 48000
    end

    methods (Static)
        function p = exampleParams()
            % Floor at -60 dB with the internal default values.
            controls.floorDb = -60;
            controls.mlFloorOn = true;
            p = mue.makeFloorParams(controls, computeFloorTest.Fs);
        end

        function p = trainedParams()
            % exampleParams with the classifier switched on and the trained
            % weights that config.internalValues stores (fitted by
            % scripts/trainTailClassifier.m).
            p = computeFloorTest.exampleParams();
            p.classifierOn = true;
            p.classifierWeights = config.internalValues().tailClassifierWeights;
        end

        function x = tone(levelDbRms, seconds)
            % 1 kHz sine at the given RMS level in dBFS.
            t = (0:round(seconds * computeFloorTest.Fs) - 1)' / computeFloorTest.Fs;
            x = sqrt(2) * 10^(levelDbRms / 20) * sin(2*pi*1000*t);
        end
    end

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; +mue, +config and MUE.m
            % are one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function boostIsAllowedAboveTheFloor(testCase)
            % 30 dB above Floor: the boost is untouched and nothing is cut.
            [boostScale, floorCutDb] = mue.computeFloor( ...
                computeFloorTest.tone(-30, 0.5), [0; -120; 0], computeFloorTest.exampleParams());
            testCase.verifyEqual(boostScale(end), 1, 'AbsTol', 1e-9);
            testCase.verifyEqual(floorCutDb(end), 0, 'AbsTol', 1e-9);
        end

        function boostIsRemovedAndLevelIsCutBelowTheFloor(testCase)
            % 20 dB below Floor: no boost, and a cut close to (ratio-1)*20 dB.
            % The floor detector rises fast and falls slowly, so on a sine it
            % reads up to 3 dB above the RMS level; the cut is therefore
            % between (ratio-1)*17 and (ratio-1)*20 dB.
            p = computeFloorTest.exampleParams();
            p.classifierOn = false;     % plain threshold rule; with the classifier on
                                        % a steady tone keeps part of its boost
            [boostScale, floorCutDb] = mue.computeFloor( ...
                computeFloorTest.tone(-80, 1.0), [0; -120; 0], p);
            testCase.verifyEqual(boostScale(end), 0, 'AbsTol', 1e-9);
            testCase.verifyLessThanOrEqual(floorCutDb(end), -(p.expansionRatio - 1) * 17);
            testCase.verifyGreaterThanOrEqual(floorCutDb(end), -(p.expansionRatio - 1) * 20 - 0.1);
        end

        function cutNeverExceedsItsLimit(testCase)
            % Silence must not be cut by more than maxCutDb.
            p = computeFloorTest.exampleParams();
            p.classifierOn = false;     % plain threshold rule: without the limit the
                                        % cut of silence would be (ratio-1)*60 dB
            [~, floorCutDb] = mue.computeFloor(zeros(4800, 1), [0; -120; 0], p);
            testCase.verifyGreaterThanOrEqual(min(floorCutDb), -p.maxCutDb - 1e-9);
        end

        function slopeIsNegativeWhileASoundDecays(testCase)
            % The second feature must report a falling level as a negative slope.
            fs = computeFloorTest.Fs;
            t = (0:fs-1)' / fs;
            decaying = computeFloorTest.tone(-20, 1.0) .* 10.^(-60 * t / 20);   % -60 dB per second
            [~, ~, ~, features] = mue.computeFloor(decaying, [0; -120; 0], computeFloorTest.exampleParams());
            testCase.verifyLessThan(features(end, 2), -20);
        end

        function outputDoesNotDependOnFrameSize(testCase)
            % One long call and many short calls must give the same samples.
            p = computeFloorTest.exampleParams();
            x = 0.01 * randn(2048, 1);
            [wholeScale, wholeCut] = mue.computeFloor(x, [0; -120; 0], p);
            state = [0; -120; 0];
            pieceScale = zeros(size(x));
            pieceCut = zeros(size(x));
            for first = 1:64:numel(x)
                rows = first:(first + 63);
                [pieceScale(rows), pieceCut(rows), state] = mue.computeFloor(x(rows), state, p);
            end
            testCase.verifyEqual(pieceScale, wholeScale, 'AbsTol', 1e-12);
            testCase.verifyEqual(pieceCut, wholeCut, 'AbsTol', 1e-12);
        end

        function classifierOffReturnsOne(testCase)
            % While the classifier is off the floor is a plain threshold rule.
            probability = mue.classifyTail([10; -5], [-30; 20], false, [0 0 0]);
            testCase.verifyEqual(probability, [1; 1]);
        end

        function classifierOnIsALogisticFunctionOfItsInputs(testCase)
            % With weights [0, 0, -0.1] a slope of -30 dB/s gives 1/(1+exp(-3)).
            probability = mue.classifyTail(0, -30, true, [0 0 -0.1]);
            testCase.verifyEqual(probability, 1 / (1 + exp(-3)), 'AbsTol', 1e-12);
        end

        function classifierOnSparesAFadingInToneButNotADecayingTone(testCase)
            % The purpose of the classifier (F25). Two 1 kHz tones end at the
            % same level, -70 dB RMS, 10 dB below Floor: one fades in at
            % +30 dB per second (a note that starts), the other decays at
            % -30 dB per second (a tail). With the classifier on and the
            % trained weights, the tone that fades in must keep clearly
            % more of its boost: a boostScale larger by more than 0.3 of
            % the range 0..1. With the plain threshold rule both tones get
            % boostScale 0.
            p = computeFloorTest.trainedParams();
            fs = computeFloorTest.Fs;
            t = (0:fs-1)' / fs;
            rise = 10.^(30 * t / 20);                              % +30 dB over the second
            fadingIn = computeFloorTest.tone(-100, 1.0) .* rise;   % -100 to -70 dB RMS
            decaying = computeFloorTest.tone(-40, 1.0) ./ rise;    % -40 to -70 dB RMS
            fadingInScale = mue.computeFloor(fadingIn, [0; -120; 0], p);
            decayingScale = mue.computeFloor(decaying, [0; -120; 0], p);
            testCase.verifyGreaterThan(fadingInScale(end), decayingScale(end) + 0.3);
        end

        function classifierOnLeavesASteadySoundToTheFloor(testCase)
            % The classifier may hold the Floor back only while a level
            % rises. A 1 kHz tone at a constant -75 dB RMS, 15 dB below
            % Floor, is steady sound like hiss: with the classifier on and
            % the trained weights it must end with a boostScale of at most
            % 0.1, so that it is not raised.
            p = computeFloorTest.trainedParams();
            boostScale = mue.computeFloor(computeFloorTest.tone(-75, 1.0), [0; -120; 0], p);
            testCase.verifyLessThanOrEqual(boostScale(end), 0.1);
        end
    end
end
