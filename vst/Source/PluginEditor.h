// MUE's window: the band graph, the main knobs, the analog strip and the advanced section
// that the Advanced button shows and hides. It repeats +mueview/openPanel.m of the MATLAB
// project; the positions and colours are in PanelStyle.h.
#pragma once

#include <memory>
#include <vector>

#include <juce_audio_utils/juce_audio_utils.h>

#include "BandGraph.h"
#include "PanelControls.h"
#include "PluginProcessor.h"

class MueAudioProcessorEditor final : public juce::AudioProcessorEditor,
                                      private juce::Timer
{
public:
    explicit MueAudioProcessorEditor (MueAudioProcessor&);
    ~MueAudioProcessorEditor() override;

    void paint (juce::Graphics&) override;
    void mouseDown (const juce::MouseEvent&) override;

private:
    void timerCallback() override;
    void createMainControls();
    void createAdvancedControls();
    void showAdvanced (bool shouldShow);

    mue::Knob& addKnob (std::vector<std::unique_ptr<mue::ParameterControl>>& group, const char* parameterId,
                        const char* label, const char* unit, bool wholeNumbers, int centreX, int centreY);
    void addSwitch (std::vector<std::unique_ptr<mue::ParameterControl>>& group, const char* parameterId,
                    const char* label, int left, int top, int width, mue::BoxSwitch::Colours colours);
    void addSelector (std::vector<std::unique_ptr<mue::ParameterControl>>& group, const char* parameterId,
                      const char* label, juce::StringArray names, juce::Rectangle<int> field);

    MueAudioProcessor& mueProcessor;
    mue::BandGraph graph;
    std::vector<std::unique_ptr<mue::ParameterControl>> mainControls, advancedControls;
    bool isAdvancedShown = false;

    JUCE_DECLARE_NON_COPYABLE_WITH_LEAK_DETECTOR (MueAudioProcessorEditor)
};
