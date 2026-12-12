function buildPlugin(formats)
%BUILDPLUGIN Validates MUE and builds the plug-in files that a DAW loads.
%   buildPlugin builds an Audio Unit and a VST 3 plug-in from MUE.m.
%   buildPlugin(formats) builds the listed formats: "au" (Audio Unit, Mac
%   only), "vst3" (VST 3) and "vst" (VST 2).
%
%   Steps:
%     1. validateAudioPlugin MUE, the full form with generated C++ code.
%        An error in this step stops buildPlugin.
%     2. generateAudioPlugin, once per format, into the folder build/ of
%        the project.
%     3. For each built file, its path and the folder to copy it to are
%        printed. buildPlugin copies nothing itself.
%   When generateAudioPlugin fails for a format, its error message is
%   printed and the remaining formats are still tried.
%
%   Input:
%     formats   string array of formats to build, default ["au" "vst3"]
%
%   Output:
%     none
%
%   Requirements: MATLAB Coder and a C++ compiler (mex -setup C++). On a
%   Mac, generateAudioPlugin also calls xcodebuild, which is part of the
%   full Xcode application and not of Apple's Command Line Tools; without
%   it no format can be built, and buildPlugin says so.
%
%   buildPlugin may be called from any current folder: it works in the
%   project folder and restores the caller's current folder when it ends.
%
%   Example, from the project folder:
%     matlab -batch "addpath('scripts'); buildPlugin"
%
%   See also validateAudioPlugin, generateAudioPlugin, checkAll.

arguments
    formats (1,:) string {mustBeMember(formats, ["au", "vst3", "vst"])} = ["au", "vst3"]
end

pluginClass = 'MUE';        % class that is validated and built
buildFolder = 'build';      % folder for the built files, relative to the project folder

% This file is in <project folder>/scripts.
projectFolder = fileparts(fileparts(mfilename('fullpath')));
callerFolder = cd(projectFolder);
restoreFolder = onCleanup(@() cd(callerFolder));

if isempty(mex.getCompilerConfigurations('C++', 'Selected'))
    error('buildPlugin:noCompiler', ...
        ['No C++ compiler is configured, so no plug-in file can be built. ' ...
         'Set one up with "mex -setup C++". Without a compiler, ' ...
         '"validateAudioPlugin -nomex %s" still checks the class.'], pluginClass);
end

%% Validate
fprintf('Running validateAudioPlugin %s ...\n', pluginClass);
validateAudioPlugin(pluginClass);

%% Build each format
if ~isfolder(buildFolder)
    mkdir(buildFolder);
end
isBuilt = false(size(formats));
for formatIndex = 1:numel(formats)
    isBuilt(formatIndex) = buildFormat(formats(formatIndex), pluginClass, buildFolder);
end

%% Result
fprintf('Formats built: %d of %d.\n', nnz(isBuilt), numel(formats));
if ~all(isBuilt) && ismac && ~hasXcodebuild()
    fprintf(['Full Xcode is required: on a Mac, generateAudioPlugin calls xcodebuild, ' ...
        'which this Mac does not have (Apple''s Command Line Tools do not contain it). ' ...
        'Install the Xcode application, open it once to accept its license, ' ...
        'and run buildPlugin again.\n']);
end
end

function isBuilt = buildFormat(format, pluginClass, buildFolder)
%BUILDFORMAT Runs generateAudioPlugin for one format and prints where the file is.
%   format        "au", "vst3" or "vst"
%   pluginClass   name of the plug-in class (char)
%   buildFolder   folder for the built file, relative to the current folder (char)
%   isBuilt       true when the built file exists afterward
[flag, extension, installFolder] = describeFormat(format);
builtPath = fullfile(pwd, buildFolder, [pluginClass, extension]);

fprintf('Running generateAudioPlugin %s -outdir %s %s ...\n', flag, buildFolder, pluginClass);
try
    generateAudioPlugin(flag, '-outdir', buildFolder, pluginClass);
catch buildError
    fprintf('The format "%s" was not built. generateAudioPlugin reported:\n%s\n', ...
        format, buildError.message);
    isBuilt = false;
    return
end

% On a Mac a plug-in is a bundle, which MATLAB sees as a folder.
isBuilt = isfolder(builtPath) || isfile(builtPath);
if isBuilt
    fprintf('Built %s\n', builtPath);
    fprintf('  To use it in a DAW on a Mac, copy it to %s\n', installFolder);
else
    fprintf(['generateAudioPlugin %s ended without an error, but %s does not exist. ' ...
        'Look for the built file in %s.\n'], flag, builtPath, fullfile(pwd, buildFolder));
end
end

function [flag, extension, installFolder] = describeFormat(format)
%DESCRIBEFORMAT generateAudioPlugin flag, file extension and Mac install folder of a format.
%   format          "au", "vst3" or "vst"
%   flag            option of generateAudioPlugin that selects the format
%   extension       extension of the built file on a Mac, with the dot
%   installFolder   folder in which DAWs on a Mac look for this format
switch format
    case "au"
        flag = '-au';
        extension = '.component';
        installFolder = '~/Library/Audio/Plug-Ins/Components/';
    case "vst3"
        flag = '-vst3';
        extension = '.vst3';
        installFolder = '~/Library/Audio/Plug-Ins/VST3/';
    otherwise       % "vst"; the arguments block allows no other value
        flag = '-vst';
        extension = '.vst';
        installFolder = '~/Library/Audio/Plug-Ins/VST/';
end
end

function isAvailable = hasXcodebuild()
%HASXCODEBUILD True when the command xcodebuild runs on this Mac.
%   xcodebuild exists only when the full Xcode application is installed and
%   selected (xcode-select); with the Command Line Tools alone the command
%   ends with an error status.
[status, ~] = system('xcodebuild -version');
isAvailable = (status == 0);
end
