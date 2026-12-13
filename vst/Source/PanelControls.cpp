#include "PanelControls.h"

#include <cmath>

namespace mue
{
//==============================================================================
ParameterControl::ParameterControl (juce::RangedAudioParameter& parameterToUse)
    : parameter (parameterToUse)
{
}

void ParameterControl::refresh()
{
    const float position = parameter.getValue();
    if (position != shownPosition)
    {
        shownPosition = position;
        repaint();
    }
}

void ParameterControl::setPositionFromUser (float newPosition)
{
    parameter.setValueNotifyingHost (juce::jlimit (0.0f, 1.0f, newPosition));
    refresh();
}

//==============================================================================
namespace
{
// Size of a knob's component around its centre: room for the arc, the label above and the
// value below.
constexpr int knobBoxWidth = 96;
constexpr int knobBoxHeight = 116;
constexpr float knobCentreY = 58.0f;

// Point on a circle; the angle is counted counterclockwise from the direction to the right,
// and the screen's y axis points downward.
juce::Point<float> pointOnCircle (juce::Point<float> centre, float radius, float angleDeg)
{
    const float angle = juce::degreesToRadians (angleDeg);
    return { centre.x + radius * std::cos (angle), centre.y - radius * std::sin (angle) };
}

// Arc of a circle from one angle to another, in the same angle convention.
juce::Path arcPath (juce::Point<float> centre, float radius, float fromDeg, float toDeg)
{
    juce::Path path;
    const int numSteps = 48;
    for (int i = 0; i <= numSteps; ++i)
    {
        const auto point = pointOnCircle (centre, radius, juce::jmap ((float) i / numSteps, fromDeg, toDeg));
        if (i == 0)  path.startNewSubPath (point);
        else         path.lineTo (point);
    }
    return path;
}
}

Knob::Knob (juce::RangedAudioParameter& parameterToUse, juce::String labelText, juce::String unitText,
            bool wholeNumbers)
    : ParameterControl (parameterToUse), label (std::move (labelText)), unit (std::move (unitText)),
      showsWholeNumbers (wholeNumbers)
{
    setSize (knobBoxWidth, knobBoxHeight);
}

void Knob::setCentre (juce::Point<int> centre)
{
    setTopLeftPosition (centre.x - knobBoxWidth / 2, centre.y - (int) knobCentreY);
}

void Knob::paint (juce::Graphics& g)
{
    const juce::Point<float> centre (knobBoxWidth / 2.0f, knobCentreY);
    const float radius = style::knobRadius;
    // Angle of the lower left end stop; the knob turns clockwise from there.
    const float startDeg = 90.0f + style::knobSweepDeg / 2.0f;
    const float angleDeg = startDeg - style::knobSweepDeg * getPosition();
    const juce::PathStrokeType arcStroke (2.5f, juce::PathStrokeType::curved, juce::PathStrokeType::rounded);

    g.setColour (style::knobTrack);
    g.strokePath (arcPath (centre, 1.22f * radius, startDeg, startDeg - style::knobSweepDeg), arcStroke);
    g.setColour (style::accent);
    g.strokePath (arcPath (centre, 1.22f * radius, startDeg, angleDeg), arcStroke);

    g.setColour (style::knobBody);
    g.fillEllipse (juce::Rectangle<float> (2.0f * radius, 2.0f * radius).withCentre (centre));
    g.setColour (style::knobCap);
    g.fillEllipse (juce::Rectangle<float> (1.48f * radius, 1.48f * radius).withCentre (centre));
    g.setColour (style::knobPointer);
    g.drawLine ({ pointOnCircle (centre, 0.30f * radius, angleDeg), pointOnCircle (centre, 0.92f * radius, angleDeg) }, 2.5f);

    g.setColour (style::ink);
    g.setFont (style::labelFont());
    g.drawText (label.toUpperCase(), 0, 0, knobBoxWidth, 16, juce::Justification::centred);

    // The value with three significant digits and its unit.
    const float value = getValueInUnits();
    const juce::String valueText = showsWholeNumbers ? juce::String (juce::roundToInt (value))
                                                     : juce::String::toDecimalStringWithSignificantFigures (value, 3);
    g.setFont (style::valueFont());
    g.drawText (valueText + " " + unit, 0, knobBoxHeight - 18, knobBoxWidth, 16, juce::Justification::centred);
}

void Knob::mouseDown (const juce::MouseEvent&)
{
    dragStartPosition = getPosition();
    parameter.beginChangeGesture();
}

void Knob::mouseDrag (const juce::MouseEvent& event)
{
    // A mouse that moves up has a smaller y and raises the value.
    const float movedUp = (float) -event.getDistanceFromDragStartY();
    const float travel = event.mods.isShiftDown() ? 4.0f * style::knobDragPixels : style::knobDragPixels;
    setPositionFromUser (dragStartPosition + movedUp / travel);
}

void Knob::mouseUp (const juce::MouseEvent&)
{
    parameter.endChangeGesture();
}

void Knob::mouseDoubleClick (const juce::MouseEvent&)
{
    parameter.beginChangeGesture();
    setPositionFromUser (parameter.getDefaultValue());
    parameter.endChangeGesture();
}

void Knob::mouseWheelMove (const juce::MouseEvent&, const juce::MouseWheelDetails& wheel)
{
    parameter.beginChangeGesture();
    setPositionFromUser (getPosition() + 0.25f * wheel.deltaY);
    parameter.endChangeGesture();
}

//==============================================================================
BoxSwitch::BoxSwitch (juce::RangedAudioParameter& parameterToUse, juce::String labelText, Colours coloursToUse)
    : ParameterControl (parameterToUse), label (std::move (labelText)), colours (coloursToUse)
{
}

void BoxSwitch::paint (juce::Graphics& g)
{
    const bool isOn = getPosition() >= 0.5f;
    const auto box = juce::Rectangle<float> (style::boxSize, style::boxSize)
                         .withPosition (1.0f, (getHeight() - style::boxSize) / 2.0f);
    g.setColour (isOn ? colours.lit : colours.off);
    g.fillRect (box);
    g.setColour (colours.ink);
    g.drawRect (box, 1.5f);
    g.setFont (style::labelFont());
    g.drawText (label.toUpperCase(), (int) (box.getRight() + 8.0f), 0, getWidth(), getHeight(),
                juce::Justification::centredLeft);
}

void BoxSwitch::mouseDown (const juce::MouseEvent&)
{
    parameter.beginChangeGesture();
    setPositionFromUser (getPosition() >= 0.5f ? 0.0f : 1.0f);
    parameter.endChangeGesture();
}

//==============================================================================
Selector::Selector (juce::RangedAudioParameter& parameterToUse, juce::String labelText, juce::StringArray choiceNames)
    : ParameterControl (parameterToUse), label (std::move (labelText)), names (std::move (choiceNames))
{
}

int Selector::presentIndex() const
{
    return juce::jlimit (0, names.size() - 1, juce::roundToInt (getValueInUnits()));
}

void Selector::paint (juce::Graphics& g)
{
    g.setColour (style::ink);
    g.setFont (style::labelFont());
    g.drawText (label.toUpperCase(), 0, 0, getWidth(), labelHeight - 4, juce::Justification::centred);

    const auto field = getLocalBounds().withTrimmedTop (labelHeight).toFloat();
    g.setColour (style::selector);
    g.fillRoundedRectangle (field, 0.25f * field.getHeight());
    g.setColour (style::selectorInk);
    g.setFont (style::valueFont());
    g.drawText (names[presentIndex()], field, juce::Justification::centred);
}

void Selector::mouseDown (const juce::MouseEvent&)
{
    const int nextIndex = (presentIndex() + 1) % names.size();
    parameter.beginChangeGesture();
    setPositionFromUser (parameter.convertTo0to1 ((float) nextIndex));
    parameter.endChangeGesture();
}
}
