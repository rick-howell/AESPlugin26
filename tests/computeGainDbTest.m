classdef computeGainDbTest < matlab.unittest.TestCase
%COMPUTEGAINDBTEST Tests of the static gain law (mue.computeGainDb, mue.makeGainLaw).

    methods (Static)
        function law = exampleLaw(slopeUp, slopeDown, kneeWidthDb)
            % A law with Threshold -24 dB and wide limits, for tests of the slopes.
            law = struct('thresholdDb', -24, 'slopeUp', slopeUp, 'slopeDown', slopeDown, ...
                'kneeWidthDb', kneeWidthDb, 'maxBoostDb', 18, 'maxCutDb', 36);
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
        function gainIsZeroAtThresholdWhenSlopesAreEqual(testCase)
            % Equal slopes give a straight line through Threshold: no corner, no offset.
            law = computeGainDbTest.exampleLaw(1, 1, 6);
            testCase.verifyEqual(mue.computeGainDb(-24, law), 0, 'AbsTol', 1e-12);
        end

        function slopesHoldOutsideTheKnee(testCase)
            % 5 dB below Threshold the boost is slopeUp*5; 5 dB above, the cut is slopeDown*5.
            law = computeGainDbTest.exampleLaw(1, 3, 2);
            testCase.verifyEqual(mue.computeGainDb(-29, law), 5, 'AbsTol', 1e-9);
            testCase.verifyEqual(mue.computeGainDb(-19, law), -15, 'AbsTol', 1e-9);
        end

        function gainStaysInsideTheLimits(testCase)
            % Far from Threshold the gain equals the largest boost or the largest cut.
            law = computeGainDbTest.exampleLaw(3, 3, 6);
            testCase.verifyEqual(mue.computeGainDb(-120, law), 18, 'AbsTol', 1e-9);
            testCase.verifyEqual(mue.computeGainDb(60, law), -36, 'AbsTol', 1e-9);
        end

        function gainNeverRisesWithLevel(testCase)
            % A louder detected level must never get more gain.
            law = computeGainDbTest.exampleLaw(2, 5, 6);
            levelDb = (-100:0.25:20)';
            gainDb = mue.computeGainDb(levelDb, law);
            testCase.verifyLessThanOrEqual(diff(gainDb), 1e-12);
        end

        function loopGainEqualsTheSlopeOfTheCurve(testCase)
            % The second output is minus the derivative of gain with respect to level.
            law = computeGainDbTest.exampleLaw(2, 5, 6);
            levelDb = (-60:0.5:10)';
            step = 1e-4;
            [~, loopGain] = mue.computeGainDb(levelDb, law);
            numerical = -(mue.computeGainDb(levelDb + step, law) ...
                        - mue.computeGainDb(levelDb - step, law)) / (2*step);
            % 1e-3: the numerical slope is slightly off exactly at the ends of each knee.
            testCase.verifyEqual(loopGain, numerical, 'AbsTol', 1e-3);
            testCase.verifyGreaterThanOrEqual(loopGain, 0);
        end

        function hardKneeDoesNotDivideByZero(testCase)
            % Knee width 0 must give finite numbers.
            law = computeGainDbTest.exampleLaw(1, 3, 0);
            gainDb = mue.computeGainDb([-30; -24; -18], law);
            testCase.verifyTrue(all(isfinite(gainDb)));
        end

        function feedbackAndFeedforwardSlopesGiveTheSameRatio(testCase)
            % For ratio R: feedback slope is R-1, feedforward slope is 1-1/R.
            feedback = mue.makeGainLaw(-24, 2, 4, true, 1);
            feedforward = mue.makeGainLaw(-24, 2, 4, false, 1);
            testCase.verifyEqual([feedback.slopeUp, feedback.slopeDown], [1, 3], 'AbsTol', 1e-12);
            testCase.verifyEqual([feedforward.slopeUp, feedforward.slopeDown], [0.5, 0.75], 'AbsTol', 1e-12);
        end
    end
end
