classdef panelTest < matlab.unittest.TestCase
%PANELTEST Tests of MUE's panel in MATLAB (+mueview, MUE.visualize, MUE.getDisplayData).

    properties
        Plugin      % MUE object of the test
        Figure      % window of the panel
        Parts       % struct from mueview.openPanel
    end

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; MUE.m and +mueview are
            % one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (TestMethodSetup)
        function openPanel(testCase)
            % Every test gets a new plug-in that has processed some audio,
            % and its panel; the panel is closed after the test.
            testCase.Plugin = MUE;
            process(testCase.Plugin, 0.1 * randn(4096, 2));
            [testCase.Figure, testCase.Parts] = mueview.openPanel(testCase.Plugin);
            testCase.addTeardown(@() close(testCase.Figure(isvalid(testCase.Figure))));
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
            % The plug-in reports the samples and one input and one output
            % level for each of the three bands.
            data = getDisplayData(testCase.Plugin);
            internal = config.internalValues();
            testCase.verifySize(data.samples, [internal.displayBufferSamples, 1]);
            testCase.verifySize(data.inputLevelDb, [3 1]);
            testCase.verifySize(data.outputLevelDb, [3 1]);
            testCase.verifyTrue(all(isfinite([data.inputLevelDb; data.outputLevelDb])));
            testCase.verifyGreaterThan(max(abs(data.samples)), 0);
        end

        function visualizeOpensThePanelAndClosingStopsItsTimer(testCase)
            % visualize opens the same panel; closing a panel stops its timer.
            close(testCase.Figure);
            testCase.verifyEmpty(timerfindall('Name', 'MuePanelTimer'));
            figureHandle = visualize(testCase.Plugin);
            testCase.addTeardown(@() close(figureHandle(isvalid(figureHandle))));
            testCase.verifyEqual(figureHandle.Tag, 'MuePanel');
            testCase.verifyNotEmpty(timerfindall('Name', 'MuePanelTimer'));
        end

        function draggingInsideABandMovesItsThreshold(testCase)
            % A drag of 10 dB upward in the mid band raises the mid
            % Threshold by 10 dB and leaves the other two alone.
            graph = testCase.Parts.graph;
            pressAt(graph, 1000, -40);
            dragTo(graph, 1000, -30);
            release(graph);
            testCase.verifyEqual(testCase.Plugin.MidThresholdDb, -14, 'AbsTol', 1e-9);
            testCase.verifyEqual(testCase.Plugin.LowThresholdDb, -24);
            testCase.verifyEqual(testCase.Plugin.HighThresholdDb, -24);
        end

        function draggedCrossoverPushesTheOtherOne(testCase)
            % The low crossover (120 Hz) dragged to 2400 Hz, close to the
            % high one (2500 Hz), stays at 2400 Hz and pushes the high one
            % up to the minimum distance in Bark. The sound then uses
            % exactly these two frequencies.
            graph = testCase.Parts.graph;
            gapBark = config.internalValues().minXoverGapBark;
            toBark = @(f) 26.81 * f ./ (1960 + f) - 0.53;
            pressAt(graph, 120, -40);
            dragTo(graph, 2400, -40);
            release(graph);
            knobHz = [testCase.Plugin.LowXoverHz; testCase.Plugin.HighXoverHz];
            testCase.verifyEqual(knobHz(1), 2400, 'RelTol', 1e-9);
            testCase.verifyEqual(diff(toBark(knobHz)), gapBark, 'AbsTol', 1e-9);
            testCase.verifyEqual(mue.spaceCrossovers(knobHz, 44100), knobHz, 'RelTol', 1e-6);
        end

        function draggingTheDashedLineMovesTheFloor(testCase)
            graph = testCase.Parts.graph;
            pressAt(graph, 5000, -60);
            dragTo(graph, 5000, -48);
            release(graph);
            testCase.verifyEqual(testCase.Plugin.FloorDb, -48, 'AbsTol', 1e-9);
        end

        function knobIsGrabbedOnItsFaceAndDoubleClickRestoresTheDefault(testCase)
            % Widget 3 of the main row is Attack, centered at [270, 432].
            % Pressing its middle and moving the mouse up raises the value;
            % a double-click sets the default (10 ms) again.
            attackKnob = testCase.Parts.mainWidgets{3};
            testCase.verifyTrue(isHit(attackKnob, [270 432]));
            press(attackKnob, [270 432], false);
            drag(attackKnob, [270 400]);
            testCase.verifyGreaterThan(testCase.Plugin.AttackMs, 10);
            press(attackKnob, [270 432], true);
            testCase.verifyEqual(testCase.Plugin.AttackMs, 10);
        end

        function boxSwitchAndSelectorSetTheirControls(testCase)
            % Widget 10 of the main part is Temp Comp (off by default);
            % widget 6 of the advanced section is Xover Type.
            press(testCase.Parts.mainWidgets{10}, [0 0], false);
            testCase.verifyTrue(testCase.Plugin.TempComp);
            typeBefore = testCase.Plugin.XoverType;
            press(testCase.Parts.advancedWidgets{6}, [0 0], false);
            testCase.verifyNotEqual(testCase.Plugin.XoverType, typeBefore);
        end

        function clickingABandNameSolosItAndASecondClickUndoesIt(testCase)
            % The name of the mid band stands above its Threshold line
            % (-24 dB), in the middle of the band (120 Hz to 2500 Hz).
            graph = testCase.Parts.graph;
            plugin = testCase.Plugin;
            drawnow;
            pressAt(graph, sqrt(120 * 2500), -19.5);
            testCase.verifyEqual([plugin.LowMute, plugin.MidMute, plugin.HighMute], [true false true]);
            pressAt(graph, sqrt(120 * 2500), -19.5);
            testCase.verifyEqual([plugin.LowMute, plugin.MidMute, plugin.HighMute], [false false false]);
        end

        function bypassGivesTheUnprocessedInput(testCase)
            % Widget 6 of the main part is the Bypass switch.
            x = 0.2 * randn(1024, 2);
            press(testCase.Parts.mainWidgets{6}, [0 0], false);
            testCase.verifyTrue(testCase.Plugin.Bypass);
            testCase.verifyEqual(process(testCase.Plugin, x), x);
        end

        function advancedButtonMakesTheWindowTaller(testCase)
            mainHeight = testCase.Figure.Position(4);
            testCase.Parts.setAdvanced(true);
            testCase.verifyGreaterThan(testCase.Figure.Position(4), mainHeight);
            testCase.Parts.setAdvanced(false);
            testCase.verifyEqual(testCase.Figure.Position(4), mainHeight);
        end
    end
end
