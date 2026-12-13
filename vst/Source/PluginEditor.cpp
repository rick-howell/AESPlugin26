#include "PluginEditor.h"

#include "PanelStyle.h"

namespace layout = mue::style::layout;
namespace style = mue::style;

namespace
{
// Remembered with the plug-in's settings, so that a reopened window looks as it was left.
const juce::Identifier advancedShownId ("advancedShown");
}

//==============================================================================
MueAudioProcessorEditor::MueAudioProcessorEditor (MueAudioProcessor& processor)
    : AudioProcessorEditor (processor), mueProcessor (processor), graph (processor)
{
    addAndMakeVisible (graph);
    graph.setPlotBounds (layout::graph);
    createMainControls();
    createAdvancedControls();

    showAdvanced ((bool) mueProcessor.parameters.state.getProperty (advancedShownId, false));
    startTimerHz (style::refreshHz);
}

MueAudioProcessorEditor::~MueAudioProcessorEditor()
{
    stopTimer();
}

//==============================================================================
mue::Knob& MueAudioProcessorEditor::addKnob (std::vector<std::unique_ptr<mue::ParameterControl>>& group,
                                             const char* parameterId, const char* label, const char* unit,
                                             bool wholeNumbers, int centreX, int centreY)
{
    auto knob = std::make_unique<mue::Knob> (*mueProcessor.parameters.getParameter (parameterId), label, unit, wholeNumbers);
    knob->setCentre ({ centreX, centreY });
    addAndMakeVisible (*knob);
    auto& reference = *knob;
    group.push_back (std::move (knob));
    return reference;
}

void MueAudioProcessorEditor::addSwitch (std::vector<std::unique_ptr<mue::ParameterControl>>& group,
                                         const char* parameterId, const char* label, int left, int top, int width,
                                         mue::BoxSwitch::Colours colours)
{
    auto boxSwitch = std::make_unique<mue::BoxSwitch> (*mueProcessor.parameters.getParameter (parameterId), label, colours);
    // left and top are the corner of the box; the component is a little taller, so that a
    // click just above or below the box still counts.
    boxSwitch->setBounds (left - 1, top - 4, width, (int) style::boxSize + 8);
    addAndMakeVisible (*boxSwitch);
    group.push_back (std::move (boxSwitch));
}

void MueAudioProcessorEditor::addSelector (std::vector<std::unique_ptr<mue::ParameterControl>>& group,
                                           const char* parameterId, const char* label, juce::StringArray names,
                                           juce::Rectangle<int> field)
{
    auto selector = std::make_unique<mue::Selector> (*mueProcessor.parameters.getParameter (parameterId), label, std::move (names));
    selector->setBounds (field.withTop (field.getY() - mue::Selector::labelHeight));
    addAndMakeVisible (*selector);
    group.push_back (std::move (selector));
}

// The controls that are always shown: main knobs, Bypass and the analog switches.
void MueAudioProcessorEditor::createMainControls()
{
    const int y = layout::mainKnobY;
    addKnob (mainControls, "UpwardRatio",   "Upward",   ":1", true,  layout::knobX[0], y);
    addKnob (mainControls, "DownwardRatio", "Downward", ":1", true,  layout::knobX[1], y);
    addKnob (mainControls, "AttackMs",      "Attack",   "ms", false, layout::knobX[2], y);
    addKnob (mainControls, "ReleaseMs",     "Release",  "ms", false, layout::knobX[3], y);
    addKnob (mainControls, "OutputGainDb",  "Output",   "dB", false, layout::knobX[4], y);

    const mue::BoxSwitch::Colours faceColours { style::ink, style::accent, style::boxOff };
    addSwitch (mainControls, "Bypass", "Bypass", layout::bypassX, layout::titleY - (int) style::boxSize / 2, 92, faceColours);

    const mue::BoxSwitch::Colours analogColours { style::analogInk, style::analogLit, style::analogOff };
    const char* const ids[4]    = { "Saturation", "ComponentVariation", "LRMismatch", "TempComp" };
    const char* const labels[4] = { "Saturation", "Part Variation", "L/R Mismatch", "Temp Comp" };
    for (int k = 0; k < 4; ++k)
        addSwitch (mainControls, ids[k], labels[k], layout::analogSwitchX[k], layout::analogSwitchY, 136, analogColours);
}

// The controls of the advanced section.
void MueAudioProcessorEditor::createAdvancedControls()
{
    const int y = layout::advancedKnobY;
    addKnob (advancedControls, "LowGainDb",  "Low Gain",     "dB", false, layout::knobX[0], y);
    addKnob (advancedControls, "MidGainDb",  "Mid Gain",     "dB", false, layout::knobX[1], y);
    addKnob (advancedControls, "HighGainDb", "High Gain",    "dB", false, layout::knobX[2], y);
    addKnob (advancedControls, "XoverP1",    "P1 Res (SVF)", "Q",  false, layout::knobX[3], y);
    addKnob (advancedControls, "XoverP2",    "P2 Res (SVF)", "Q",  false, layout::knobX[4], y);

    addSelector (advancedControls, "XoverType", "Xover Type", { "LR 24 dB/oct", "SVF 12 dB/oct" },
                 { 34, layout::selectorY, 150, layout::selectorHeight });
    addSelector (advancedControls, "Weighting", "Weighting", { "K-weighted", "flat RMS" },
                 { 204, layout::selectorY, 130, layout::selectorHeight });

    const mue::BoxSwitch::Colours faceColours { style::ink, style::accent, style::boxOff };
    addSwitch (advancedControls, "AutoGain", "Auto Gain", 372, layout::selectorY + 5, 112, faceColours);
    addSwitch (advancedControls, "LowMute",  "Low Mute",  34,  layout::muteY, 112, faceColours);
    addSwitch (advancedControls, "MidMute",  "Mid Mute",  160, layout::muteY, 112, faceColours);
    addSwitch (advancedControls, "HighMute", "High Mute", 286, layout::muteY, 112, faceColours);
    addSwitch (advancedControls, "MlFloor",  "ML Floor",  412, layout::muteY, 112, faceColours);
}

// Shows or hides the advanced section; the window grows downward.
void MueAudioProcessorEditor::showAdvanced (bool shouldShow)
{
    isAdvancedShown = shouldShow;
    mueProcessor.parameters.state.setProperty (advancedShownId, shouldShow, nullptr);
    for (auto& control : advancedControls)
        control->setVisible (shouldShow);
    setSize (layout::width, shouldShow ? layout::advancedHeight : layout::mainHeight);
    repaint();
}

void MueAudioProcessorEditor::mouseDown (const juce::MouseEvent& event)
{
    if (layout::advancedButton.contains (event.getPosition()))
        showAdvanced (! isAdvancedShown);
}

void MueAudioProcessorEditor::timerCallback()
{
    graph.refresh();
    for (auto& control : mainControls)      control->refresh();
    for (auto& control : advancedControls)  control->refresh();
}

//==============================================================================
// The fixed lettering of the panel, the analog strip and the Advanced button.
void MueAudioProcessorEditor::paint (juce::Graphics& g)
{
    g.fillAll (style::face);

    g.setColour (style::ink);
    g.setFont (style::titleFont());
    g.drawText ("MUE", layout::margin + 8, layout::titleY - 18, 120, 36, juce::Justification::centredLeft);
    g.setColour (style::dimInk);
    g.setFont (style::labelFont());
    g.drawText ("MULTIBAND UTILITY ENGINE", 120, layout::titleY - 10, layout::bypassX - 16 - 120, 20,
                juce::Justification::centredRight);
    g.setFont (style::labelFont (10.5f));
    g.drawText ("drag in a band: threshold  -  click a band's name: solo  -  drag a line: crossover  -  dashed: floor",
                0, layout::hintY - 8, layout::width, 16, juce::Justification::centred);

    // Analog strip: rust-brown plate with brass lettering and a rivet in each corner.
    const auto strip = layout::analog.toFloat();
    g.setColour (style::analogFace);
    g.fillRoundedRectangle (strip, 6.0f);
    g.setColour (style::rivet);
    g.drawRoundedRectangle (strip, 6.0f, 1.5f);
    g.setColour (style::analogInk);
    g.setFont (style::labelFont (12.5f));
    g.drawText ("ANALOG", layout::analog.getX() + 18, layout::analog.getY() + 9, 100, 18, juce::Justification::centredLeft);
    const float rivetInset = 9.0f;
    for (float x : { strip.getX() + rivetInset, strip.getRight() - rivetInset })
        for (float y : { strip.getY() + rivetInset, strip.getBottom() - rivetInset })
        {
            g.setColour (style::rivet);
            g.fillEllipse (juce::Rectangle<float> (6.0f, 6.0f).withCentre ({ x, y }));
            g.setColour (style::analogOff);
            g.drawEllipse (juce::Rectangle<float> (6.0f, 6.0f).withCentre ({ x, y }), 1.0f);
        }

    // Advanced button.
    const auto button = layout::advancedButton.toFloat();
    g.setColour (style::ink);
    g.drawRoundedRectangle (button, 0.4f * button.getHeight(), 1.2f);
    g.setFont (style::labelFont());
    g.drawText (isAdvancedShown ? "ADVANCED  -" : "ADVANCED  +", layout::advancedButton, juce::Justification::centred);

    if (isAdvancedShown)
    {
        g.setColour (style::frame);
        g.drawRoundedRectangle (layout::advancedFrame.toFloat(), 8.0f, 1.0f);
    }
}
