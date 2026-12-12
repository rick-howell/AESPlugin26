function [y, state, gainDb] = runGainLoop(x, sidechain, floorControl, state, p)
%RUNGAINLOOP Detector, gain law and gain element of one MUE band (all channels).
%   [y, state, gainDb] = mue.runGainLoop(x, sidechain, floorControl, state, p)
%   runs the automatic gain control loop of one band sample by sample:
%
%     detector input -> weighting -> square -> stereo link
%                    -> short mean-square average -> level in dB
%                    -> attack/release smoothing of the level in dB
%     level -> gain law (mue.computeGainDb) -> floor -> gain element -> output
%
%   In the feedback path the detector input is the gain element's own
%   previous output sample, so the loop measures what it has already done,
%   as in an analog feedback compressor.
%
%   Inputs:
%     x              band input, size [numSamples, numChannels]
%     sidechain      external detector signal of this band, same size as x
%                    (used only when p.detectorSource is 2)
%     floorControl   from mue.computeFloor, size [numSamples, numChannels, 2]:
%                    (:,:,1) boostScale 0..1, (:,:,2) floorCutDb <= 0
%     state          size [8, numChannels], one column per channel:
%                    [meanSquare; previousOutput; loopGain; z1; z2; z3; z4;
%                    levelDb] (z1..z4 are the weighting filter memory;
%                    levelDb starts at -120, see mue.initState)
%     p              struct from mue.makeLoopParams:
%                      law              gain laws, struct array [1, numChannels]
%                      meanSquareCoeff  per-sample coefficient of the short
%                                       mean-square average, [1, numChannels]
%                      attackCoeff      per-sample coefficient while the level
%                                       in dB rises, size [1, numChannels]
%                      releaseCoeff     the same while the level falls
%                      detectorSource   0 own output (feedback), 1 band input
%                                       (feedforward), 2 external sidechain
%                      useWeighting     true: K-weighting before the square
%                      weightB, weightA K-weighting biquads, size [2, 3]
%                      levelOffsetDb    dB added to the detected level
%                      compensateLoop   true: divide the attack and release
%                                       coefficients by (1 + loop gain)
%                      stereoLink       0..1; 1 = all channels detect the
%                                       same (mean) power
%
%   Outputs:
%     y        gain element output, same size as x
%     state    memory for the next frame
%     gainDb   applied gain in dB per sample, same size as x
%
%   Why two smoothing stages: the short mean-square average gives the true
%   (RMS or K-weighted) level without leaning toward the peaks. Attack and
%   release then act on that level in dB, so the time a level change takes
%   does not depend on how large the change is, and the Attack and Release
%   knobs mean the same for a 2 dB step and a 30 dB step. Giannoulis,
%   Massberg and Reiss, "Digital Dynamic Range Compressor Design - A
%   Tutorial and Analysis", JAES 2012 (in Research Papers/) prefer a
%   detector in the log domain for the same reason: its trajectory is
%   exponential in decibels. They place it after the gain computer; MUE
%   smooths the level before the gain law, because its detector sits inside
%   a feedback loop.
%
%   Loop stability and times: in a feedback compressor the time constant
%   is scaled by the instantaneous compression ratio, compared with a
%   feedforward compressor that has the same detector (Abel and Berners,
%   "On Peak-Detecting and RMS Feedback and Feedforward Compressors", AES
%   Convention Paper 5914, 2003, in Research Papers/). Here 1 + loop gain
%   is that ratio. Dividing the attack and release coefficients by
%   (1 + loop gain) therefore makes the closed loop react with the times
%   set by the knobs and keeps the loop stable at every ratio.
%
%   EXTENSION POINT F26: transistor gain-cell law. Replace the line marked
%   "gain element" below; available there: x(n,c), totalGainDb, p. Extend
%   tests/runGainLoopTest.m.
%   EXTENSION POINT F28: vactrol gain element (release that slows with
%   recent level) goes in the same place and needs one more state row.
%   EXTENSION POINT F29, F31, F32: signal-dependent release, a transient and
%   sustain split, and a choice of absolute value or square go at the block
%   marked "rectifier" and the block marked "attack and release".
%
%   See also mue.computeGainDb, mue.computeFloor, mue.makeLoopParams.

[numSamples, numChannels] = size(x);
y = zeros(numSamples, numChannels);
gainDb = zeros(numSamples, numChannels);
power = zeros(1, numChannels);

for n = 1:numSamples
    % --- detector input, weighting and rectifier of every channel ----------
    powerSum = 0;
    for c = 1:numChannels
        if p.detectorSource == 1
            detectorIn = x(n, c);
        elseif p.detectorSource == 2
            detectorIn = sidechain(n, c);
        else
            detectorIn = state(2, c);          % previous output sample
        end

        if p.useWeighting
            % Two biquads in transposed direct form II (shelf, then high-pass).
            shelfOut = p.weightB(1,1)*detectorIn + state(4, c);
            state(4, c) = p.weightB(1,2)*detectorIn - p.weightA(1,2)*shelfOut + state(5, c);
            state(5, c) = p.weightB(1,3)*detectorIn - p.weightA(1,3)*shelfOut;
            weighted = p.weightB(2,1)*shelfOut + state(6, c);
            state(6, c) = p.weightB(2,2)*shelfOut - p.weightA(2,2)*weighted + state(7, c);
            state(7, c) = p.weightB(2,3)*shelfOut - p.weightA(2,3)*weighted;
        else
            weighted = detectorIn;
        end

        % --- rectifier: squaring gives the instantaneous power -------------
        % 1e-25 keeps the average away from denormal numbers in silence.
        power(c) = weighted * weighted + 1e-25;
        powerSum = powerSum + power(c);
    end
    meanPower = powerSum / numChannels;

    for c = 1:numChannels
        % --- stereo link: move each channel's power toward the mean --------
        linkedPower = power(c) + p.stereoLink * (meanPower - power(c));

        % --- short mean-square average, the same for rising and falling ----
        state(1, c) = state(1, c) + p.meanSquareCoeff(c) * (linkedPower - state(1, c));
        measuredDb = 10 * log10(state(1, c) + 1e-12) + p.levelOffsetDb;

        % --- attack and release: smoothing of the level in dB ---------------
        if measuredDb > state(8, c)
            coefficient = p.attackCoeff(c);
        else
            coefficient = p.releaseCoeff(c);
        end
        if p.compensateLoop && p.detectorSource == 0
            coefficient = coefficient / (1 + state(3, c));
        end
        state(8, c) = state(8, c) + coefficient * (measuredDb - state(8, c));

        % --- gain law -------------------------------------------------------
        [commandDb, state(3, c)] = mue.computeGainDb(state(8, c), p.law(c));

        % --- floor: scale the boost, keep the cut, add the floor's own cut -
        totalGainDb = max(commandDb, 0) * floorControl(n, c, 1) ...
                    + min(commandDb, 0) + floorControl(n, c, 2);

        % --- gain element ---------------------------------------------------
        state(2, c) = x(n, c) * 10^(totalGainDb / 20);

        y(n, c) = state(2, c);
        gainDb(n, c) = totalGainDb;
    end
end
end
