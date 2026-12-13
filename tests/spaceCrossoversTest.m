classdef spaceCrossoversTest < matlab.unittest.TestCase
%SPACECROSSOVERSTEST Tests of the minimum distance between crossovers (mue.spaceCrossovers).

    properties (Constant)
        RangeHz = [20 20000]
        MinSpacingOct = 0.5
    end

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; +mue is one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function distantCrossoversAreUnchanged(testCase)
            % Frequencies that are far enough apart come back as they are.
            freqHz = mue.spaceCrossovers([120; 2500], 1, ...
                spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
            testCase.verifyEqual(freqHz, [120; 2500]);
        end

        function lowCrossoverPushesTheHighOneUp(testCase)
            % The held low crossover keeps its value; the high one moves to
            % the minimum distance above it.
            freqHz = mue.spaceCrossovers([1000; 1100], 1, ...
                spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
            testCase.verifyEqual(freqHz, [1000; 1000 * sqrt(2)], 'RelTol', 1e-12);
        end

        function highCrossoverPushesTheLowOneDown(testCase)
            % The held high crossover keeps its value; the low one moves to
            % the minimum distance below it.
            freqHz = mue.spaceCrossovers([950; 1000], 2, ...
                spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
            testCase.verifyEqual(freqHz, [1000 / sqrt(2); 1000], 'RelTol', 1e-12);
        end

        function pushingStopsAtTheEndsOfTheRange(testCase)
            % At the top of the range the held low crossover stops where
            % the high one has reached the highest frequency; the same at
            % the bottom for a held high crossover.
            atTop = mue.spaceCrossovers([20000; 20000], 1, ...
                spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
            testCase.verifyEqual(atTop, [20000 / sqrt(2); 20000], 'RelTol', 1e-12);
            atBottom = mue.spaceCrossovers([20; 20], 2, ...
                spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
            testCase.verifyEqual(atBottom, [20; 20 * sqrt(2)], 'RelTol', 1e-12);
        end

        function distanceIsTheSameNumberOfOctavesEverywhere(testCase)
            % The narrowest band is a frequency ratio, not a number of Hz.
            for heldHz = [50 500 5000]
                freqHz = mue.spaceCrossovers([heldHz; heldHz], 1, ...
                    spaceCrossoversTest.MinSpacingOct, spaceCrossoversTest.RangeHz);
                testCase.verifyEqual(log2(freqHz(2) / freqHz(1)), ...
                    spaceCrossoversTest.MinSpacingOct, 'AbsTol', 1e-12);
            end
        end
    end
end
