function ok = checkAll()
%CHECKALL Runs the Code Analyzer, the unit tests and the plug-in validation of MUE.
%   ok = checkAll() runs three checks in the project folder (the folder
%   that contains MUE.m). Each check prints one line that starts with PASS
%   or FAIL, and a last line gives the overall PASS or FAIL:
%     1. Code Analyzer (checkcode) on every .m file in the project folder,
%        +mue, +config, tests and scripts. Each message is printed with its
%        file and line. PASS means no message at all.
%     2. Unit tests, runtests("tests"). The numbers of passed and failed
%        tests are printed, with the names of the failed tests. PASS also
%        when no tests exist yet.
%     3. validateAudioPlugin MUE. With a configured C++ compiler the full
%        form runs, which also generates C++ code and runs it. Without one,
%        validateAudioPlugin -nomex MUE runs. The line says which form ran.
%   The text that runtests and validateAudioPlugin print themselves is
%   shown only when their check fails.
%
%   Input:
%     none
%
%   Output:
%     ok   logical scalar, true when all three checks passed
%
%   Use before every commit, from the project folder:
%     matlab -batch "addpath('scripts'); ok = checkAll(); exit(double(~ok))"
%   checkAll may be called from any current folder: it finds the project
%   folder from its own location, works there, and restores the caller's
%   current folder when it ends.
%
%   See also checkcode, runtests, validateAudioPlugin, buildPlugin.

% Folders whose .m files the Code Analyzer reads, relative to the project
% folder ("" is the project folder itself).
codeFolders = ["", "+mue", "+config", "tests", "scripts"];
testFolder = "tests";       % folder that runtests reads
pluginClass = "MUE";        % class that validateAudioPlugin checks

% This file is in <project folder>/scripts.
projectFolder = fileparts(fileparts(mfilename('fullpath')));
callerFolder = cd(projectFolder);
restoreFolder = onCleanup(@() cd(callerFolder));

isCodeClean = checkCodeAnalyzer(codeFolders);
areTestsPassed = checkUnitTests(testFolder);
isPluginValid = checkPluginValidation(pluginClass);

ok = isCodeClean && areTestsPassed && isPluginValid;
if ok
    printVerdict(true, "all three checks passed");
else
    printVerdict(false, "at least one check failed");
end
end

function isClean = checkCodeAnalyzer(codeFolders)
%CHECKCODEANALYZER Runs checkcode on the .m files of the listed folders.
filePaths = listCodeFiles(codeFolders);
linesOfFile = cell(numel(filePaths), 1);
for k = 1:numel(filePaths)
    linesOfFile{k} = describeMessages(filePaths(k));
end
messageLines = vertcat(linesOfFile{:});

isClean = isempty(messageLines);
printVerdict(isClean, sprintf("Code Analyzer: %d messages in %d files", ...
    numel(messageLines), numel(filePaths)));
printDetails(messageLines);
end

function filePaths = listCodeFiles(codeFolders)
%LISTCODEFILES Paths of the .m files directly inside each listed folder.
%   A folder that does not exist contributes no files.
pathsOfFolder = cell(numel(codeFolders), 1);
for k = 1:numel(codeFolders)
    files = dir(fullfile(codeFolders(k), "*.m"));
    pathsOfFolder{k} = fullfile(codeFolders(k), string({files.name}'));
end
filePaths = vertcat(pathsOfFolder{:});
end

function lines = describeMessages(filePath)
%DESCRIBEMESSAGES One text line per Code Analyzer message of one file.
messages = checkcode(filePath, '-struct');
lines = strings(numel(messages), 1);
for k = 1:numel(messages)
    lines(k) = sprintf("%s, line %d: %s", filePath, messages(k).line, messages(k).message);
end
end

function arePassed = checkUnitTests(testFolder)
%CHECKUNITTESTS Runs runtests on the test folder and prints the counts.
outputText = '';
problem = MException.empty;
results = [];
if isfolder(testFolder)
    [outputText, problem, outputs] = runQuietly(@() runtests(testFolder), 1);
    results = outputs{1};
end

if ~isempty(problem)
    arePassed = false;
    printVerdict(false, "Unit tests: runtests stopped with an error");
    printDetails(splitlines(string(problem.message)));
elseif isempty(results)
    arePassed = true;
    printVerdict(true, sprintf("Unit tests: no tests exist in %s/ yet", testFolder));
else
    isFailed = [results.Failed];
    arePassed = ~any(isFailed);
    printVerdict(arePassed, sprintf("Unit tests: %d passed, %d failed", ...
        nnz([results.Passed]), nnz(isFailed)));
    printDetails("failed: " + string({results(isFailed).Name}'));
end
if ~arePassed
    printDetails(splitlines(string(outputText)));
end
end

function isValid = checkPluginValidation(pluginClass)
%CHECKPLUGINVALIDATION Runs validateAudioPlugin in the form the compiler setup allows.
hasCppCompiler = ~isempty(mex.getCompilerConfigurations('C++', 'Selected'));
if hasCppCompiler
    validationArgs = {char(pluginClass)};
    formNote = "full form, with generated C++ code";
else
    validationArgs = {'-nomex', char(pluginClass)};
    formNote = "-nomex form, because no C++ compiler is configured";
end

[outputText, problem] = runQuietly(@() validateAudioPlugin(validationArgs{:}), 0);
isValid = isempty(problem);
printVerdict(isValid, sprintf("validateAudioPlugin %s (%s)", ...
    strjoin(validationArgs), formNote));
if ~isValid
    printDetails(splitlines(string(outputText)));
    printDetails(splitlines(string(problem.message)));
end
end

function [outputText, problem, outputs] = runQuietly(action, numOutputs)
%RUNQUIETLY Runs action() without printing; returns its text, error and outputs.
%   action       function handle without inputs
%   numOutputs   number of outputs to request from the action
%   outputText   text the action printed (char)
%   problem      MException the action threw; empty when it ran to its end
%   outputs      cell, size [1, numOutputs], with the outputs of the action
%                (empty cells when the action threw an error)
%
%   The error is caught inside the captured call, because evalc discards
%   the captured text when an error leaves it.
problem = MException.empty;
outputs = cell(1, numOutputs);
outputText = evalc('runCaught()');

    function runCaught()
        try
            [outputs{:}] = action();
        catch thrown
            problem = thrown;
        end
    end
end

function printVerdict(isPassed, description)
%PRINTVERDICT Prints one line that starts with PASS or FAIL.
if isPassed
    fprintf("PASS  %s\n", description);
else
    fprintf("FAIL  %s\n", description);
end
end

function printDetails(lines)
%PRINTDETAILS Prints text lines indented under a PASS or FAIL line.
for k = 1:numel(lines)
    fprintf("      %s\n", lines(k));
end
end
