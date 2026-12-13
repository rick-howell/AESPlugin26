function p = makeFloorParams(controls, fs)
%MAKEFLOORPARAMS Turns the Floor knob and internal values into floor coefficients.
%   p = mue.makeFloorParams(controls, fs)
%
%   Inputs:
%     controls   struct of control values (see MUE.m, method getControls);
%                read here: floorDb (dB) and mlFloorOn (logical)
%     fs         sample rate in Hz
%
%   Output:
%     p          struct, see mue.computeFloor
%
%   See also mue.computeFloor, config.internalValues.

internal = coder.const(config.internalValues());

p.floorDb        = controls.floorDb;
p.kneeDb         = internal.floorKneeDb;
p.expansionRatio = internal.floorExpansionRatio;
p.maxCutDb       = internal.maxFloorCutDb;

% One-pole coefficients from time constants in ms (see mue.makeLoopParams).
p.attackCoeff  = 1 - exp(-1 / (internal.floorAttackMs    * 1e-3 * fs));
p.releaseCoeff = 1 - exp(-1 / (internal.floorReleaseMs   * 1e-3 * fs));
p.slopeCoeff   = 1 - exp(-1 / (internal.slopeSmoothingMs * 1e-3 * fs));
p.fs = fs;

% The classifier acts when the team has enabled it (internal value) and
% the user has left the ML Floor switch on.
p.classifierOn      = internal.tailClassifierOn && controls.mlFloorOn;
p.classifierWeights = internal.tailClassifierWeights;
end
