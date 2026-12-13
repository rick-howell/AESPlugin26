// The three kinds of controls on MUE's window, drawn by the window itself: a knob, an
// on/off switch (a box that is filled when on) and a selector (a field that steps through
// named choices). Each is connected to one plug-in parameter; the host sees every change
// and can automate it.
#pragma once

#include <juce_audio_processors/juce_audio_processors.h>
#include <juce_gui_basics/juce_gui_basics.h>

#include "PanelStyle.h"

namespace mue
{
//==============================================================================
// Common part: holds the parameter and repaints when its value changes.
class ParameterControl : public juce::Component
{
public:
    explicit ParameterControl (juce::RangedAudioParameter& parameterToUse);

    // Called from the window's timer: repaints when the parameter has moved (also when the
    // host or the graph moved it).
    void refresh();

protected:
    float getPosition() const                   { return parameter.getValue(); }    // 0..1
    float getValueInUnits() const               { return parameter.convertFrom0to1 (parameter.getValue()); }
    void setPositionFromUser (float newPosition);   // one step of a change by the mouse

    juce::RangedAudioParameter& parameter;

private:
    float shownPosition = -1.0f;
};

//==============================================================================
// A rotary knob. It is grabbed anywhere on its face: press, then move the mouse up to raise
// the value and down to lower it (Shift for fine steps). A double-click sets the default
// value; the mouse wheel also turns it.
class Knob final : public ParameterControl
{
public:
    Knob (juce::RangedAudioParameter& parameterToUse, juce::String labelText, juce::String unitText,
          bool wholeNumbers);

    // Places the knob so that its centre is at this point of the parent.
    void setCentre (juce::Point<int> centre);

    void paint (juce::Graphics&) override;
    void mouseDown (const juce::MouseEvent&) override;
    void mouseDrag (const juce::MouseEvent&) override;
    void mouseUp (const juce::MouseEvent&) override;
    void mouseDoubleClick (const juce::MouseEvent&) override;
    void mouseWheelMove (const juce::MouseEvent&, const juce::MouseWheelDetails&) override;

private:
    juce::String label, unit;
    bool showsWholeNumbers;
    float dragStartPosition = 0.0f;     // 0..1; knob position when the drag began
};

//==============================================================================
// An on/off switch: a box that is filled when on and empty when off, with its label to the
// right. A click on the box or the label changes it.
class BoxSwitch final : public ParameterControl
{
public:
    struct Colours { juce::Colour ink, lit, off; };

    BoxSwitch (juce::RangedAudioParameter& parameterToUse, juce::String labelText, Colours coloursToUse);

    void paint (juce::Graphics&) override;
    void mouseDown (const juce::MouseEvent&) override;

private:
    juce::String label;
    Colours colours;
};

//==============================================================================
// A choice between a few named settings: a dark field that shows the present choice, with a
// label above it. Each click moves on to the next choice; after the last comes the first.
class Selector final : public ParameterControl
{
public:
    Selector (juce::RangedAudioParameter& parameterToUse, juce::String labelText, juce::StringArray choiceNames);

    void paint (juce::Graphics&) override;
    void mouseDown (const juce::MouseEvent&) override;

    static constexpr int labelHeight = 18;      // pixels above the field for the label

private:
    int presentIndex() const;

    juce::String label;
    juce::StringArray names;
};
}
