classdef MueXoverType < int32
%MUEXOVERTYPE Crossover types of the MUE plug-in (Xover Type control).
%   LinkwitzRiley24   24 dB/octave; the bands add back to a flat magnitude
%   StateVariable12   12 dB/octave, resonant (P1 and P2 set the resonance)
%
%   The numbers are the xoverType codes that mue.designCrossover expects.
%   EXTENSION POINT F37: add new types here and in mue.designCrossover.
%
%   See also MUE, mue.designCrossover.
    enumeration
        LinkwitzRiley24 (1)
        StateVariable12 (2)
    end
end
