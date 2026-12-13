// Test program, not part of the plug-in.
//   1. Sends the audio in <folder>/input.bin through the plug-in's processor and compares
//      the result with <folder>/reference.bin, which MATLAB's MUE made from the same audio
//      (Test/makeReference.m). Both files hold doubles, left and right in turn.
//   2. Saves pictures of the window to <folder>/window.png and <folder>/windowAdvanced.png.
#include <cmath>
#include <iostream>
#include <vector>

#include <juce_audio_utils/juce_audio_utils.h>

#include "PluginProcessor.h"

namespace
{
std::vector<double> readDoubles (const juce::File& file)
{
    juce::MemoryBlock block;
    file.loadFileAsData (block);
    const auto* values = static_cast<const double*> (block.getData());
    return std::vector<double> (values, values + block.getSize() / sizeof (double));
}

void setParameter (MueAudioProcessor& processor, const char* id, float valueInUnits)
{
    auto* parameter = processor.parameters.getParameter (id);
    parameter->setValueNotifyingHost (parameter->convertTo0to1 (valueInUnits));
}

void saveWindowPicture (MueAudioProcessor& processor, const juce::File& file)
{
    std::unique_ptr<juce::AudioProcessorEditor> editor (processor.createEditor());
    juce::MessageManager::getInstance()->runDispatchLoopUntil (400);    // lets its timer redraw
    const auto picture = editor->createComponentSnapshot (editor->getLocalBounds(), true, 2.0f);
    file.deleteFile();
    juce::FileOutputStream stream (file);
    juce::PNGImageFormat().writeImageToStream (picture, stream);
    std::cout << "picture: " << file.getFullPathName() << "  " << editor->getWidth() << " x " << editor->getHeight() << "\n";
}
}

int main (int argc, char* argv[])
{
    juce::ScopedJuceInitialiser_GUI gui;
    const juce::File folder (argc > 1 ? juce::String (argv[1]) : juce::File::getCurrentWorkingDirectory().getFullPathName());
    const double sampleRate = 48000.0;
    const int blockSamples = 512;

    MueAudioProcessor processor;
    // The settings of the reference: nominal parts and no drift, so that the result is the
    // same on every run.
    setParameter (processor, "ComponentVariation", 0.0f);
    setParameter (processor, "TempComp", 1.0f);
    setParameter (processor, "AutoGain", 1.0f);
    processor.setRateAndBufferSizeDetails (sampleRate, blockSamples);
    processor.prepareToPlay (sampleRate, blockSamples);

    const auto input = readDoubles (folder.getChildFile ("input.bin"));
    const auto reference = readDoubles (folder.getChildFile ("reference.bin"));
    const int numSamples = (int) input.size() / 2;
    double largestDifference = 0.0, largestOutput = 0.0;
    juce::MidiBuffer midi;

    for (int start = 0; start < numSamples; start += blockSamples)
    {
        const int count = juce::jmin (blockSamples, numSamples - start);
        juce::AudioBuffer<float> buffer (2, count);
        for (int n = 0; n < count; ++n)
            for (int channel = 0; channel < 2; ++channel)
                buffer.setSample (channel, n, (float) input[(size_t) (2 * (start + n) + channel)]);
        processor.processBlock (buffer, midi);
        for (int n = 0; n < count; ++n)
            for (int channel = 0; channel < 2; ++channel)
            {
                const double output = buffer.getSample (channel, n);
                largestOutput = juce::jmax (largestOutput, std::abs (output));
                largestDifference = juce::jmax (largestDifference,
                    std::abs (output - reference[(size_t) (2 * (start + n) + channel)]));
            }
    }
    std::cout << "samples: " << numSamples << "  largest output: " << largestOutput
              << "  largest difference to MATLAB: " << largestDifference << "\n";
    for (int band = 0; band < 3; ++band)
        std::cout << "band " << band << " level in " << processor.getBandInputLevelDb (band)
                  << " dB, out " << processor.getBandOutputLevelDb (band) << " dB\n";

    saveWindowPicture (processor, folder.getChildFile ("window.png"));
    processor.parameters.state.setProperty ("advancedShown", true, nullptr);
    saveWindowPicture (processor, folder.getChildFile ("windowAdvanced.png"));
    return largestDifference < 1e-4 ? 0 : 1;
}
