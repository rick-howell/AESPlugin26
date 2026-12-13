classdef MUETest < matlab.unittest.TestCase
%MUETEST Tests of the plug-in class MUE: its controls, its reset, and validateAudioPlugin.

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; +mue, +config and MUE.m
            % are one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function everyControlExtremeGivesFiniteOutput(testCase)
            % Sets each numeric control to its lowest and highest value in
            % turn and processes noise; the output must stay finite.
            limits = { ...
                'LowXoverHz', [20 20000]; 'HighXoverHz', [20 20000]; ...
                'XoverP1', [0.5 4]; 'XoverP2', [0.5 4]; ...
                'UpwardRatio', [1 10]; 'DownwardRatio', [1 20]; ...
                'AttackMs', [0.1 200]; 'ReleaseMs', [0.1 2000]; 'FloorDb', [-90 -20]; ...
                'LowThresholdDb', [-60 0]; 'MidThresholdDb', [-60 0]; 'HighThresholdDb', [-60 0]; ...
                'LowGainDb', [-24 12]; 'MidGainDb', [-24 12]; 'HighGainDb', [-24 12]; ...
                'OutputGainDb', [-24 24]};
            x = 0.2 * randn(2048, 2);
            for k = 1:size(limits, 1)
                for value = limits{k, 2}
                    plugin = MUE;
                    plugin.XoverType = MueXoverType.StateVariable12;
                    plugin.(limits{k, 1}) = value;
                    y = process(plugin, x);
                    testCase.verifyTrue(all(isfinite(y(:))), ...
                        sprintf('%s = %g', limits{k, 1}, value));
                end
            end
        end

        function switchesCanBeToggled(testCase)
            % Every on/off control and both dropdowns run without error.
            x = 0.2 * randn(1024, 2);
            plugin = MUE;
            plugin.Weighting = MueWeighting.FlatRMS;
            plugin.Saturation = false;
            plugin.ComponentVariation = false;
            plugin.LRMismatch = false;
            plugin.TempComp = false;
            plugin.AutoGain = true;
            plugin.LowMute = true;
            y = process(plugin, x);
            testCase.verifySize(y, size(x));
            testCase.verifyTrue(all(isfinite(y(:))));
        end

        function compiledAudioMathGivesTheSameOutput(testCase)
            % Where scripts/buildFastProcess.m has made processFrame_mex,
            % it must give the output of mue.processFrame for the same
            % inputs. Without the compiled file, or with one that is older
            % than the code, the test is skipped.
            testCase.assumeEqual(exist('processFrame_mex', 'file'), 3, ...
                'processFrame_mex has not been built on this computer.');
            unusedWarning = warning('off', 'MUE:compiledProcessIsOld');
            testCase.addTeardown(@() warning(unusedWarning));
            inputs = getProcessInputs(MUE);
            testCase.assumeTrue(inputs.usesCompiled, ...
                'processFrame_mex is older than the code; run buildFastProcess.');
            x = 0.2 * randn(2048, 2);
            expected = mue.processFrame(x, x, inputs.state, inputs.controls, inputs.components);
            actual = processFrame_mex(x, x, inputs.state, inputs.controls, inputs.components);
            testCase.verifyEqual(actual, expected, 'AbsTol', 1e-12);
        end

        function bypassGivesTheUnprocessedInput(testCase)
            x = 0.2 * randn(1024, 2);
            plugin = MUE;
            plugin.Bypass = true;
            testCase.verifyEqual(process(plugin, x), x);
        end

        function mlFloorSwitchChangesASoundThatFadesInBelowTheFloor(testCase)
            % A tone that fades in below the Floor is where the classifier
            % holds the Floor back, so the two switch positions must give
            % different outputs; nominal parts and no drift, so that
            % nothing else differs.
            fs = 44100;
            n = (0:fs - 1)';
            fadeIn = 10.^((-90 + 25 * n / fs) / 20);       % -90 dBFS rising by 25 dB per second
            x = fadeIn .* sin(2 * pi * 1000 * n / fs) * [1 1];
            outputs = cell(1, 2);
            for k = 1:2
                plugin = MUE;
                plugin.ComponentVariation = false;
                plugin.TempComp = true;
                plugin.MlFloor = (k == 1);
                setSampleRate(plugin, fs);
                reset(plugin);
                outputs{k} = process(plugin, x);
            end
            testCase.verifyGreaterThan(max(abs(outputs{1}(:) - outputs{2}(:))), 1e-6);
        end

        function resetClearsTheMemory(testCase)
            % After reset the same input must give the same output again
            % (with nominal parts and no temperature drift).
            x = 0.2 * randn(2048, 2);
            plugin = MUE;
            plugin.ComponentVariation = false;
            plugin.TempComp = true;
            first = process(plugin, x);
            reset(plugin);
            second = process(plugin, x);
            testCase.verifyEqual(second, first, 'AbsTol', 1e-12);
        end

        function twoInstancesAreTwoDifferentUnits(testCase)
            % Each instance draws its own part deviations, so two instances
            % created at different times do not sound exactly the same.
            x = 0.2 * randn(4096, 2);
            first = MUE;
            pause(0.01);
            second = MUE;
            testCase.verifyNotEqual(process(first, x), process(second, x));
        end

        function plugInPassesValidateAudioPlugin(testCase)
            % MATLAB's own check of the plug-in interface: all sample rates,
            % frame sizes and control extremes, plus C++ code generation
            % when a compiler is configured.
            compiler = mex.getCompilerConfigurations('C++', 'Selected');
            if isempty(compiler)
                command = "validateAudioPlugin -nomex MUE";
            else
                command = "validateAudioPlugin MUE";
            end
            report = evalc(command);
            testCase.verifySubstring(report, 'Running testbench... passed.');
            testCase.verifyTrue(~contains(report, 'failed', 'IgnoreCase', true), report);
        end
    end
end
