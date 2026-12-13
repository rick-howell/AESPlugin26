function [out, state] = processFrame(in, sidechainIn, state, controls, components)
%PROCESSFRAME The whole MUE signal flow for one audio frame.
%   [out, state] = mue.processFrame(in, sidechainIn, state, controls, components)
%
%     in -> crossover -> per band: floor, gain loop, saturation, mute, gain
%        -> sum of bands -> auto gain (optional) -> output gain
%        -> saturation of the sum -> out
%
%   Inputs:
%     in            audio frame, size [numSamples, numChannels]
%     sidechainIn   external sidechain frame, same size as in (read only by
%                   bands whose controls.sidechainOn is true)
%     state         struct from mue.initState
%     controls      struct of control values (see MUE.m, method getControls):
%                     xoverType (1 or 2), xoverHz [numBands-1, 1],
%                     xoverRes [numBands-1, 1], weighting (1 K, 2 flat),
%                     upwardRatio, downwardRatio, attackMs, releaseMs, floorDb,
%                     targetDb [numBands, 1], bandGainDb [numBands, 1],
%                     mute [numBands, 1], sidechainOn [numBands, 1],
%                     saturationOn, tempComp, autoGainOn, mlFloorOn,
%                     outputGainDb
%     components    struct from mue.selectComponentSet
%
%   Outputs:
%     out     processed frame, same size as in
%     state   memory for the next frame
%
%   This function contains no filter or detector math of its own; each
%   stage is one function in +mue, so a stage can be tested and replaced
%   alone. The output does not depend on how the audio is cut into frames,
%   except for the temperature drift, which is updated once per frame.
%
%   EXTENSION POINT F41: return the per-band gainDb of mue.runGainLoop as a
%   third output for a MATLAB-only meter figure.
%
%   See also MUE, mue.splitBands, mue.computeFloor, mue.runGainLoop.

internal = coder.const(config.internalValues());
[numSamples, numChannels] = size(in);
numBands = internal.numBands;
fs = state.fs;

% --- temperature of the modeled circuit (one update per frame) -------------
[state.driftC, state.seed] = mue.stepDrift(state.driftC, state.seed, ...
    numSamples / fs, controls.tempComp);

% --- crossover -----------------------------------------------------------------
% Knob order is kept; a knob turned into its neighbour pushes it along, so
% two crossovers never come closer than one critical band.
freqHz = mue.spaceCrossovers(controls.xoverHz, fs) .* components.xoverFreqScale;
resonance = controls.xoverRes .* components.xoverResScale;
coeffs = mue.designCrossover(freqHz, resonance, fs, controls.xoverType);
[bands, state.xover] = mue.splitBands(in, state.xover, coeffs);

if any(controls.sidechainOn)
    [sidechainBands, state.sidechainXover] = mue.splitBands( ...
        sidechainIn, state.sidechainXover, coeffs);
else
    sidechainBands = bands;
end

% --- per band ---------------------------------------------------------------------
floorParams = mue.makeFloorParams(controls, fs);
ceilingLin = 10^(internal.saturationCeilingDb / 20);
out = zeros(numSamples, numChannels);

for b = 1:numBands
    x = bands(:, :, b);

    % Floor: measured on the band input, one channel at a time.
    floorControl = zeros(numSamples, numChannels, 2);
    for c = 1:numChannels
        [floorControl(:, c, 1), floorControl(:, c, 2), state.floor(:, c, b)] = ...
            mue.computeFloor(x(:, c), state.floor(:, c, b), floorParams);
    end

    % Detector, gain law and gain element.
    loopParams = mue.makeLoopParams(controls, components, state, b);
    [y, state.loop(:, :, b)] = mue.runGainLoop(x, sidechainBands(:, :, b), ...
        floorControl, state.loop(:, :, b), loopParams);

    % Saturation after the gain element (peak compression).
    if controls.saturationOn
        y = mue.saturate(y, ceilingLin);
    end

    % Mute and band gain, then add the band to the output.
    if ~controls.mute(b)
        out = out + y * 10^(controls.bandGainDb(b) / 20);
    end
end

% --- final stage ---------------------------------------------------------------
% Auto gain matches the loudness of the sum of the bands to the loudness of
% the input.
if controls.autoGainOn
    autoParams.weightB = state.weightB;
    autoParams.weightA = state.weightA;
    autoParams.coeff = 1 - exp(-1 / (internal.autoGainTimeS * fs));
    autoParams.maxGainDb = internal.maxAutoGainDb;
    [out, state.autoGain] = mue.applyAutoGain(in, out, state.autoGain, autoParams);
end
out = out * 10^(controls.outputGainDb / 20);

% The bands were limited one by one, but their sum can still exceed the
% ceiling, so the sum goes through the same soft saturation. It comes last,
% after Auto Gain and Output, as in the output stage of analog equipment:
% with Saturation on nothing after it can raise the signal above the
% ceiling, and Output above 0 dB drives the saturation instead of clipping.
% Measured before this order (Saturation on, Output 0 dB): Auto Gain raised
% a hot bass line to +4.7 dBFS, and Output +3 dB a drum loop to +2.7 dBFS.
if controls.saturationOn
    out = mue.saturate(out, ceilingLin);
end
end
