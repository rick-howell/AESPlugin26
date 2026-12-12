function buildPlugin(formats, install)
%BUILDPLUGIN Validates MUE and builds the plug-in files that a DAW loads.
%   buildPlugin builds an Audio Unit and a VST 3 plug-in from MUE.m.
%   buildPlugin(formats) builds the listed formats: "au" (Audio Unit, Mac
%   only), "vst3" (VST 3) and "vst" (VST 2).
%   buildPlugin(formats, true) also copies each built file into the user's
%   plug-in folder on a Mac, replacing an older copy.
%
%   Steps:
%     1. validateAudioPlugin MUE, the full form with generated C++ code.
%        An error in this step stops buildPlugin.
%     2. generateAudioPlugin, once per format, into the folder build/ of
%        the project.
%     3. For each built file, its path and the folder to copy it to are
%        printed. The file is copied there only when install is true.
%   When generateAudioPlugin fails for a format, its error message is
%   printed and the remaining formats are still tried.
%
%   Inputs:
%     formats   string array of formats to build, default ["au" "vst3"]
%     install   true: copy each built file into ~/Library/Audio/Plug-Ins
%               (default false)
%
%   Output:
%     none
%
%   Requirements: a C++ compiler (mex -setup C++). On a Mac,
%   generateAudioPlugin also calls xcodebuild, which is part of the full
%   Xcode application and not of Apple's Command Line Tools; without it no
%   format can be built, and buildPlugin says so. Xcode's license must have
%   been accepted once (open Xcode and agree).
%
%   Two settings are made for this MATLAB session only (see prepareXcode):
%   the Xcode application is selected when the system setting names the
%   Command Line Tools, and the macOS deployment target is raised to 12.0,
%   because Xcode 27 refuses the 10.15 that MATLAB R2026a asks for.
%   Run buildPlugin in a new MATLAB session (for example with matlab
%   -batch), so that MATLAB looks for the compiler after these settings.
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
    install (1,1) logical = false
end

pluginClass = 'MUE';        % class that is validated and built
buildFolder = 'build';      % folder for the built files, relative to the project folder

% This file is in <project folder>/scripts.
projectFolder = fileparts(fileparts(mfilename('fullpath')));
callerFolder = cd(projectFolder);
restoreFolder = onCleanup(@() cd(callerFolder));

prepareXcode();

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
    isBuilt(formatIndex) = buildFormat(formats(formatIndex), pluginClass, buildFolder, install);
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

function isBuilt = buildFormat(format, pluginClass, buildFolder, install)
%BUILDFORMAT Runs generateAudioPlugin for one format and prints where the file is.
%   format        "au", "vst3" or "vst"
%   pluginClass   name of the plug-in class (char)
%   buildFolder   folder for the built file, relative to the current folder (char)
%   install       true: copy the built file into the user's plug-in folder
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
if isBuilt && install && ismac
    targetFolder = strrep(installFolder, '~', getenv('HOME'));
    targetPath = fullfile(targetFolder, [pluginClass, extension]);
    if ~isfolder(targetFolder)
        mkdir(targetFolder);
    end
    if isfolder(targetPath)
        rmdir(targetPath, 's');     % replace the older copy of the bundle
    end
    copyfile(builtPath, targetPath);
    fprintf('Built %s\n  and copied it to %s\n', builtPath, targetPath);
elseif isBuilt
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

function prepareXcode()
%PREPAREXCODE Makes the Xcode application usable for this MATLAB session.
%   Measured with MATLAB R2026a and Xcode 27.2 on an Apple Silicon Mac:
%   - When xcode-select names Apple's Command Line Tools,
%     generateAudioPlugin cannot find xcodebuild. The environment variable
%     DEVELOPER_DIR selects the Xcode application for this session without
%     a change of the system setting.
%   - MATLAB's plug-in project asks for macOS deployment target 10.15, and
%     Xcode 27 accepts 12.0 and later. A settings file named by the
%     environment variable XCODE_XCCONFIG_FILE overrides the target.
%   Variables that are already set are left as they are.
xcodeDeveloperFolder = '/Applications/Xcode.app/Contents/Developer';
deploymentTarget = '12.0';      % lowest macOS version the built plug-in runs on
if ~ismac
    return
end

if isempty(getenv('DEVELOPER_DIR')) && isfolder(xcodeDeveloperFolder)
    [~, selectedFolder] = system('xcode-select -p');
    if ~contains(selectedFolder, 'Xcode')
        setenv('DEVELOPER_DIR', xcodeDeveloperFolder);
    end
end

if isempty(getenv('XCODE_XCCONFIG_FILE'))
    settingsFile = fullfile(tempdir, 'mueDeploymentTarget.xcconfig');
    fileId = fopen(settingsFile, 'w');
    closeFile = onCleanup(@() fclose(fileId));
    fprintf(fileId, 'MACOSX_DEPLOYMENT_TARGET = %s\n', deploymentTarget);
    setenv('XCODE_XCCONFIG_FILE', settingsFile);
end
end
