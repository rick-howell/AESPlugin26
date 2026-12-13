classdef processFrameTest < matlab.unittest.TestCase
%PROCESSFRAMETEST Tests of the whole signal flow (mue.processFrame) and of mue.saturate.

    properties (Constant)
        Fs = 48000
    end

    methods (Static)
        function controls = defaultControls()
            % The control values of a new MUE object, as the struct +mue expects.
            controls.xoverType = 1;
            controls.xoverHz = [120; 2500];
            controls.xoverRes = [0.5; 0.5];
            controls.weighting = 1;
            controls.upwardRatio = 2;
            controls.downwardRatio = 4;
            controls.attackMs = 10;
            controls.releaseMs = 100;
            controls.floorDb = -60;
            controls.thresholdDb = [-24; -24; -24];
            controls.bandGainDb = [0; 0; 0];
            controls.mute = [false; false; false];
            controls.sidechainOn = [false; false; false];
            controls.saturationOn = true;
            controls.tempComp = true;
            controls.autoGainOn = false;
            controls.mlFloorOn = true;
            controls.outputGainDb = 0;
        end

        function levelDb = loudnessDb(signal, fs)
            % K-weighted mean-square level of the second half of a signal, in dB.
            [b, a] = mue.designKWeighting(fs);
            weighted = filter(b(2, :), a(2, :), filter(b(1, :), a(1, :), signal));
            secondHalf = weighted(round(end/2):end, :);
            levelDb = 10 * log10(mean(secondHalf(:).^2));
        end

        function components = nominalParts()
            drawn = mue.drawComponentSet(1, 3, 2, config.componentSpread());
            components = mue.selectComponentSet(drawn, false, false);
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
        function outputDoesNotDependOnFrameSize(testCase)
            % The DAW chooses the frame size; the sound must not change with it.
            controls = processFrameTest.defaultControls();
            components = processFrameTest.nominalParts();
            x = 0.1 * randn(2048, 2);
            whole = mue.processFrame(x, x, mue.initState(3, 2, processFrameTest.Fs), controls, components);
            for frame = [1, 64, 1024]
                state = mue.initState(3, 2, processFrameTest.Fs);
                pieces = zeros(size(x));
                for first = 1:frame:size(x, 1)
                    rows = first:(first + frame - 1);
                    [pieces(rows, :), state] = mue.processFrame(x(rows, :), x(rows, :), state, controls, components);
                end
                testCase.verifyEqual(pieces, whole, 'AbsTol', 1e-9, sprintf('frame = %d', frame));
            end
        end

        function allBandsMutedGivesSilence(testCase)
            controls = processFrameTest.defaultControls();
            controls.mute = [true; true; true];
            x = 0.1 * randn(512, 2);
            y = mue.processFrame(x, x, mue.initState(3, 2, processFrameTest.Fs), controls, processFrameTest.nominalParts());
            testCase.verifyEqual(y, zeros(size(x)));
        end

        function ratiosOfOneLeaveTheLevelUnchanged(testCase)
            % Ratios 1:1, no saturation, Floor at its lowest: the output
            % level of a 1 kHz tone equals its input level.
            controls = processFrameTest.defaultControls();
            controls.upwardRatio = 1;
            controls.downwardRatio = 1;
            controls.saturationOn = false;
            controls.floorDb = -90;
            fs = processFrameTest.Fs;
            t = (0:fs-1)' / fs;
            x = 0.1 * sin(2*pi*1000*t) * [1 1];
            y = mue.processFrame(x, x, mue.initState(3, 2, fs), controls, processFrameTest.nominalParts());
            inputDb = 10 * log10(mean(x(fs/2:end, 1).^2));
            outputDb = 10 * log10(mean(y(fs/2:end, 1).^2));
            testCase.verifyEqual(outputDb, inputDb, 'AbsTol', 0.1);
        end

        function quietToneIsRaisedAndLoudToneIsLowered(testCase)
            % The purpose of the plug-in: move each band toward its Threshold.
            controls = processFrameTest.defaultControls();
            controls.attackMs = 20;
            controls.releaseMs = 20;
            fs = processFrameTest.Fs;
            t = (0:fs-1)' / fs;
            tone = sin(2*pi*1000*t) * [1 1];
            quiet = 10^(-45/20) * tone;
            loud = 10^(-6/20) * tone;
            parts = processFrameTest.nominalParts();
            quietOut = mue.processFrame(quiet, quiet, mue.initState(3, 2, fs), controls, parts);
            loudOut = mue.processFrame(loud, loud, mue.initState(3, 2, fs), controls, parts);
            rmsDb = @(s) 10 * log10(mean(s(fs/2:end, 1).^2));
            testCase.verifyGreaterThan(rmsDb(quietOut), rmsDb(quiet) + 3);
            testCase.verifyLessThan(rmsDb(loudOut), rmsDb(loud) - 3);
        end

        function autoGainMatchesOutputLoudnessToInputLoudness(testCase)
            % A loud noise is turned down by the compressor; with Auto Gain
            % on, the K-weighted loudness of the output returns to the
            % input's within 1 dB once Auto Gain has settled (last 2 s;
            % it averages over 1 s). Saturation is off: the noise peaks near
            % full scale, and the saturation of the sum comes after Auto
            % Gain, so with it on the peaks are bent after the match and the
            % output ends about 0.8 dB lower still. With Saturation off the
            % settled output measured 0.8 dB below the input on December 13.
            fs = processFrameTest.Fs;
            x = 0.25 * randn(4 * fs, 2);
            parts = processFrameTest.nominalParts();
            controls = processFrameTest.defaultControls();
            controls.saturationOn = false;
            plain = mue.processFrame(x, x, mue.initState(3, 2, fs), controls, parts);
            controls.autoGainOn = true;
            matched = mue.processFrame(x, x, mue.initState(3, 2, fs), controls, parts);
            testCase.verifyLessThan(processFrameTest.loudnessDb(plain, fs), ...
                processFrameTest.loudnessDb(x, fs) - 3);
            settled = 2*fs+1:size(x, 1);
            testCase.verifyEqual(processFrameTest.loudnessDb(matched(settled, :), fs), ...
                processFrameTest.loudnessDb(x(settled, :), fs), 'AbsTol', 1);
        end

        function outputStaysBelowFullScaleWithSaturationOn(testCase)
            % A full-scale square wave with every band raised by 12 dB:
            % with Saturation on and Output at 0 dB the output must stay
            % below full scale.
            fs = processFrameTest.Fs;
            t = (0:fs-1)' / fs;
            x = sign(sin(2*pi*100*t)) * [1 1];
            controls = processFrameTest.defaultControls();
            controls.bandGainDb = [12; 12; 12];
            y = mue.processFrame(x, x, mue.initState(3, 2, fs), controls, processFrameTest.nominalParts());
            testCase.verifyLessThan(max(abs(y(:))), 1);
        end

        function outputGainAndAutoGainStayBelowFullScaleWithSaturationOn(testCase)
            % The saturation of the sum comes after Auto Gain and Output: a
            % loud low tone with Output +12 dB and Auto Gain on (which raises
            % a signal that the loop has made quieter) must stay below full
            % scale with Saturation on.
            fs = processFrameTest.Fs;
            t = (0:2*fs-1)' / fs;
            x = 0.9 * sin(2*pi*50*t) * [1 1];
            controls = processFrameTest.defaultControls();
            controls.outputGainDb = 12;
            controls.autoGainOn = true;
            y = mue.processFrame(x, x, mue.initState(3, 2, fs), controls, processFrameTest.nominalParts());
            testCase.verifyLessThan(max(abs(y(:))), 1);
        end

        function crossoversFarApartFollowTheKnobs(testCase)
            knobHz = [120; 2500];
            testCase.verifyEqual(mue.spaceCrossovers(knobHz, processFrameTest.Fs), knobHz, ...
                'RelTol', 1e-12);
        end

        function crossoversKeepOneCriticalBandApart(testCase)
            % Close, equal and crossed knobs all give rising crossovers
            % exactly the minimum gap apart, centred on the knobs' mean in Bark.
            gapBark = config.internalValues().minXoverGapBark;
            toBark = @(f) 26.81 * f ./ (1960 + f) - 0.53;
            for knobHz = {[1000; 1050], [1000; 1000], [2500; 120], [300; 200]}
                freqHz = mue.spaceCrossovers(knobHz{1}, processFrameTest.Fs);
                testCase.verifyEqual(diff(toBark(freqHz)), gapBark, 'AbsTol', 1e-9);
                testCase.verifyEqual(mean(toBark(freqHz)), mean(toBark(knobHz{1})), 'AbsTol', 1e-9);
            end
        end

        function crossoversStayInsideTheUsableRange(testCase)
            internal = config.internalValues();
            fs = processFrameTest.Fs;
            top = mue.spaceCrossovers([20000; 20000], fs);
            bottom = mue.spaceCrossovers([20; 20], fs);
            testCase.verifyLessThanOrEqual(top(2), internal.maxXoverFractionOfFs * fs * (1 + 1e-12));
            testCase.verifyGreaterThanOrEqual(bottom(1), internal.minXoverHz * (1 - 1e-12));
            testCase.verifyGreaterThan(top(2), top(1));
            testCase.verifyGreaterThan(bottom(2), bottom(1));
        end

        function crossoverSpacingWorksForMoreBands(testCase)
            % The code is written for any band count (F01).
            freqHz = mue.spaceCrossovers([500; 400; 450; 6000], processFrameTest.Fs);
            testCase.verifyTrue(all(diff(freqHz) > 0));
            testCase.verifyEqual(freqHz(4), 6000, 'RelTol', 1e-12);
        end

        function saturationKeepsSmallSignalsAndLimitsLargeOnes(testCase)
            small = 0.001 * [1; -1; 0.5];
            testCase.verifyEqual(mue.saturate(small, 1), small, 'RelTol', 1e-5);
            large = [10; -10; 100];
            testCase.verifyLessThan(abs(mue.saturate(large, 1)), 1 + 1e-12);
            testCase.verifyEqual(mue.saturate(-0.7, 1), -mue.saturate(0.7, 1), 'AbsTol', 1e-15);
        end
    end
end
