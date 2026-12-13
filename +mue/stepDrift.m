function [driftC, seed] = stepDrift(driftC, seed, elapsedS, tempCompOn)
%STEPDRIFT Slow random temperature offset of the modeled circuit.
%   [driftC, seed] = mue.stepDrift(driftC, seed, elapsedS, tempCompOn)
%   advances the temperature offset by one audio frame.
%
%   Inputs:
%     driftC       temperature offset from nominal in degC (state)
%     seed         generator state for mue.randomNormal
%     elapsedS     duration of the frame in seconds
%     tempCompOn   true: the circuit is temperature compensated, the offset
%                  is held at 0
%
%   Outputs:
%     driftC   new temperature offset in degC
%     seed     generator state after the draw
%
%   Model: a mean-reverting random walk (Ornstein-Uhlenbeck process) with
%   time constant config.internalValues().driftTimeConstantS and standard
%   deviation driftStdC. mue.makeLoopParams turns the offset into a change
%   of loop gain (a transistor's transconductance falls as absolute
%   temperature rises) and a shift of Threshold. This is a simplified thermal
%   model with assumed values, not a measurement.
%
%   EXTENSION POINT F19: per-band or per-channel temperatures, and warm-up
%   after the plug-in starts, go here.
%
%   See also mue.makeLoopParams, mue.randomNormal.

if tempCompOn
    driftC = 0;
else
    internal = coder.const(config.internalValues());
    step = min(elapsedS / internal.driftTimeConstantS, 1);
    [noise, seed] = mue.randomNormal(seed, 1, 3);
    driftC = driftC * (1 - step) + internal.driftStdC * sqrt(2 * step) * noise(1);
end
end
