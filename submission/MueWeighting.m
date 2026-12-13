classdef MueWeighting < int32
%MUEWEIGHTING Detector weightings of the MUE plug-in (Weighting control).
%   KWeighted   K-weighting before the level measurement, the weighting
%               that LUFS loudness uses (ITU-R BS.1770)
%   FlatRMS     no weighting; plain mean-square (RMS) level
%
%   The numbers are the weighting codes that mue.makeLoopParams expects.
%   EXTENSION POINT F30: add level-dependent equal-loudness weighting here
%   and in mue.makeLoopParams.
%
%   See also MUE, mue.designKWeighting.
    enumeration
        KWeighted (1)
        FlatRMS   (2)
    end
end
