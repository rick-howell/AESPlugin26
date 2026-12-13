// Colours and sizes of MUE's window in one place, so that the look is changed here and
// not inside the drawing code. They repeat +mueview/panelStyle.m and panelLayout in
// +mueview/openPanel.m of the MATLAB project, so that both panels look the same.
#pragma once

#include <juce_gui_basics/juce_gui_basics.h>

namespace mue::style
{
inline juce::Colour rgb (float r, float g, float b)   { return juce::Colour::fromFloatRGBA (r, g, b, 1.0f); }

// --- Face of the panel ---
inline const juce::Colour face        = rgb (0.88f, 0.86f, 0.80f);   // bone
inline const juce::Colour ink         = rgb (0.13f, 0.13f, 0.14f);   // lettering on the face
inline const juce::Colour dimInk      = rgb (0.42f, 0.41f, 0.38f);   // secondary lettering
inline const juce::Colour accent      = rgb (0.82f, 0.42f, 0.12f);   // value arcs and lit switches
inline const juce::Colour frame       = rgb (0.55f, 0.53f, 0.48f);   // thin frames of sections

// --- Knobs ---
inline const juce::Colour knobBody    = rgb (0.16f, 0.16f, 0.17f);
inline const juce::Colour knobCap     = rgb (0.24f, 0.24f, 0.25f);
inline const juce::Colour knobPointer = rgb (0.92f, 0.90f, 0.84f);
inline const juce::Colour knobTrack   = rgb (0.70f, 0.68f, 0.63f);   // unlit part of the arc
inline constexpr float knobSweepDeg   = 270.0f;                      // degrees between the end stops
inline constexpr float knobDragPixels = 180.0f;                      // mouse travel for the whole range
inline constexpr float knobRadius     = 26.0f;

// --- Box switches and selectors ---
inline constexpr float boxSize        = 16.0f;                       // side of a switch box
inline const juce::Colour boxOff      = rgb (0.80f, 0.78f, 0.72f);
inline const juce::Colour selector    = rgb (0.16f, 0.16f, 0.17f);
inline const juce::Colour selectorInk = rgb (0.92f, 0.90f, 0.84f);

// --- Analog strip ---
inline const juce::Colour analogFace  = rgb (0.36f, 0.22f, 0.14f);   // rust brown
inline const juce::Colour analogInk   = rgb (0.84f, 0.70f, 0.42f);   // brass
inline const juce::Colour analogLit   = rgb (0.95f, 0.72f, 0.25f);   // lit switch on the strip
inline const juce::Colour analogOff   = rgb (0.24f, 0.15f, 0.10f);
inline const juce::Colour rivet       = rgb (0.62f, 0.50f, 0.30f);

// --- Band graph ---
inline const juce::Colour graphBack   = rgb (0.12f, 0.12f, 0.13f);
inline const juce::Colour graphText   = rgb (0.86f, 0.84f, 0.78f);
inline const juce::Colour graphGrid   = rgb (0.45f, 0.44f, 0.42f);
inline const juce::Colour spectrum    = rgb (0.80f, 0.80f, 0.78f);
inline const juce::Colour floorLine   = rgb (0.62f, 0.60f, 0.56f);
inline const juce::Colour xoverLine   = rgb (0.93f, 0.90f, 0.82f);
// One colour per band, low to high: copper, bone, steel blue.
inline const juce::Colour bandColours[3] = { rgb (0.82f, 0.50f, 0.24f), rgb (0.84f, 0.80f, 0.66f), rgb (0.42f, 0.62f, 0.80f) };
inline constexpr float bandTint        = 0.10f;     // share of the band colour in a band's area
inline constexpr float levelTint       = 0.34f;     // share of the band colour in its filled level
inline constexpr float levelBottomDb   = -96.0f;    // dBFS; lower end of the level axis
inline constexpr float levelTopDb      = 0.0f;      // dBFS; upper end
inline constexpr int   spectrumPoints  = 120;       // points of the spectrum line, 20 Hz to 20 kHz
inline constexpr float spectrumWidthOct = 1.0f / 3.0f;  // octaves; width of the band around each point
inline constexpr float grabWidthOct    = 0.15f;     // octaves; a click this close to a crossover grabs it
inline constexpr float grabHeightDb    = 1.5f;      // dB; a click this close to the Floor line grabs it
inline constexpr float labelOffsetDb   = 2.5f;      // dB; distance of a label above its line

// --- Lettering ---
inline juce::Font labelFont (float height = 11.5f)  { return juce::Font (juce::FontOptions (height, juce::Font::bold)); }
inline juce::Font valueFont (float height = 12.0f)
{
    return juce::Font (juce::FontOptions (juce::Font::getDefaultMonospacedFontName(), height, juce::Font::plain));
}
inline juce::Font titleFont()                       { return juce::Font (juce::FontOptions (30.0f, juce::Font::bold)); }

// --- Timing ---
inline constexpr int refreshHz = 30;                // redraws of the graph per second

// --- Layout, in pixels at 100 % size; y is counted from the upper edge ---
namespace layout
{
inline constexpr int width          = 540;
inline constexpr int mainHeight     = 624;          // height without the advanced section
inline constexpr int advancedHeight = 872;          // height with it
inline constexpr int margin         = 16;
inline constexpr int titleY         = 32;
inline constexpr int bypassX        = 436;          // left edge of the Bypass switch, upper right
inline const juce::Rectangle<int> graph          { 64, 70, 452, 250 };
inline constexpr int hintY          = 356;
inline constexpr int knobX[5]       = { 66, 168, 270, 372, 474 };   // centres of the five knob columns
inline constexpr int mainKnobY      = 432;
inline const juce::Rectangle<int> analog         { 16, 498, 508, 74 };
inline constexpr int analogSwitchY  = 540;
inline constexpr int analogSwitchX[4] = { 34, 152, 292, 416 };
inline const juce::Rectangle<int> advancedButton { 200, 584, 140, 26 };
inline const juce::Rectangle<int> advancedFrame  { 16, 624, 508, 232 };
inline constexpr int advancedKnobY  = 700;
inline constexpr int selectorY      = 782;
inline constexpr int selectorHeight = 26;
inline constexpr int muteY          = 826;
}
}
