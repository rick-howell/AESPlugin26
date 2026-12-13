#include "PluginProcessor.h"
#include "PluginEditor.h"

#include <cmath>
#include <cstring>
#include <limits>

namespace
{
// A range whose knob position is logarithmic, as 'Mapping', {'log', ...} in MUE.m.
juce::NormalisableRange<float> logRange (float lowest, float highest)
{
    return { lowest, highest,
             [] (float low, float high, float position) { return low * std::pow (high / low, position); },
             [] (float low, float high, float value)    { return std::log (value / low) / std::log (high / low); } };
}

using Layout = juce::AudioProcessorValueTreeState::ParameterLayout;

void addFloat (Layout& layout, const char* id, const char* name, juce::NormalisableRange<float> range,
               float defaultValue, const char* unit)
{
    layout.add (std::make_unique<juce::AudioParameterFloat> (
        juce::ParameterID { id, 1 }, name, range, defaultValue,
        juce::AudioParameterFloatAttributes().withLabel (unit)));
}

void addWholeNumber (Layout& layout, const char* id, const char* name, int lowest, int highest,
                     int defaultValue, const char* unit)
{
    layout.add (std::make_unique<juce::AudioParameterInt> (
        juce::ParameterID { id, 1 }, name, lowest, highest, defaultValue,
        juce::AudioParameterIntAttributes().withLabel (unit)));
}

void addSwitch (Layout& layout, const char* id, const char* name, bool defaultValue)
{
    layout.add (std::make_unique<juce::AudioParameterBool> (juce::ParameterID { id, 1 }, name, defaultValue));
}

void addChoice (Layout& layout, const char* id, const char* name, juce::StringArray choices, int defaultIndex)
{
    layout.add (std::make_unique<juce::AudioParameterChoice> (juce::ParameterID { id, 1 }, name, choices, defaultIndex));
}

// The parameter identifiers in the order the engine numbers them (onParamChangeCImpl in
// Engine/MUE.cpp). They are the property names of MUE.m.
const std::array<const char*, MueAudioProcessor::numEngineParameters> engineParameterIds {
    "XoverType", "LowXoverHz", "HighXoverHz", "XoverP1", "XoverP2", "Weighting",
    "UpwardRatio", "DownwardRatio", "AttackMs", "ReleaseMs", "FloorDb",
    "LowThresholdDb", "MidThresholdDb", "HighThresholdDb",
    "LowGainDb", "MidGainDb", "HighGainDb", "LowMute", "MidMute", "HighMute",
    "Saturation", "ComponentVariation", "LRMismatch", "TempComp", "AutoGain",
    "OutputGainDb", "MlFloor", "Bypass" };
}

//==============================================================================
// Names, ranges and defaults repeat the controls of MUE.m (PluginInterface and the
// properties above it) and must be changed together with them.
juce::AudioProcessorValueTreeState::ParameterLayout MueAudioProcessor::createParameterLayout()
{
    Layout layout;
    addChoice      (layout, "XoverType",   "Xover Type", { "Linkwitz-Riley 24 dB/oct", "State variable 12 dB/oct" }, 1);
    addFloat       (layout, "LowXoverHz",  "Low Xover",  logRange (20.0f, 20000.0f), 120.0f,  "Hz");
    addFloat       (layout, "HighXoverHz", "High Xover", logRange (20.0f, 20000.0f), 2500.0f, "Hz");
    addFloat       (layout, "XoverP1",     "P1 Res (SVF)", logRange (0.5f, 4.0f), 0.5f, "Q");
    addFloat       (layout, "XoverP2",     "P2 Res (SVF)", logRange (0.5f, 4.0f), 0.5f, "Q");
    addChoice      (layout, "Weighting",   "Weighting", { "K-weighted", "Flat RMS" }, 1);
    addWholeNumber (layout, "UpwardRatio",   "Upward",   1, 10, 3, ":1");
    addWholeNumber (layout, "DownwardRatio", "Downward", 1, 20, 5, ":1");
    addFloat       (layout, "AttackMs",    "Attack",  logRange (0.1f, 200.0f),  10.0f,  "ms");
    addFloat       (layout, "ReleaseMs",   "Release", logRange (0.1f, 2000.0f), 100.0f, "ms");
    addFloat       (layout, "FloorDb",     "Floor", { -90.0f, -20.0f }, -60.0f, "dB");
    addFloat       (layout, "LowThresholdDb",  "Low Threshold",  { -60.0f, 0.0f }, -24.0f, "dB");
    addFloat       (layout, "MidThresholdDb",  "Mid Threshold",  { -60.0f, 0.0f }, -24.0f, "dB");
    addFloat       (layout, "HighThresholdDb", "High Threshold", { -60.0f, 0.0f }, -24.0f, "dB");
    addFloat       (layout, "LowGainDb",   "Low Gain",  { -24.0f, 12.0f }, 0.0f, "dB");
    addFloat       (layout, "MidGainDb",   "Mid Gain",  { -24.0f, 12.0f }, 0.0f, "dB");
    addFloat       (layout, "HighGainDb",  "High Gain", { -24.0f, 12.0f }, 0.0f, "dB");
    addSwitch      (layout, "LowMute",     "Low Mute",  false);
    addSwitch      (layout, "MidMute",     "Mid Mute",  false);
    addSwitch      (layout, "HighMute",    "High Mute", false);
    addSwitch      (layout, "Saturation",  "Saturation", true);
    addSwitch      (layout, "ComponentVariation", "Part Variation", true);
    addSwitch      (layout, "LRMismatch",  "L/R Mismatch", true);
    addSwitch      (layout, "TempComp",    "Temp Comp", false);
    addSwitch      (layout, "AutoGain",    "Auto Gain", false);
    addFloat       (layout, "OutputGainDb", "Output", { -24.0f, 24.0f }, 0.0f, "dB");
    addSwitch      (layout, "MlFloor",     "ML Floor", true);
    addSwitch      (layout, "Bypass",      "Bypass", false);
    return layout;
}

//==============================================================================
MueAudioProcessor::MueAudioProcessor()
    : AudioProcessor (BusesProperties()
                          .withInput ("Input", juce::AudioChannelSet::stereo(), true)
                          .withOutput ("Output", juce::AudioChannelSet::stereo(), true)),
      parameters (*this, nullptr, "MUE", createParameterLayout())
{
    // The engine keeps its memory in these two structs; it expects them cleared.
    std::memset (&engineStack, 0, sizeof (engineStack));
    std::memset (&enginePersistent, 0, sizeof (enginePersistent));
    engineStack.pd = &enginePersistent;
    MUE_initialize (&engineStack);
    createPluginInstance (&engineStack, reinterpret_cast<unsigned long long> (this));

    for (size_t i = 0; i < engineParameters.size(); ++i)
    {
        engineParameters[i] = parameters.getParameter (engineParameterIds[i]);
        jassert (engineParameters[i] != nullptr);
    }
    // NaN equals nothing, so the first audio block sends every value to the engine.
    sentValues.fill (std::numeric_limits<double>::quiet_NaN());
    bypassParameter = parameters.getParameter ("Bypass");

    for (auto& level : bandInputLevelDb)   level.store (-120.0f);
    for (auto& level : bandOutputLevelDb)  level.store (-120.0f);
    for (auto& sample : recentInput)       sample.store (0.0f);
}

MueAudioProcessor::~MueAudioProcessor()
{
    MUE_terminate (&engineStack);
}

//==============================================================================
void MueAudioProcessor::prepareToPlay (double sampleRate, int)
{
    resetCImpl (&engineStack, sampleRate);
    setLatencySamples (getLatencyInSamplesCImpl (&engineStack));
    currentSampleRate.store (sampleRate);

    for (auto& channel : engineInput)   channel.assign ((size_t) maxEngineFrameSamples, 0.0);
    for (auto& channel : engineOutput)  channel.assign ((size_t) maxEngineFrameSamples, 0.0);
}

bool MueAudioProcessor::isBusesLayoutSupported (const BusesLayout& layouts) const
{
    return layouts.getMainInputChannelSet() == juce::AudioChannelSet::stereo()
        && layouts.getMainOutputChannelSet() == juce::AudioChannelSet::stereo();
}

void MueAudioProcessor::sendChangedParametersToEngine()
{
    constexpr int firstMuteParameter = 17;      // LowMute in engineParameterIds; Mid and High follow
    for (size_t i = 0; i < engineParameters.size(); ++i)
    {
        auto* parameter = engineParameters[i];
        // The value in the parameter's own unit: Hz, dB, ms; 0 or 1 for a switch; the index
        // of the choice for a dropdown. This is what the engine expects.
        double value = (double) parameter->convertFrom0to1 (parameter->getValue());
        // With a band soloed, the engine's three Mute values come from the solo: the soloed
        // band is heard and the two others are muted, whatever the Mute switches say.
        const int solo = soloBand.load();
        const int band = (int) i - firstMuteParameter;
        if (solo >= 0 && band >= 0 && band < numBands)
            value = (band == solo) ? 0.0 : 1.0;
        if (value != sentValues[i])
        {
            onParamChangeCImpl (&engineStack, (int) i, value);
            sentValues[i] = value;
        }
    }
}

void MueAudioProcessor::processBlock (juce::AudioBuffer<float>& buffer, juce::MidiBuffer&)
{
    juce::ScopedNoDenormals noDenormals;
    sendChangedParametersToEngine();

    const int numSamples = buffer.getNumSamples();
    auto* left = buffer.getWritePointer (0);
    auto* right = buffer.getWritePointer (1);

    // The window's spectrum reads the input before any processing.
    int writePosition = recentInputWritePosition.load (std::memory_order_relaxed);
    for (int n = 0; n < numSamples; ++n)
    {
        recentInput[(size_t) writePosition].store (0.5f * (left[n] + right[n]), std::memory_order_relaxed);
        writePosition = (writePosition + 1) % displayBufferSamples;
    }
    recentInputWritePosition.store (writePosition, std::memory_order_relaxed);

    // The engine takes at most maxEngineFrameSamples per call, in double precision.
    for (int start = 0; start < numSamples; start += maxEngineFrameSamples)
    {
        const int frameSamples = juce::jmin (maxEngineFrameSamples, numSamples - start);
        for (int n = 0; n < frameSamples; ++n)
        {
            engineInput[0][(size_t) n] = (double) left[start + n];
            engineInput[1][(size_t) n] = (double) right[start + n];
        }
        const int inputSize = frameSamples;
        int outputSizeLeft = 0, outputSizeRight = 0;
        processEntryPoint (&engineStack, (double) frameSamples,
                           engineInput[0].data(), &inputSize, engineInput[1].data(), &inputSize,
                           engineOutput[0].data(), &outputSizeLeft, engineOutput[1].data(), &outputSizeRight);
        for (int n = 0; n < frameSamples; ++n)
        {
            left[start + n] = (float) engineOutput[0][(size_t) n];
            right[start + n] = (float) engineOutput[1][(size_t) n];
        }
    }
    publishBandLevels();
}

// Reads the band levels from the engine's memory, as MUE.getDisplayData does in MATLAB.
// The arrays are MATLAB arrays [row, channel, band] stored column by column:
//   pState.floor  3 rows, row 2 = level of the band input in dB
//   pState.loop   8 rows, row 8 = level after the gain element in dB
void MueAudioProcessor::publishBandLevels()
{
    constexpr int numChannels = 2;
    constexpr int floorRows = 3, floorLevelRow = 1;     // row 2, counted from 0
    constexpr int loopRows = 8,  loopLevelRow = 7;      // row 8, counted from 0
    const auto& state = enginePersistent.plugin.pState;

    for (int band = 0; band < numBands; ++band)
    {
        double inputPower = 0.0, outputPower = 0.0;
        for (int channel = 0; channel < numChannels; ++channel)
        {
            const double inputDb  = state.floor[floorLevelRow + floorRows * (channel + numChannels * band)];
            const double outputDb = state.loop[loopLevelRow + loopRows * (channel + numChannels * band)];
            inputPower  += std::pow (10.0, inputDb / 10.0) / numChannels;
            outputPower += std::pow (10.0, outputDb / 10.0) / numChannels;
        }
        bandInputLevelDb[(size_t) band].store ((float) (10.0 * std::log10 (inputPower + 1e-12)));
        bandOutputLevelDb[(size_t) band].store ((float) (10.0 * std::log10 (outputPower + 1e-12)));
    }
}

void MueAudioProcessor::copyRecentInput (std::vector<float>& destination) const
{
    destination.resize ((size_t) displayBufferSamples);
    const int writePosition = recentInputWritePosition.load (std::memory_order_relaxed);
    for (int n = 0; n < displayBufferSamples; ++n)
        destination[(size_t) n] = recentInput[(size_t) ((writePosition + n) % displayBufferSamples)].load (std::memory_order_relaxed);
}

//==============================================================================
void MueAudioProcessor::getStateInformation (juce::MemoryBlock& destData)
{
    if (auto xml = parameters.copyState().createXml())
        copyXmlToBinary (*xml, destData);
}

void MueAudioProcessor::setStateInformation (const void* data, int sizeInBytes)
{
    if (auto xml = getXmlFromBinary (data, sizeInBytes))
        if (xml->hasTagName (parameters.state.getType()))
            parameters.replaceState (juce::ValueTree::fromXml (*xml));
}

juce::AudioProcessorEditor* MueAudioProcessor::createEditor()
{
    return new MueAudioProcessorEditor (*this);
}

juce::AudioProcessor* JUCE_CALLTYPE createPluginFilter()
{
    return new MueAudioProcessor();
}
