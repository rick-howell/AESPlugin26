classdef designKWeightingTest < matlab.unittest.TestCase
%DESIGNKWEIGHTINGTEST Tests of the K-weighting filter design (mue.designKWeighting).

    methods (TestClassSetup)
        function addProjectFolderToPath(testCase)
            % The tests run from the tests folder; +mue, +config and MUE.m
            % are one folder up.
            projectFolder = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(projectFolder));
        end
    end

    methods (Test)
        function coefficientsAt48kHzEqualThePublishedOnes(testCase)
            % ITU-R BS.1770 prints the two biquads at 48 kHz; the design must reproduce them.
            [b, a] = mue.designKWeighting(48000);
            publishedB = [1.53512485958697, -2.69169618940638, 1.19839281085285; 1, -2, 1];
            publishedA = [1, -1.69065929318241, 0.73248077421585; 1, -1.99004745483398, 0.99007225036621];
            testCase.verifyEqual(b, publishedB, 'AbsTol', 1e-8);
            testCase.verifyEqual(a, publishedA, 'AbsTol', 1e-8);
        end

        function gainAt997HzIsTheSameAtEverySampleRate(testCase)
            % The weighting must not depend on the sample rate. At 997 Hz its
            % gain is about +0.69 dB, which the -0.691 dB LUFS offset cancels.
            % The bilinear transform leaves a difference of about 0.03 dB
            % between 48 kHz and 192 kHz, so the tolerance is 0.05 dB.
            for fs = [44100, 48000, 96000, 192000]
                [b, a] = mue.designKWeighting(fs);
                z = exp(1i * 2 * pi * 997 / fs);
                response = 1;
                for section = 1:2
                    response = response * polyval(b(section, :), z) / polyval(a(section, :), z);
                end
                testCase.verifyEqual(20*log10(abs(response)), 0.691, 'AbsTol', 0.05, ...
                    sprintf('fs = %d Hz', fs));
            end
        end
    end
end
