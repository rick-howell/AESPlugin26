classdef drawComponentSetTest < matlab.unittest.TestCase
%DRAWCOMPONENTSETTEST Tests of the Monte Carlo part model
%   (mue.randomNormal, mue.drawComponentSet, mue.selectComponentSet, mue.stepDrift).

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; +mue, +config and MUE.m
            % are one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function sameSeedGivesTheSameUnit(testCase)
            % A unit is fully described by its seed.
            spread = config.componentSpread();
            first = mue.drawComponentSet(1234, 3, 2, spread);
            second = mue.drawComponentSet(1234, 3, 2, spread);
            testCase.verifyEqual(first, second);
        end

        function differentSeedsGiveDifferentUnits(testCase)
            spread = config.componentSpread();
            first = mue.drawComponentSet(1, 3, 2, spread);
            second = mue.drawComponentSet(2, 3, 2, spread);
            testCase.verifyNotEqual(first.thresholdOffsetDb, second.thresholdOffsetDb);
        end

        function fieldSizesFollowBandAndChannelCount(testCase)
            components = mue.drawComponentSet(7, 3, 2, config.componentSpread());
            testCase.verifySize(components.thresholdOffsetDb, [3 2]);
            testCase.verifySize(components.attackScale, [3 2]);
            testCase.verifySize(components.xoverFreqScale, [2 2]);
        end

        function deviationsStayInsideTheTolerances(testCase)
            % Draws are clipped, so no part can be further off than its tolerance allows.
            spread = config.componentSpread();
            largestTimeDeviation = 0;
            largestThresholdOffsetDb = 0;
            for seed = 1:200
                components = mue.drawComponentSet(seed, 3, 2, spread);
                largestTimeDeviation = max(largestTimeDeviation, max(abs(components.attackScale(:) - 1)));
                largestThresholdOffsetDb = max(largestThresholdOffsetDb, max(abs(components.thresholdOffsetDb(:))));
            end
            timeLimit = sqrt(spread.resistorTol^2 + spread.capacitorTol^2);
            thresholdLimitDb = spread.vbeMismatchMv * spread.gainCellDbPerMv;
            testCase.verifyLessThanOrEqual(largestTimeDeviation, timeLimit + 1e-12);
            testCase.verifyLessThanOrEqual(largestThresholdOffsetDb, thresholdLimitDb + 1e-12);
            testCase.verifyGreaterThan(largestTimeDeviation, 0.5 * timeLimit);
        end

        function variationOffGivesNominalParts(testCase)
            % Component variation off: no offset, every multiplier 1.
            drawn = mue.drawComponentSet(99, 3, 2, config.componentSpread());
            components = mue.selectComponentSet(drawn, false, true);
            testCase.verifyEqual(components.thresholdOffsetDb, zeros(3, 2));
            testCase.verifyEqual(components.loopGainScale, ones(3, 2));
            testCase.verifyEqual(components.xoverFreqScale, ones(2, 2));
        end

        function mismatchOffGivesEqualChannels(testCase)
            % L/R mismatch off: the right channel uses the left channel's parts.
            drawn = mue.drawComponentSet(99, 3, 2, config.componentSpread());
            components = mue.selectComponentSet(drawn, true, false);
            testCase.verifyEqual(components.thresholdOffsetDb(:, 2), drawn.thresholdOffsetDb(:, 1));
            testCase.verifyEqual(components.releaseScale(:, 2), drawn.releaseScale(:, 1));
            testCase.verifyEqual(components.xoverResScale(:, 2), drawn.xoverResScale(:, 1));
        end

        function randomNumbersHaveZeroMeanAndUnitSpread(testCase)
            values = mue.randomNormal(42, 20000, 3);
            testCase.verifyEqual(mean(values), 0, 'AbsTol', 0.03);
            testCase.verifyEqual(std(values), 1, 'AbsTol', 0.05);
            testCase.verifyLessThanOrEqual(max(abs(values)), 3);
        end

        function driftIsZeroWithTemperatureCompensation(testCase)
            driftC = mue.stepDrift(2.5, 11, 0.01, true);
            testCase.verifyEqual(driftC, 0);
        end

        function driftMovesButStaysNearItsSetSpread(testCase)
            % 2000 frames of 0.1 s: the offset changes and stays within 6 standard deviations.
            internal = config.internalValues();
            driftC = 0;
            seed = 5;
            history = zeros(2000, 1);
            for k = 1:2000
                [driftC, seed] = mue.stepDrift(driftC, seed, 0.1, false);
                history(k) = driftC;
            end
            testCase.verifyGreaterThan(std(history), 0.2 * internal.driftStdC);
            testCase.verifyLessThan(max(abs(history)), 6 * internal.driftStdC);
        end
    end
end
