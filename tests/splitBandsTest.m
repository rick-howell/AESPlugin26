classdef splitBandsTest < matlab.unittest.TestCase
%SPLITBANDSTEST Tests of the crossover (mue.designCrossover, mue.splitBands).

    properties (Constant)
        NumSamples = 32768      % impulse length; long enough for 20 Hz resolution
        CrossoverHz = [120; 2500]
    end

    methods (Static)
        function [bands, fs] = splitImpulse(fs, xoverType, resonance)
            % Bands of a unit impulse (two channels) for the given crossover.
            numSamples = splitBandsTest.NumSamples;
            impulse = zeros(numSamples, 2);
            impulse(1, :) = 1;
            freqHz = repmat(splitBandsTest.CrossoverHz, 1, 2);
            coeffs = mue.designCrossover(freqHz, resonance * ones(2, 2), fs, xoverType);
            state = mue.initState(3, 2, fs);
            bands = mue.splitBands(impulse, state.xover, coeffs);
        end

        function [magnitudeDb, frequencyHz] = sumMagnitudeDb(bands, fs)
            % Magnitude in dB of the sum of the bands of channel 1, 20 Hz to 0.4*fs.
            summed = sum(bands(:, 1, :), 3);
            spectrum = fft(summed);
            numSamples = size(summed, 1);
            frequencyHz = (0:numSamples-1)' * fs / numSamples;
            keep = frequencyHz >= 20 & frequencyHz <= 0.4 * fs;
            magnitudeDb = 20 * log10(abs(spectrum(keep)));
            frequencyHz = frequencyHz(keep);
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
        function linkwitzRileyBandsAddBackToAFlatMagnitude(testCase)
            % With no gain change the 24 dB/octave type must not color the sound.
            for fs = [44100, 48000, 96000]
                bands = splitBandsTest.splitImpulse(fs, 1, 0.5);
                magnitudeDb = splitBandsTest.sumMagnitudeDb(bands, fs);
                testCase.verifyLessThan(max(abs(magnitudeDb)), 0.1, sprintf('fs = %d Hz', fs));
            end
        end

        function stateVariableTypeIsFlatAtResonanceOneHalf(testCase)
            % Q = 0.5 with every second band inverted also adds back flat.
            bands = splitBandsTest.splitImpulse(48000, 2, 0.5);
            magnitudeDb = splitBandsTest.sumMagnitudeDb(bands, 48000);
            testCase.verifyLessThan(max(abs(magnitudeDb)), 0.1);
        end

        function stateVariableResonanceRaisesTheCrossoverRegion(testCase)
            % A higher P1/P2 value must produce a peak near the crossovers.
            bands = splitBandsTest.splitImpulse(48000, 2, 2);
            magnitudeDb = splitBandsTest.sumMagnitudeDb(bands, 48000);
            testCase.verifyGreaterThan(max(magnitudeDb), 3);
        end

        function eachToneEndsUpInItsBand(testCase)
            % 40 Hz belongs to band 1, 1 kHz to band 2, 8 kHz to band 3.
            fs = 48000;
            t = (0:fs-1)' / fs;
            toneHz = [40, 1000, 8000];
            freqHz = repmat(splitBandsTest.CrossoverHz, 1, 2);
            coeffs = mue.designCrossover(freqHz, 0.5 * ones(2, 2), fs, 1);
            for k = 1:3
                tone = sin(2*pi*toneHz(k)*t) * [1 1];
                state = mue.initState(3, 2, fs);
                bands = mue.splitBands(tone, state.xover, coeffs);
                energy = squeeze(sum(bands(fs/2:end, 1, :).^2, 1));
                [~, loudest] = max(energy);
                testCase.verifyEqual(loudest, k, sprintf('%d Hz', toneHz(k)));
            end
        end

        function outputDoesNotDependOnFrameSize(testCase)
            % One long call and many short calls must give the same samples.
            fs = 48000;
            x = randn(4096, 2);
            freqHz = repmat(splitBandsTest.CrossoverHz, 1, 2);
            coeffs = mue.designCrossover(freqHz, 0.5 * ones(2, 2), fs, 1);
            state = mue.initState(3, 2, fs);
            whole = mue.splitBands(x, state.xover, coeffs);

            pieces = zeros(size(whole));
            xoverState = state.xover;
            frame = 64;
            for first = 1:frame:size(x, 1)
                rows = first:(first + frame - 1);
                [pieces(rows, :, :), xoverState] = mue.splitBands(x(rows, :), xoverState, coeffs);
            end
            testCase.verifyEqual(pieces, whole, 'AbsTol', 1e-10);
        end

        function crossoverFrequencyIsLimitedAtLowSampleRates(testCase)
            % A 20 kHz knob value at fs = 8 kHz must still give finite, stable filters.
            coeffs = mue.designCrossover([120 120; 20000 20000], 0.5 * ones(2, 2), 8000, 1);
            testCase.verifyTrue(all(isfinite(coeffs.lpB(:))) && all(isfinite(coeffs.hpA(:))));
            poles = roots(coeffs.hpA(1, :, 2, 1));
            testCase.verifyLessThan(max(abs(poles)), 1);
        end
    end
end
