classdef runGainLoopTest < matlab.unittest.TestCase
%RUNGAINLOOPTEST Tests of the detector and gain loop (mue.runGainLoop, mue.makeLoopParams).

    properties (Constant)
        Fs = 48000
        TargetDb = -24
    end

    methods (Static)
        function p = loopParams(detectorSource, upwardRatio, downwardRatio, timeMs, fs)
            % Loop parameters for one band, flat detector, equal attack and
            % release (so the detector reads the true mean-square level).
            law = mue.makeGainLaw(runGainLoopTest.TargetDb, upwardRatio, downwardRatio, ...
                detectorSource == 0, 1);
            coefficient = 1 - exp(-1 / (timeMs * 1e-3 * fs));
            p.law = repmat(law, 1, 2);
            p.attackCoeff = [coefficient, coefficient];
            p.releaseCoeff = [coefficient, coefficient];
            p.detectorSource = detectorSource;
            p.useWeighting = false;
            [p.weightB, p.weightA] = mue.designKWeighting(fs);
            p.levelOffsetDb = 0;
            p.compensateLoop = true;
            p.stereoLink = 1;
        end

        function x = tone(levelDbRms, seconds, fs)
            % Stereo 1 kHz sine at the given RMS level in dBFS.
            t = (0:round(seconds * fs) - 1)' / fs;
            x = sqrt(2) * 10^(levelDbRms / 20) * sin(2*pi*1000*t) * [1 1];
        end

        function control = noFloor(numSamples)
            % Floor control that changes nothing: boost allowed, no cut.
            control = zeros(numSamples, 2, 2);
            control(:, :, 1) = 1;
        end

        function levelDb = rmsDb(x)
            levelDb = 10 * log10(mean(x.^2));
        end

        function timeMs = settleTimeMs(gainDb, stepStart, fs)
            % Time after stepStart at which the gain has covered 63 % of its change.
            startDb = gainDb(stepStart);
            finalDb = mean(gainDb(end - round(0.1 * fs):end));
            covered = (gainDb(stepStart:end) - startDb) / (finalDb - startDb);
            timeMs = 1000 * find(covered >= 0.632, 1) / fs;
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
        function feedbackLoopReachesTheSetDownwardRatio(testCase)
            % 12 dB above Target with 4:1 must settle 3 dB above Target.
            fs = runGainLoopTest.Fs;
            x = runGainLoopTest.tone(-12, 2, fs);
            p = runGainLoopTest.loopParams(0, 4, 4, 20, fs);
            y = mue.runGainLoop(x, x, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
            settledDb = runGainLoopTest.rmsDb(y(end - fs/4:end, 1));
            testCase.verifyEqual(settledDb, runGainLoopTest.TargetDb + 12/4, 'AbsTol', 0.3);
        end

        function feedbackLoopReachesTheSetUpwardRatio(testCase)
            % 12 dB below Target with 2:1 must settle 6 dB below Target.
            fs = runGainLoopTest.Fs;
            x = runGainLoopTest.tone(-36, 2, fs);
            p = runGainLoopTest.loopParams(0, 2, 2, 20, fs);
            y = mue.runGainLoop(x, x, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
            settledDb = runGainLoopTest.rmsDb(y(end - fs/4:end, 1));
            testCase.verifyEqual(settledDb, runGainLoopTest.TargetDb - 12/2, 'AbsTol', 0.3);
        end

        function feedforwardPathGivesTheSameSettledLevel(testCase)
            % The internal feedforward path must reach the same static result.
            fs = runGainLoopTest.Fs;
            x = runGainLoopTest.tone(-12, 2, fs);
            p = runGainLoopTest.loopParams(1, 4, 4, 20, fs);
            y = mue.runGainLoop(x, x, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
            settledDb = runGainLoopTest.rmsDb(y(end - fs/4:end, 1));
            testCase.verifyEqual(settledDb, runGainLoopTest.TargetDb + 12/4, 'AbsTol', 0.3);
        end

        function smallLevelStepSettlesInAboutTheSetTime(testCase)
            % Inside a feedback loop the detector reacts (1 + loop gain) times
            % faster than its own time constant. With loop-time compensation
            % a small level step (2 dB) must settle in about the set time
            % (50 ms) even at 10:1, and clearly slower than without it.
            % (Large upward steps settle faster, because the detector
            % averages power, not dB.)
            fs = runGainLoopTest.Fs;
            timeMs = 50;
            x = [runGainLoopTest.tone(-14, 1.5, fs); runGainLoopTest.tone(-12, 1.5, fs)];
            stepStart = round(1.5 * fs);
            control = runGainLoopTest.noFloor(size(x, 1));
            p = runGainLoopTest.loopParams(0, 10, 10, timeMs, fs);

            [~, ~, gainDb] = mue.runGainLoop(x, x, control, zeros(7, 2), p);
            compensatedMs = runGainLoopTest.settleTimeMs(gainDb(:, 1), stepStart, fs);
            testCase.verifyGreaterThan(compensatedMs, 0.5 * timeMs);
            testCase.verifyLessThan(compensatedMs, 1.6 * timeMs);

            p.compensateLoop = false;
            [~, ~, gainDb] = mue.runGainLoop(x, x, control, zeros(7, 2), p);
            uncompensatedMs = runGainLoopTest.settleTimeMs(gainDb(:, 1), stepStart, fs);
            testCase.verifyLessThan(uncompensatedMs, 0.4 * compensatedMs);
        end

        function loopStaysBoundedAtTheParameterExtremes(testCase)
            % Highest ratios with the shortest times, at low and high sample
            % rates: the output must stay finite and inside the largest boost.
            internal = config.internalValues();
            for fs = [8000, 44100, 192000]
                x = runGainLoopTest.tone(-6, 0.5, fs) + 0.01 * randn(round(0.5 * fs), 2);
                p = runGainLoopTest.loopParams(0, 10, 20, 0.1, fs);
                p.attackCoeff = min(p.attackCoeff, internal.maxSmoothingCoeff);
                p.releaseCoeff = min(p.releaseCoeff, internal.maxSmoothingCoeff);
                y = mue.runGainLoop(x, x, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
                limit = max(abs(x(:))) * 10^(internal.maxBoostDb / 20);
                testCase.verifyTrue(all(isfinite(y(:))), sprintf('fs = %d Hz', fs));
                testCase.verifyLessThanOrEqual(max(abs(y(:))), limit * 1.001, sprintf('fs = %d Hz', fs));
            end
        end

        function stereoLinkGivesBothChannelsTheSameGain(testCase)
            % With full link, a loud left and a quiet right channel get equal gain.
            fs = runGainLoopTest.Fs;
            x = runGainLoopTest.tone(-12, 1, fs);
            x(:, 2) = 0.1 * x(:, 2);
            p = runGainLoopTest.loopParams(0, 2, 4, 20, fs);
            [~, ~, gainDb] = mue.runGainLoop(x, x, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
            testCase.verifyEqual(gainDb(end, 1), gainDb(end, 2), 'AbsTol', 0.05);
        end

        function sidechainSourceFollowsTheSidechainSignal(testCase)
            % A loud sidechain must turn a quiet band down.
            fs = runGainLoopTest.Fs;
            x = runGainLoopTest.tone(-40, 1, fs);
            sidechain = runGainLoopTest.tone(-4, 1, fs);
            p = runGainLoopTest.loopParams(2, 1, 4, 20, fs);
            [~, ~, gainDb] = mue.runGainLoop(x, sidechain, runGainLoopTest.noFloor(size(x, 1)), zeros(7, 2), p);
            testCase.verifyLessThan(gainDb(end, 1), -10);
        end

        function outputDoesNotDependOnFrameSize(testCase)
            % One long call and many short calls must give the same samples.
            fs = runGainLoopTest.Fs;
            x = 0.1 * randn(2048, 2);
            p = runGainLoopTest.loopParams(0, 2, 4, 5, fs);
            p.useWeighting = true;
            control = runGainLoopTest.noFloor(size(x, 1));
            whole = mue.runGainLoop(x, x, control, zeros(7, 2), p);
            pieces = zeros(size(x));
            state = zeros(7, 2);
            for first = 1:64:size(x, 1)
                rows = first:(first + 63);
                [pieces(rows, :), state] = mue.runGainLoop(x(rows, :), x(rows, :), control(rows, :, :), state, p);
            end
            testCase.verifyEqual(pieces, whole, 'AbsTol', 1e-12);
        end
    end
end
