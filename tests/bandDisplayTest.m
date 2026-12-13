classdef bandDisplayTest < matlab.unittest.TestCase
%BANDDISPLAYTEST Tests of the band display in MATLAB (+mueview, MUE.visualize).

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; MUE.m and +mueview are
            % one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function bufferKeepsTheMostRecentSamples(testCase)
            % A short frame shifts the buffer; a long frame replaces it.
            buffer = mueview.keepLatestSamples((1:6)', [7 7; 8 8]);
            testCase.verifyEqual(buffer, (3:8)');
            buffer = mueview.keepLatestSamples((1:4)', (11:20)' * [1 1]);
            testCase.verifyEqual(buffer, (17:20)');
        end

        function sineReadsItsLevelInItsOwnBand(testCase)
            % A 1 kHz sine of amplitude 0.1 has a mean-square level of
            % -23 dBFS. The band around 1 kHz reads it; a band three
            % octaves away reads at least 60 dB less.
            fs = 48000;
            n = (0:8191)';
            sine = 0.1 * sin(2 * pi * 1000 * n / fs);
            levelDb = mueview.smoothSpectrumDb(sine, fs, [1000 8000], 1/3);
            testCase.verifyEqual(levelDb(1), 20 * log10(0.1 / sqrt(2)), 'AbsTol', 0.5);
            testCase.verifyLessThan(levelDb(2), levelDb(1) - 60);
        end

        function displayDataHasOneLevelPerBand(testCase)
            % After audio has run, the plug-in reports the samples and one
            % input and one output level for each of the three bands.
            plugin = MUE;
            process(plugin, 0.1 * randn(4096, 2));
            data = getDisplayData(plugin);
            internal = config.internalValues();
            testCase.verifySize(data.samples, [internal.displayBufferSamples, 1]);
            testCase.verifySize(data.inputLevelDb, [3 1]);
            testCase.verifySize(data.outputLevelDb, [3 1]);
            testCase.verifyTrue(all(isfinite([data.inputLevelDb; data.outputLevelDb])));
            testCase.verifyGreaterThan(max(abs(data.samples)), 0);
        end

        function displayOpensAndLeavesNoTimerWhenClosed(testCase)
            % visualize opens the window; closing it stops its timer.
            plugin = MUE;
            process(plugin, 0.1 * randn(2048, 2));
            figureHandle = visualize(plugin);
            testCase.addTeardown(@() close(figureHandle(isvalid(figureHandle))));
            testCase.verifyTrue(isvalid(figureHandle));
            testCase.verifyNotEmpty(timerfindall('Name', 'MueBandDisplayTimer'));
            close(figureHandle);
            testCase.verifyEmpty(timerfindall('Name', 'MueBandDisplayTimer'));
        end
    end
end
