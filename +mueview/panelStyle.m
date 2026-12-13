function style = panelStyle()
%PANELSTYLE Colours, fonts, sizes and timing of MUE's panel window.
%   style = mueview.panelStyle() returns every value that decides how the
%   panel looks and reacts, so that the look can be changed in one place.
%
%   Output:
%     style   struct; colours are RGB triplets (0..1), lengths are pixels
%             unless a comment gives another unit
%
%   The look: a light, plain panel face with dark controls and a dark
%   display window, and a rust-brown strip with brass lettering for the
%   controls of the modeled analog parts. The colours are the team's own.
%
%   See also mueview.openPanel, mueview.BandGraph, mueview.Knob.

% --- Panel face ------------------------------------------------------------
style.faceColor      = [0.88 0.86 0.80];    % bone
style.inkColor       = [0.13 0.13 0.14];    % lettering on the face
style.dimInkColor    = [0.42 0.41 0.38];    % secondary lettering
style.accentColor    = [0.82 0.42 0.12];    % value arcs and lit switches
style.frameColor     = [0.55 0.53 0.48];    % thin frames of sections
style.fontName       = 'Helvetica';
style.valueFontName  = 'FixedWidth';
style.labelFontSize  = 8.5;                 % points
style.valueFontSize  = 9;                   % points
style.titleFontSize  = 22;                  % points

% --- Knobs -----------------------------------------------------------------
style.knobColor        = [0.16 0.16 0.17];
style.knobCapColor     = [0.24 0.24 0.25];
style.knobPointerColor = [0.92 0.90 0.84];
style.knobTrackColor   = [0.70 0.68 0.63];  % unlit part of the arc around a knob
style.knobSweepDeg     = 270;               % degrees between the two end stops
style.knobDragPixels   = 180;               % mouse travel for the whole range

% --- Box switches and selectors --------------------------------------------
style.boxSize          = 16;                % side of a switch box
style.boxOffColor      = [0.80 0.78 0.72];
style.selectorColor    = [0.16 0.16 0.17];
style.selectorInkColor = [0.92 0.90 0.84];

% --- Analog strip -----------------------------------------------------------
style.analogFaceColor  = [0.36 0.22 0.14];  % rust brown
style.analogInkColor   = [0.84 0.70 0.42];  % brass
style.analogLitColor   = [0.95 0.72 0.25];  % lit switch on the strip
style.analogOffColor   = [0.24 0.15 0.10];
style.rivetColor       = [0.62 0.50 0.30];

% --- Band graph -------------------------------------------------------------
style.graphColor       = [0.12 0.12 0.13];
style.graphTextColor   = [0.86 0.84 0.78];
style.graphGridColor   = [0.45 0.44 0.42];
style.spectrumColor    = [0.80 0.80 0.78];
style.floorColor       = [0.62 0.60 0.56];
style.xoverColor       = [0.93 0.90 0.82];
% One colour per band, low to high: copper, bone, steel blue.
style.bandColors       = [0.82 0.50 0.24; 0.84 0.80 0.66; 0.42 0.62 0.80];
style.bandTint         = 0.10;      % share of the band colour in a band's area
style.levelTint        = 0.34;      % share of the band colour in the filled level of a band
                                    % (the rest is the graph's background; the areas are
                                    % drawn opaque, because see-through areas redraw slowly)
style.levelLimitsDb    = [-96 0];   % dBFS; range of the level axis
style.spectrumHz       = logspace(log10(20), log10(20000), 120);   % Hz; points of the spectrum line
style.spectrumWidthOct = 1/3;       % octaves; width of the band around each point
style.spectrumSamples  = 4096;      % samples; the spectrum is taken from this many of the
                                    % most recent input samples (93 ms at 44.1 kHz). Fewer
                                    % samples follow the music faster; more samples draw
                                    % the lowest frequencies more exactly.
style.grabWidthOct     = 0.15;      % octaves; a click this close to a crossover line grabs it
style.grabHeightDb     = 1.5;       % dB; a click this close to the Floor line grabs it
style.labelOffsetDb    = 2.5;       % dB; distance of a label above its line

% --- Timing -----------------------------------------------------------------
style.refreshPeriodS   = 0.05;      % s; time between two redraws. A redraw takes about
                                    % 12 ms, so this uses about a quarter of the time;
                                    % with the compiled audio math (scripts/
                                    % buildFastProcess.m) that leaves enough for the audio.
end
