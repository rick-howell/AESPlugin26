// The band graph of MUE's window: the spectrum of the input, the three bands with their
// Threshold and levels, the Floor and the two crossovers, all moved with the mouse.
//
//   drag inside a band            its Threshold moves by as many dB as the mouse
//   drag a crossover line or peg  the crossover follows the mouse; when it meets the other
//                                 one it pushes it along (never closer than 1 Bark)
//   drag the dashed line          the Floor
//   click a band                  solo: only that band is heard, whatever the Mute switches
//                                 say; a click on the soloed band ends the solo
//
// It repeats +mueview/BandGraph.m of the MATLAB project.
#pragma once

#include <array>
#include <vector>

#include <juce_dsp/juce_dsp.h>
#include <juce_gui_basics/juce_gui_basics.h>

#include "PluginProcessor.h"

namespace mue
{
// Critical-band rate in Bark and back (Traunmueller 1990: z = 26.81 f / (1960 + f) - 0.53).
double hzToBark (double hz);
double barkToHz (double bark);

// The crossover frequencies as the signal path uses them: the knob values moved apart to at
// least 1 Bark and kept inside the usable range (mue.spaceCrossovers in the MATLAB code).
std::array<double, 2> spaceCrossovers (std::array<double, 2> knobHz, double sampleRate);

// Crossovers while one is held by the mouse: the held one stays where it was put and pushes
// the other to keep the least distance (mueview.pushCrossovers in the MATLAB code).
std::array<double, 2> pushCrossovers (std::array<double, 2> hz, int heldIndex);

class BandGraph final : public juce::Component
{
public:
    explicit BandGraph (MueAudioProcessor&);

    // The component is larger than the plot: it also holds the axis lettering and the pegs.
    // This places it so that the plot itself covers plotBounds of the parent.
    void setPlotBounds (juce::Rectangle<int> plotBounds);

    // Called from the window's timer: takes the newest input and levels and repaints.
    void refresh();

    void paint (juce::Graphics&) override;
    void mouseDown (const juce::MouseEvent&) override;
    void mouseDrag (const juce::MouseEvent&) override;
    void mouseUp (const juce::MouseEvent&) override;
    void mouseMove (const juce::MouseEvent&) override;

private:
    enum class DragKind { none, threshold, crossover, floor };

    // Positions on the plot.
    float xOfHz (double hz) const;
    float yOfDb (double db) const;
    double hzOfX (float x) const;
    double dbOfY (float y) const;

    std::array<double, 2> shownCrossovers() const;
    DragKind kindAt (double hz, double db, int& index) const;
    int bandLabelAt (juce::Point<float> point) const;
    void toggleSolo (int band);
    bool isMuted (int band) const;
    juce::String soloNote (int band) const;
    void updateSpectrum();

    void paintBand (juce::Graphics&, int band, double lowHz, double highHz);
    void paintAxes (juce::Graphics&);

    double valueOf (juce::RangedAudioParameter* parameter) const;
    static void setValue (juce::RangedAudioParameter* parameter, double valueInUnits);

    MueAudioProcessor& processor;
    juce::Rectangle<float> plot;                // the plot inside this component

    std::array<juce::RangedAudioParameter*, 3> thresholds {}, mutes {};
    std::array<juce::RangedAudioParameter*, 2> crossovers {};
    juce::RangedAudioParameter* floorParameter = nullptr;

    // Spectrum of the most recent input, in dB at spectrumPoints frequencies.
    static constexpr int fftOrder = 12;         // 4096 samples, 93 ms at 44.1 kHz
    static constexpr int fftSize = 1 << fftOrder;
    juce::dsp::FFT fft { fftOrder };
    std::vector<float> recentInput, fftBuffer, window;
    std::vector<float> spectrumHz, spectrumDb;

    DragKind dragKind = DragKind::none;
    int dragIndex = 0;                          // band or crossover of the drag
    double dragStartMouseDb = 0.0;              // level under the mouse when a Threshold drag began
    double dragStartValueDb = 0.0;              // Threshold when the drag began
    std::array<juce::Rectangle<float>, 3> bandLabelBounds;

    JUCE_DECLARE_NON_COPYABLE_WITH_LEAK_DETECTOR (BandGraph)
};
}
