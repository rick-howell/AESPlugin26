function state = resetState(state, fs)
%RESETSTATE Clears MUE's memory for a new sample rate or a restart of playback.
%   state = mue.resetState(state, fs) clears every filter and detector
%   memory and redesigns the filters that depend on the sample rate. The
%   random generator state is kept, so the temperature drift does not
%   repeat the same sequence after every restart.
%
%   Inputs:
%     state   struct from mue.initState
%     fs      new sample rate in Hz
%
%   Output:
%     state   cleared struct with the same field sizes
%
%   See also mue.initState.

seed = state.seed;
numChannels = size(state.loop, 2);
numBands = size(state.loop, 3);
state = mue.initState(numBands, numChannels, fs);
state.seed = seed;
end
