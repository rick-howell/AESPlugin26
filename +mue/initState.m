function state = initState(numBands, numChannels, fs)
%INITSTATE Creates the memory that MUE keeps between audio frames.
%   state = mue.initState(numBands, numChannels, fs) returns every value
%   that must survive from one frame to the next, all cleared.
%
%   Inputs:
%     numBands      number of bands
%     numChannels   number of channels
%     fs            sample rate in Hz
%
%   Output:
%     state.fs               sample rate in Hz
%     state.xover            crossover filter memory (see mue.splitBands)
%     state.sidechainXover   the same for the sidechain signal
%     state.loop             detector and gain loop memory,
%                            size [8, numChannels, numBands] (see mue.runGainLoop)
%     state.floor            floor detector memory,
%                            size [3, numChannels, numBands] (see mue.computeFloor)
%     state.driftC           temperature offset in degC (see mue.stepDrift)
%     state.seed             random generator state (see mue.randomNormal)
%     state.weightB, state.weightA   K-weighting biquads for this sample rate
%     state.autoGain         loudness measurement memory (see mue.applyAutoGain)
%
%   The sizes never change after creation, which code generation requires.
%   Every value is prepared in a local variable first, because code
%   generation does not allow a struct to gain fields after it has been read.
%
%   See also mue.resetState, mue.processFrame.

numStages = numBands - 1;

xover.lp = zeros(2, 2, numStages, numChannels);
xover.hp = zeros(2, 2, numStages, numChannels);
xover.ap = zeros(2, numStages, numStages, numChannels);

loopMemory = zeros(8, numChannels, numBands);
loopMemory(8, :, :) = -120;         % smoothed level starts at silence (dB)

floorMemory = zeros(3, numChannels, numBands);
floorMemory(2, :, :) = -120;        % previous level starts at silence (dB)

[weightB, weightA] = mue.designKWeighting(fs);

autoGain.zIn = zeros(2, 2, numChannels);
autoGain.zOut = zeros(2, 2, numChannels);
autoGain.smoothIn = 0;
autoGain.smoothOut = 0;

state.fs = fs;
state.xover = xover;
state.sidechainXover = xover;
state.loop = loopMemory;
state.floor = floorMemory;
state.driftC = 0;
state.seed = 1;
state.weightB = weightB;
state.weightA = weightA;
state.autoGain = autoGain;
end
