#include "BandGraph.h"

#include <cmath>

#include "PanelStyle.h"

namespace mue
{
namespace
{
// Ranges of the controls that the graph moves; they repeat MUE.m.
constexpr double lowestHz = 20.0, highestHz = 20000.0;
constexpr double thresholdLowestDb = -60.0, thresholdHighestDb = 0.0;
constexpr double floorLowestDb = -90.0, floorHighestDb = -20.0;

// Design values of the signal path (config.internalValues in the MATLAB code).
constexpr double minXoverGapBark = 1.0;         // least distance between the crossovers
constexpr double minXoverHz = 10.0;             // lowest crossover frequency the path uses
constexpr double maxXoverFractionOfFs = 0.45;   // highest, as a fraction of the sample rate

// Room around the plot inside the component, in pixels.
constexpr int leftRoom = 46, topRoom = 14, rightRoom = 10, bottomRoom = 22;

const char* const bandNames[3] = { "Low", "Mid", "High" };

double roundToTenth (double value)   { return std::round (value * 10.0) / 10.0; }
}

//==============================================================================
double hzToBark (double hz)      { return 26.81 * hz / (1960.0 + hz) - 0.53; }
double barkToHz (double bark)    { return 1960.0 * (bark + 0.53) / (26.28 - bark); }

std::array<double, 2> spaceCrossovers (std::array<double, 2> knobHz, double sampleRate)
{
    // Work on the values with the wanted distance taken out: then "at least 1 Bark apart"
    // becomes "not falling", and two values that fall are both put at their mean.
    double low = hzToBark (knobHz[0]);
    double high = hzToBark (knobHz[1]) - minXoverGapBark;
    if (low > high)
        low = high = 0.5 * (low + high);

    const double lowestBark = hzToBark (minXoverHz);
    const double highestBark = hzToBark (maxXoverFractionOfFs * sampleRate) - minXoverGapBark;
    low = juce::jlimit (lowestBark, highestBark, low);
    high = juce::jlimit (lowestBark, highestBark, high);
    return { barkToHz (low), barkToHz (high + minXoverGapBark) };
}

std::array<double, 2> pushCrossovers (std::array<double, 2> hz, int heldIndex)
{
    double bark[2] = { hzToBark (hz[0]), hzToBark (hz[1]) };
    const double lowestBark = hzToBark (lowestHz), highestBark = hzToBark (highestHz);

    if (heldIndex == 0)
    {
        // The held one leaves room for the other between it and the upper end.
        bark[0] = juce::jlimit (lowestBark, highestBark - minXoverGapBark, bark[0]);
        bark[1] = juce::jmax (bark[1], bark[0] + minXoverGapBark);
    }
    else
    {
        bark[1] = juce::jlimit (lowestBark + minXoverGapBark, highestBark, bark[1]);
        bark[0] = juce::jmin (bark[0], bark[1] - minXoverGapBark);
    }
    return { barkToHz (bark[0]), barkToHz (bark[1]) };
}

//==============================================================================
BandGraph::BandGraph (MueAudioProcessor& processorToUse)
    : processor (processorToUse)
{
    auto& parameters = processor.parameters;
    thresholds = { parameters.getParameter ("LowThresholdDb"), parameters.getParameter ("MidThresholdDb"),
                   parameters.getParameter ("HighThresholdDb") };
    mutes = { parameters.getParameter ("LowMute"), parameters.getParameter ("MidMute"),
              parameters.getParameter ("HighMute") };
    crossovers = { parameters.getParameter ("LowXoverHz"), parameters.getParameter ("HighXoverHz") };
    floorParameter = parameters.getParameter ("FloorDb");

    // Hann window against leakage from strong tones into quiet bands.
    window.resize ((size_t) fftSize);
    for (int n = 0; n < fftSize; ++n)
        window[(size_t) n] = 0.5f - 0.5f * std::cos (juce::MathConstants<float>::twoPi * (float) n / (float) fftSize);
    fftBuffer.assign ((size_t) (2 * fftSize), 0.0f);

    // Points of the spectrum line, equally spaced on the logarithmic frequency axis.
    spectrumHz.resize ((size_t) style::spectrumPoints);
    for (int k = 0; k < style::spectrumPoints; ++k)
        spectrumHz[(size_t) k] = (float) (lowestHz * std::pow (highestHz / lowestHz, (double) k / (style::spectrumPoints - 1)));
    spectrumDb.assign ((size_t) style::spectrumPoints, style::levelBottomDb);
}

void BandGraph::setPlotBounds (juce::Rectangle<int> plotBounds)
{
    setBounds (plotBounds.getX() - leftRoom, plotBounds.getY() - topRoom,
               plotBounds.getWidth() + leftRoom + rightRoom, plotBounds.getHeight() + topRoom + bottomRoom);
    plot = juce::Rectangle<int> (leftRoom, topRoom, plotBounds.getWidth(), plotBounds.getHeight()).toFloat();
}

void BandGraph::refresh()
{
    updateSpectrum();
    repaint();
}

//==============================================================================
float BandGraph::xOfHz (double hz) const
{
    return plot.getX() + plot.getWidth() * (float) (std::log (hz / lowestHz) / std::log (highestHz / lowestHz));
}

float BandGraph::yOfDb (double db) const
{
    return plot.getY() + plot.getHeight() * (float) ((style::levelTopDb - db) / (style::levelTopDb - style::levelBottomDb));
}

double BandGraph::hzOfX (float x) const
{
    const double position = juce::jlimit (0.0, 1.0, (double) ((x - plot.getX()) / plot.getWidth()));
    return lowestHz * std::pow (highestHz / lowestHz, position);
}

double BandGraph::dbOfY (float y) const
{
    const double position = juce::jlimit (0.0, 1.0, (double) ((y - plot.getY()) / plot.getHeight()));
    return style::levelTopDb - position * (style::levelTopDb - style::levelBottomDb);
}

double BandGraph::valueOf (juce::RangedAudioParameter* parameter) const
{
    return (double) parameter->convertFrom0to1 (parameter->getValue());
}

void BandGraph::setValue (juce::RangedAudioParameter* parameter, double valueInUnits)
{
    parameter->setValueNotifyingHost (parameter->convertTo0to1 ((float) valueInUnits));
}

std::array<double, 2> BandGraph::shownCrossovers() const
{
    return spaceCrossovers ({ valueOf (crossovers[0]), valueOf (crossovers[1]) }, processor.getCurrentSampleRate());
}

bool BandGraph::isMuted (int band) const
{
    return mutes[(size_t) band]->getValue() >= 0.5f;
}

// Text after a band's name: "solo" when it is soloed, "muted" when its Mute switch is on
// and no band is soloed.
juce::String BandGraph::soloNote (int band) const
{
    const int solo = processor.getSoloBand();
    if (solo == band)
        return "  (solo)";
    if (solo < 0 && isMuted (band))
        return "  (muted)";
    return {};
}

// Solos this band, so that it alone is heard; a click on the band that is already soloed
// ends the solo. The Mute switches are left as they are (see MueAudioProcessor::setSoloBand).
void BandGraph::toggleSolo (int band)
{
    processor.setSoloBand (processor.getSoloBand() == band ? -1 : band);
    repaint();
}

int BandGraph::bandLabelAt (juce::Point<float> point) const
{
    for (int band = 0; band < 3; ++band)
        if (bandLabelBounds[(size_t) band].contains (point))
            return band;
    return -1;
}

// What a press at this position would move: a crossover when its line is close, else the
// Floor when its line is close, else the Threshold of the band under the position.
BandGraph::DragKind BandGraph::kindAt (double hz, double db, int& index) const
{
    const auto xoverHz = shownCrossovers();
    const double distanceLow = std::abs (std::log2 (hz / xoverHz[0]));
    const double distanceHigh = std::abs (std::log2 (hz / xoverHz[1]));
    if (juce::jmin (distanceLow, distanceHigh) < style::grabWidthOct)
    {
        index = distanceLow <= distanceHigh ? 0 : 1;
        return DragKind::crossover;
    }
    if (std::abs (db - valueOf (floorParameter)) < style::grabHeightDb)
        return DragKind::floor;

    index = hz < xoverHz[0] ? 0 : (hz < xoverHz[1] ? 1 : 2);
    return DragKind::threshold;
}

//==============================================================================
void BandGraph::mouseMove (const juce::MouseEvent& event)
{
    // The pointer shows what a press would do.
    if (bandLabelAt (event.position) >= 0)
    {
        setMouseCursor (juce::MouseCursor::PointingHandCursor);
        return;
    }
    int index = 0;
    switch (kindAt (hzOfX (event.position.x), dbOfY (event.position.y), index))
    {
        case DragKind::crossover:  setMouseCursor (juce::MouseCursor::LeftRightResizeCursor); break;
        case DragKind::floor:
        case DragKind::threshold:  setMouseCursor (juce::MouseCursor::UpDownResizeCursor); break;
        case DragKind::none:       setMouseCursor (juce::MouseCursor::NormalCursor); break;
    }
}

void BandGraph::mouseDown (const juce::MouseEvent& event)
{
    const int clickedLabel = bandLabelAt (event.position);
    if (clickedLabel >= 0)
    {
        toggleSolo (clickedLabel);
        return;
    }

    const double mouseHz = hzOfX (event.position.x);
    const double mouseDb = dbOfY (event.position.y);
    dragKind = kindAt (mouseHz, mouseDb, dragIndex);
    switch (dragKind)
    {
        case DragKind::crossover:
            crossovers[0]->beginChangeGesture();
            crossovers[1]->beginChangeGesture();
            break;
        case DragKind::floor:
            floorParameter->beginChangeGesture();
            break;
        case DragKind::threshold:
            dragStartMouseDb = mouseDb;
            dragStartValueDb = valueOf (thresholds[(size_t) dragIndex]);
            thresholds[(size_t) dragIndex]->beginChangeGesture();
            break;
        case DragKind::none:
            break;
    }
}

void BandGraph::mouseDrag (const juce::MouseEvent& event)
{
    const double mouseHz = hzOfX (event.position.x);
    const double mouseDb = dbOfY (event.position.y);
    switch (dragKind)
    {
        case DragKind::crossover:
        {
            // The dragged crossover is held at the mouse; it pushes the other one when they
            // come within the least distance.
            auto xoverHz = shownCrossovers();
            xoverHz[(size_t) dragIndex] = mouseHz;
            xoverHz = pushCrossovers (xoverHz, dragIndex);
            setValue (crossovers[0], xoverHz[0]);
            setValue (crossovers[1], xoverHz[1]);
            break;
        }
        case DragKind::threshold:
            // The Threshold moves by as many dB as the mouse has moved.
            setValue (thresholds[(size_t) dragIndex],
                      juce::jlimit (thresholdLowestDb, thresholdHighestDb,
                                    roundToTenth (dragStartValueDb + mouseDb - dragStartMouseDb)));
            break;
        case DragKind::floor:
            setValue (floorParameter, juce::jlimit (floorLowestDb, floorHighestDb, roundToTenth (mouseDb)));
            break;
        case DragKind::none:
            return;
    }
    repaint();
}

void BandGraph::mouseUp (const juce::MouseEvent& event)
{
    // A press inside a band that was released without moving is a click: it solos the band.
    const bool wasClick = ! event.mouseWasDraggedSinceMouseDown();
    if (dragKind == DragKind::threshold && wasClick)
        toggleSolo (dragIndex);

    switch (dragKind)
    {
        case DragKind::crossover:
            crossovers[0]->endChangeGesture();
            crossovers[1]->endChangeGesture();
            break;
        case DragKind::floor:      floorParameter->endChangeGesture(); break;
        case DragKind::threshold:  thresholds[(size_t) dragIndex]->endChangeGesture(); break;
        case DragKind::none:       break;
    }
    dragKind = DragKind::none;
}

//==============================================================================
// Level in dB at each point of the spectrum line: the power of the input inside a band a
// third of an octave wide around the point (mueview.smoothSpectrumDb in the MATLAB code).
void BandGraph::updateSpectrum()
{
    processor.copyRecentInput (recentInput);
    const size_t firstSample = recentInput.size() - (size_t) fftSize;

    double windowPower = 0.0;
    for (int n = 0; n < fftSize; ++n)
    {
        fftBuffer[(size_t) n] = recentInput[firstSample + (size_t) n] * window[(size_t) n];
        windowPower += (double) window[(size_t) n] * window[(size_t) n];
    }
    std::fill (fftBuffer.begin() + fftSize, fftBuffer.end(), 0.0f);
    fft.performFrequencyOnlyForwardTransform (fftBuffer.data());    // magnitudes of the bins

    // Power of each bin from 0 Hz to fs/2, scaled so that the sum of all bins is the
    // mean-square value of the signal.
    const int numBins = fftSize / 2 + 1;
    const double binWidthHz = processor.getCurrentSampleRate() / fftSize;
    const double scale = 2.0 / (fftSize * windowPower);
    const double halfWidth = std::pow (2.0, style::spectrumWidthOct / 2.0);

    for (size_t k = 0; k < spectrumHz.size(); ++k)
    {
        const double centreHz = spectrumHz[k];
        const int firstBin = juce::jlimit (0, numBins - 1, (int) std::ceil (centreHz / halfWidth / binWidthHz));
        const int lastBin = juce::jlimit (0, numBins - 1, (int) std::floor (centreHz * halfWidth / binWidthHz));
        double power = 0.0;
        if (lastBin >= firstBin)
        {
            for (int bin = firstBin; bin <= lastBin; ++bin)
                power += scale * (double) fftBuffer[(size_t) bin] * fftBuffer[(size_t) bin];
        }
        else
        {
            // No bin inside the band (lowest frequencies): the nearest bin stands for it.
            const int nearestBin = juce::jlimit (0, numBins - 1, juce::roundToInt (centreHz / binWidthHz));
            power = scale * (double) fftBuffer[(size_t) nearestBin] * fftBuffer[(size_t) nearestBin];
        }
        spectrumDb[k] = (float) juce::jmax ((double) style::levelBottomDb, 10.0 * std::log10 (power + 1e-12));
    }
}

//==============================================================================
void BandGraph::paintAxes (juce::Graphics& g)
{
    static const double tickHz[] = { 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000 };
    static const char* const tickNames[] = { "20", "50", "100", "200", "500", "1k", "2k", "5k", "10k", "20k" };

    g.setFont (style::valueFont (11.0f));
    for (int i = 0; i < 10; ++i)
    {
        const float x = xOfHz (tickHz[i]);
        g.setColour (style::graphGrid.withAlpha (0.35f));
        g.drawVerticalLine (juce::roundToInt (x), plot.getY(), plot.getBottom());
        g.setColour (style::ink);
        g.drawText (tickNames[i], juce::Rectangle<float> (40.0f, 16.0f).withCentre ({ x, plot.getBottom() + 11.0f }),
                    juce::Justification::centred);
    }
    for (int db = 0; db >= (int) style::levelBottomDb; db -= 12)
    {
        const float y = yOfDb (db);
        g.setColour (style::graphGrid.withAlpha (0.35f));
        g.drawHorizontalLine (juce::roundToInt (y), plot.getX(), plot.getRight());
        g.setColour (style::ink);
        g.drawText (juce::String (db), juce::Rectangle<float> (0.0f, y - 8.0f, plot.getX() - 6.0f, 16.0f),
                    juce::Justification::centredRight);
    }
}

// One band: its tinted area, the filled level after its gain, the dotted level at its input,
// its Threshold line and its name.
void BandGraph::paintBand (juce::Graphics& g, int band, double lowHz, double highHz)
{
    const auto colour = style::bandColours[band];
    const float left = xOfHz (lowHz), right = xOfHz (highHz);
    const double thresholdDb = valueOf (thresholds[(size_t) band]);
    const double outputDb = juce::jmax ((double) style::levelBottomDb, (double) processor.getBandOutputLevelDb (band));
    const double inputDb = juce::jmax ((double) style::levelBottomDb, (double) processor.getBandInputLevelDb (band));

    g.setColour (style::graphBack.interpolatedWith (colour, style::bandTint));
    g.fillRect (juce::Rectangle<float>::leftTopRightBottom (left, plot.getY(), right, plot.getBottom()));
    g.setColour (style::graphBack.interpolatedWith (colour, style::levelTint));
    g.fillRect (juce::Rectangle<float>::leftTopRightBottom (left, yOfDb (juce::jmin (0.0, outputDb)), right, plot.getBottom()));

    // While another band is soloed, this band is not heard: it is drawn darker.
    const int solo = processor.getSoloBand();
    if (solo >= 0 && solo != band)
    {
        g.setColour (style::graphBack.withAlpha (0.65f));
        g.fillRect (juce::Rectangle<float>::leftTopRightBottom (left, plot.getY(), right, plot.getBottom()));
    }

    g.setColour (colour);
    const float dots[] = { 2.0f, 4.0f };
    g.drawDashedLine ({ left, yOfDb (inputDb), right, yOfDb (inputDb) }, dots, 2, 1.5f);
    g.drawLine (left, yOfDb (thresholdDb), right, yOfDb (thresholdDb), 3.0f);

    const auto text = juce::String (bandNames[band]) + "  " + juce::String (thresholdDb, 1) + " dB" + soloNote (band);
    const auto font = style::valueFont();
    const float textWidth = juce::GlyphArrangement::getStringWidth (font, text) + 8.0f;
    auto bounds = juce::Rectangle<float> (textWidth, 16.0f)
                      .withCentre ({ 0.5f * (left + right), yOfDb (thresholdDb + style::labelOffsetDb) - 8.0f });
    // The name stays inside the plot when its band is narrow or its Threshold is at the top.
    bounds = bounds.constrainedWithin (plot);
    bandLabelBounds[(size_t) band] = bounds;
    g.setColour (style::graphText);
    g.setFont (font);
    g.drawText (text, bounds, juce::Justification::centred);
}

void BandGraph::paint (juce::Graphics& g)
{
    g.setColour (style::graphBack);
    g.fillRect (plot);

    const auto xoverHz = shownCrossovers();
    const double edgesHz[4] = { lowestHz, xoverHz[0], xoverHz[1], highestHz };
    {
        juce::Graphics::ScopedSaveState clip (g);
        g.reduceClipRegion (plot.toNearestInt());
        for (int band = 0; band < 3; ++band)
            paintBand (g, band, edgesHz[band], edgesHz[band + 1]);
    }
    paintAxes (g);

    // Spectrum of the input.
    juce::Path line;
    for (size_t k = 0; k < spectrumHz.size(); ++k)
    {
        const juce::Point<float> point (xOfHz (spectrumHz[k]), yOfDb (juce::jmin (0.0f, spectrumDb[k])));
        if (k == 0)  line.startNewSubPath (point);
        else         line.lineTo (point);
    }
    g.setColour (style::spectrum);
    g.strokePath (line, juce::PathStrokeType (1.2f));

    // Floor: dashed line with its value.
    const double floorDb = valueOf (floorParameter);
    const float dashes[] = { 7.0f, 5.0f };
    g.setColour (style::floorLine);
    g.drawDashedLine ({ plot.getX(), yOfDb (floorDb), plot.getRight(), yOfDb (floorDb) }, dashes, 2, 1.5f);
    g.setColour (style::graphText);
    g.setFont (style::valueFont());
    g.drawText ("Floor  " + juce::String (floorDb, 1) + " dB",
                juce::Rectangle<float> (plot.getX() + 8.0f, yOfDb (floorDb) - 17.0f, 160.0f, 16.0f),
                juce::Justification::centredLeft);

    // Crossovers: a line with a peg above the plot and the frequency at its foot. The label
    // of the low one ends at its line and the label of the high one begins at its line, so
    // that the two do not cover each other when the crossovers are close.
    for (int k = 0; k < 2; ++k)
    {
        const float x = xOfHz (xoverHz[(size_t) k]);
        g.setColour (style::xoverLine);
        g.drawLine (x, plot.getY(), x, plot.getBottom(), 2.0f);

        juce::Path peg;
        peg.addTriangle (x - 7.0f, plot.getY() - 11.0f, x + 7.0f, plot.getY() - 11.0f, x, plot.getY() + 1.0f);
        g.setColour (style::ink);
        g.fillPath (peg);

        g.setColour (style::graphText);
        const auto text = juce::String (juce::roundToInt (xoverHz[(size_t) k])) + " Hz";
        const float labelY = plot.getBottom() - 20.0f;
        if (k == 0)
            g.drawText (text, juce::Rectangle<float> (x - 86.0f, labelY, 80.0f, 16.0f), juce::Justification::centredRight);
        else
            g.drawText (text, juce::Rectangle<float> (x + 6.0f, labelY, 80.0f, 16.0f), juce::Justification::centredLeft);
    }

    g.setColour (style::ink);
    g.drawRect (plot, 1.0f);
}
}
