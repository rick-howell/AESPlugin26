function plugin = playMue(audioFile, options)
%PLAYMUE Plays an audio file through MUE with its panel, with a short delay to the ear.
%   plugin = playMue(audioFile) opens MUE's panel, plays the file in a loop
%   through a new MUE object and sends the result to the sound card. It
%   runs until the panel is closed. Moving a control on the panel is heard
%   after a few hundredths of a second.
%
%   Why not Audio Test Bench: on Windows it plays through a driver with a
%   long buffer, so a control is heard about half a second after it is
%   moved. playMue uses the low-latency driver (WASAPI) and the smallest
%   buffer that plays without gaps on this computer.
%
%   playMue without a file name opens a window to choose the file. When
%   that window is cancelled, a drum loop that comes with Audio Toolbox is
%   played. On Windows, a double-click on "Play MUE.bat" in the project
%   folder starts MATLAB and runs playMue this way.
%
%   Inputs:
%     audioFile            path of an audio file (any format audioread
%                          reads), mono or stereo; "" (default) asks
%     options.BufferSizes  buffer sizes in samples to try, ascending
%                          (default [256 512 1024 2048])
%     options.TrialS       seconds each buffer size is tried (default 2)
%     options.StopAfterS   seconds after which playMue ends by itself;
%                          Inf (default) plays until the panel is closed
%     options.Silent       true: zeros are sent to the sound card instead
%                          of the audio, for tests (default false)
%
%   Output:
%     plugin               the MUE object, with the settings made on the panel
%
%   How the buffer size is chosen: before the audio is heard, each size is
%   tried for TrialS seconds with the real work going on (file reading,
%   MUE's processing, the panel's redraws) while silence goes to the sound
%   card. The sound card reports every sample it had to wait for. The
%   smallest size without such gaps is used; when every size has gaps, the
%   largest is used.
%
%   For smooth audio the compiled audio math must be up to date
%   (addpath scripts; buildFastProcess). The .m code runs at about
%   real-time speed and leaves gaps at every buffer size.
%
%   Example, from the project folder:
%     addpath scripts
%     playMue("RockDrums-44p1-stereo-11secs.mp3");
%
%   See also MUE, mueview.openPanel, buildFastProcess, renderFile.

arguments
    audioFile (1,1) string = ""
    options.BufferSizes (1,:) double {mustBeInteger, mustBePositive} = [256 512 1024 2048]
    options.TrialS (1,1) double {mustBePositive} = 2
    options.StopAfterS (1,1) double {mustBePositive} = Inf
    options.Silent (1,1) logical = false
end

% MUE's files are in the folder above this script.
addpath(fileparts(fileparts(mfilename('fullpath'))));

if audioFile == ""
    audioFile = chooseAudioFile();
end
fileInfo = audioinfo(audioFile);
fs = fileInfo.SampleRate;

plugin = MUE;
setSampleRate(plugin, fs);
reset(plugin);
panel = mueview.openPanel(plugin);
closePanel = onCleanup(@() close(panel(isvalid(panel))));

%% Choose the buffer size
bufferSize = options.BufferSizes(end);
for candidate = options.BufferSizes
    gapSamples = playFrames(audioFile, plugin, panel, fs, candidate, options.TrialS, true);
    fprintf('Buffer of %4d samples (%4.1f ms): %d samples of gaps in %g s.\n', ...
        candidate, 1000 * candidate / fs, gapSamples, options.TrialS);
    if gapSamples == 0
        bufferSize = candidate;
        break
    end
end
fprintf('Playing with a buffer of %d samples (%.1f ms). Close the panel to stop.\n', ...
    bufferSize, 1000 * bufferSize / fs);

%% Play
reset(plugin);
playFrames(audioFile, plugin, panel, fs, bufferSize, options.StopAfterS, options.Silent);
end

function audioFile = chooseAudioFile()
%CHOOSEAUDIOFILE Asks the user for an audio file; a drum loop when the user cancels.
exampleFile = "RockDrums-44p1-stereo-11secs.mp3";     % comes with Audio Toolbox
[fileName, folder] = uigetfile( ...
    {'*.wav;*.mp3;*.flac;*.aif;*.aiff;*.m4a;*.ogg', 'Audio files'}, ...
    'Choose an audio file to play through MUE');
if isequal(fileName, 0)
    audioFile = exampleFile;
else
    audioFile = string(fullfile(folder, fileName));
end
end

function gapSamples = playFrames(audioFile, plugin, panel, fs, bufferSize, durationS, isSilent)
%PLAYFRAMES Reads the file frame by frame, processes it and sends it to the sound card.
%   audioFile     path of the audio file
%   plugin        MUE object
%   panel         figure of the panel; playing ends when it is closed
%   fs            sample rate of the file in Hz
%   bufferSize    samples per frame and per buffer of the sound card
%   durationS     seconds to play; Inf plays until the panel is closed
%   isSilent      true: zeros go to the sound card instead of the audio
%   gapSamples    samples the sound card had to wait for (0: no gaps)
reader = dsp.AudioFileReader(audioFile, 'SamplesPerFrame', bufferSize, 'PlayCount', Inf);
releaseReader = onCleanup(@() release(reader));
writer = makeWriter(fs, bufferSize);
releaseWriter = onCleanup(@() release(writer));

gapSamples = 0;
numFrames = durationS * fs / bufferSize;        % Inf when durationS is Inf
frameIndex = 0;
while isvalid(panel) && frameIndex < numFrames
    frameIndex = frameIndex + 1;
    in = reader();
    if size(in, 2) == 1
        in = [in, in]; %#ok<AGROW> a mono file goes to both channels
    end
    out = process(plugin, in(:, 1:2));
    if isSilent
        out = zeros(size(out));
    end
    try
        gapSamples = gapSamples + double(writer(out));
    catch deviceError
        error('playMue:soundDeviceBusy', ['The sound card did not accept the audio. ' ...
            'Another program is probably using it in a way that locks it: close other ' ...
            'MATLAB windows that play audio (Audio Test Bench, another playMue) and try ' ...
            'again.\n\nThe sound driver reported:\n%s'], deviceError.message);
    end
    drawnow limitrate       % lets the panel redraw and react to the mouse
end
end

function writer = makeWriter(fs, bufferSize)
%MAKEWRITER Sound card output with the given buffer size.
%   On Windows the low-latency driver WASAPI is used. It accepts only the
%   sample rate that Windows has set for the device; when the file has
%   another rate, the standard driver is used, which has a longer delay,
%   and a message says so.
if ~ispc
    writer = audioDeviceWriter('SampleRate', fs, 'BufferSize', bufferSize);
    return
end
writer = audioDeviceWriter('SampleRate', fs, 'BufferSize', bufferSize, 'Driver', 'WASAPI');
try
    setup(writer, zeros(bufferSize, 2));
catch setupError
    release(writer);
    fprintf(['The low-latency driver did not accept %g Hz (%s). Using the standard ' ...
        'driver, which has a longer delay. To avoid this, set the output device in ' ...
        'the Windows sound settings to %g Hz.\n'], fs, setupError.message, fs);
    writer = audioDeviceWriter('SampleRate', fs, 'BufferSize', bufferSize);
end
end
