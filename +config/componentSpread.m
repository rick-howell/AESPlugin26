function s = componentSpread()
%COMPONENTSPREAD Tolerances of the modeled analog parts.
%   s = config.componentSpread() returns the tolerance of each part class.
%   mue.drawComponentSet turns these tolerances into the random deviations
%   of one hardware unit.
%
%   The values below are common tolerance classes, not measurements and not
%   yet taken from a specific datasheet.
%   EXTENSION POINT F27: replace them with values from the chosen
%   datasheets (one table per component type, selected by a dropdown).
%
%   Output:
%     s.resistorTol          relative tolerance of a resistor (0.01 = 1 %)
%     s.capacitorTol         relative tolerance of a capacitor (0.05 = 5 %)
%     s.vbeMismatchMv        mV; base-emitter voltage mismatch of a transistor pair
%     s.gainCellDbPerMv      dB per mV; gain change of an exponential gain
%                            cell per mV of control offset at 300 K
%                            (20*log10(e) / 25.85 mV)
%     s.sigmasPerTolerance   the tolerance is treated as this many standard
%                            deviations; draws beyond it are clipped
%
%   See also mue.drawComponentSet, config.internalValues.

s.resistorTol        = 0.01;
s.capacitorTol       = 0.05;
s.vbeMismatchMv      = 2;
s.gainCellDbPerMv    = 8.686 / 25.85;
s.sigmasPerTolerance = 3;
end
