function outputPath = renderFile(inputPath, outputPath, settings)
%RENDERFILE Processes an audio file with MUE and writes the result as a 24-bit WAV file.
%   outputPath = renderFile(inputPath) reads the audio file inputPath,
%   processes it with a MUE plug-in object at the file's own sample rate,
%   frame by frame as a host does, and writes the result to
%   scripts/output/<input name>_mue.wav.
%   outputPath = renderFile(inputPath, outputPath) writes to outputPath
%   instead ("" selects the path above).
%   outputPath = renderFile(inputPath, outputPath, settings) first sets
%   controls of the plug-in: each field name of the struct settings is a
%   MUE property name, and the field's value is the value to set.
%
%   Inputs:
%     inputPath    path of a mono or stereo audio file that audioread can
%                  read; a mono file is copied to both channels
%     outputPath   path of the WAV file to write (optional)
%     settings     struct of control values (optional), for example
%                  settings.UpwardRatio = 3, settings.AttackMs = 5 (ms),
%                  settings.XoverType = "StateVariable12". The two dropdown
%                  controls (XoverType, Weighting) accept the name of a
%                  choice; every other control takes one number or
%                  true/false, in the unit and range listed in MUE.m. A
%                  field that is not a control of MUE gives an error.
%
%   Output:
%     outputPath   full path of the written WAV file (string)
%
%   When the processed audio exceeds full scale (a peak above 1), the
%   whole file is scaled down to a peak of 0.99, because samples above
%   full scale would be clipped in the WAV file; the amount is printed in
%   dB. The peak and RMS levels of the input and of the written output are
%   printed in dB re full scale.
%
%   Example:
%     settings.UpwardRatio = 3;
%     settings.ComponentVariation = false;
%     renderFile("song.wav", "", settings)
%
%   See also MUE, audioread, audiowrite, plotStepResponse.

arguments
    inputPath (1,1) string {mustBeFile}
    outputPath (1,1) string = ""
    settings (1,1) struct = struct()
end

frameSamples = 1024;        % samples per call of process
bitsPerSample = 24;         % bits per sample of the written WAV file
fullScalePeak = 1;          % linear amplitude; a larger peak would clip in the file
scaledPeak = 0.99;          % linear amplitude; peak of a file that was scaled down
numPluginChannels = 2;      % MUE is stereo in, stereo out
outputSuffix = "_mue";      % added to the input file name in the default output path

% MUE.m is in the folder above this file. The path entry is removed again
% when the function ends.
scriptFolder = fileparts(mfilename('fullpath'));
previousPath = addpath(fileparts(scriptFolder));
restorePath = onCleanup(@() path(previousPath));

%% Read the file
[audio, fs] = audioread(inputPath);
numFileChannels = size(audio, 2);
if numFileChannels == 1
    audio = [audio, audio];     % a mono file feeds both inputs of the stereo plug-in
elseif numFileChannels ~= numPluginChannels
    error('renderFile:unsupportedChannelCount', ...
        'The file "%s" has %d channels. renderFile reads mono and stereo files.', ...
        inputPath, numFileChannels);
end

%% Process
plugin = MUE;
applySettings(plugin, settings);
setSampleRate(plugin, fs);
reset(plugin);
processed = processInFrames(plugin, audio, frameSamples);

%% Keep the peak inside full scale
processedPeak = max(abs(processed), [], 'all');
if processedPeak > fullScalePeak
    processed = processed * (scaledPeak / processedPeak);
    fprintf(['The processed audio exceeded full scale (peak %+.2f dBFS). ' ...
        'The whole file was scaled down by %.2f dB to a peak of %g.\n'], ...
        20 * log10(processedPeak), 20 * log10(processedPeak / scaledPeak), scaledPeak);
end

%% Write the file
if outputPath == ""
    [~, inputName] = fileparts(inputPath);
    outputPath = fullfile(scriptFolder, "output", inputName + outputSuffix + ".wav");
end
outputFolder = fileparts(outputPath);
if outputFolder ~= "" && ~isfolder(outputFolder)
    mkdir(outputFolder);
end
audiowrite(outputPath, processed, fs, 'BitsPerSample', bitsPerSample);

% dir returns the folder as a full path, also for a relative outputPath.
writtenFile = dir(outputPath);
outputPath = string(fullfile(writtenFile.folder, writtenFile.name));

%% Report
printLevels("Input: ", audio);
printLevels("Output:", processed);
fprintf('Wrote %s (%d-bit WAV, %g Hz, %.2f s)\n', outputPath, bitsPerSample, fs, ...
    size(processed, 1) / fs);
end

function applySettings(plugin, settings)
%APPLYSETTINGS Sets the plug-in controls named by the fields of settings.
%   plugin     MUE object (a handle, so the caller's object changes)
%   settings   struct; field names are MUE property names
controlNames = listControlNames(plugin);
settingNames = string(fieldnames(settings));
for settingIndex = 1:numel(settingNames)
    name = settingNames(settingIndex);
    if ~ismember(name, controlNames)
        error('renderFile:unknownSetting', ...
            'settings.%s is not a control of MUE. The controls are: %s.', ...
            name, join(controlNames, ", "));
    end
    plugin.(name) = convertSetting(name, settings.(name), plugin.(name));
end
end

function value = convertSetting(name, value, currentValue)
%CONVERTSETTING Converts a setting to the class of the control it is for.
%   name           name of the control, for the error messages
%   value          value given by the caller: for a dropdown control
%                  (XoverType, Weighting) a member of its enumeration, the
%                  member's name or its number; for every other control
%                  one number or true/false
%   currentValue   current value of the control; its class is the class
%                  the plug-in expects (double, logical or an enumeration)
if isenum(currentValue)
    try
        value = feval(class(currentValue), value);
    catch conversionError
        error('renderFile:invalidSettingValue', ...
            'The value of settings.%s cannot be used: %s', name, conversionError.message);
    end
elseif (isnumeric(value) || islogical(value)) && isscalar(value)
    value = cast(value, class(currentValue));
else
    % Text is refused here, because MATLAB would turn it into character codes.
    error('renderFile:invalidSettingValue', ...
        'settings.%s must be one number or true/false.', name);
end
end

function controlNames = listControlNames(plugin)
%LISTCONTROLNAMES Names of the properties a caller may set: public and not constant.
pluginProperties = metaclass(plugin).PropertyList;
isControl = strcmp({pluginProperties.SetAccess}, 'public') & ~[pluginProperties.Constant];
controlNames = string({pluginProperties(isControl).Name});
end

function outputSignal = processInFrames(plugin, inputSignal, frameSamples)
%PROCESSINFRAMES Sends a signal through the plug-in frame by frame, as a host does.
%   plugin                      MUE object; it keeps its filter and detector
%                               memory from one frame to the next
%   inputSignal, outputSignal   [numSamples, 2], linear amplitude
%   frameSamples                samples per call of process (the last frame
%                               may be shorter)
numSamples = size(inputSignal, 1);
outputSignal = zeros(size(inputSignal));
for firstSample = 1:frameSamples:numSamples
    frame = firstSample:min(firstSample + frameSamples - 1, numSamples);
    outputSignal(frame, :) = process(plugin, inputSignal(frame, :));
end
end

function printLevels(name, audio)
%PRINTLEVELS Prints the peak and RMS level of a signal in dB re full scale.
%   name    text printed in front of the levels
%   audio   [numSamples, numChannels], linear amplitude; both channels are
%           measured together (0 dBFS is a peak or RMS value of 1)
peakDb = 20 * log10(max(abs(audio), [], 'all'));
rmsDb = 10 * log10(mean(audio.^2, 'all'));
fprintf('%s peak %+7.2f dBFS, RMS %+7.2f dBFS\n', name, peakDb, rmsDb);
end
