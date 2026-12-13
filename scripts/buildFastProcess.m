function buildFastProcess()
%BUILDFASTPROCESS Compiles MUE's audio math so that MUE runs fast inside MATLAB.
%   buildFastProcess compiles mue.processFrame, with everything it calls,
%   into the file processFrame_mex in the project folder. A MUE object
%   that is created afterward uses the compiled file in MATLAB (Audio Test
%   Bench, the panel, scripts) instead of the .m code. The sound is the
%   same: it is the same code, translated to C by MATLAB Coder.
%
%   Why: mue.runGainLoop computes every sample in a loop, which MATLAB
%   runs slowly. Measured on Sam's Windows laptop on December 13: the .m
%   code needs about 23 ms for 1024 samples at 44.1 kHz, which is all of
%   the 23 ms that real time allows, so audio in Audio Test Bench stutters.
%
%   Inputs and outputs:
%     none
%
%   Requirements: MATLAB Coder and a C compiler (mex -setup C).
%
%   The compiled file is not part of the repository (see .gitignore) and
%   not needed by the judges: a generated plug-in is compiled code already.
%   Run buildFastProcess again after every change of the code in +mue or
%   +config. A MUE object checks this itself: when a file in +mue or
%   +config is newer than the compiled file, it uses the .m code and says
%   so once (see MUE.m, method canUseCompiledProcess).
%
%   buildFastProcess may be called from any current folder: it works in
%   the project folder and restores the caller's current folder when it ends.
%
%   Example, from the project folder:
%     addpath scripts; buildFastProcess
%
%   See also MUE, mue.processFrame, codegen, buildPlugin.

compiledName = 'processFrame_mex';      % name of the compiled function

% This file is in <project folder>/scripts.
projectFolder = fileparts(fileparts(mfilename('fullpath')));
callerFolder = cd(projectFolder);
restoreFolder = onCleanup(@() cd(callerFolder));

% Example inputs tell MATLAB Coder the type and size of every input of
% mue.processFrame. They come from a real MUE object, so they always match
% what MUE.process passes. The audio frame may have any number of samples.
% (A compiled file from before the last code change is expected here, so
% MUE's message about it is switched off for this one object.)
previousWarning = warning('off', 'MUE:compiledProcessIsOld');
inputs = getProcessInputs(MUE);
warning(previousWarning);
numChannels = size(inputs.state.loop, 2);
frameType = coder.typeof(0, [Inf, numChannels], [true, false]);

% The checks that MATLAB Coder adds for debugging are switched off: they
% cost time in the per-sample loop, and the unit tests check the .m code.
mexConfig = coder.config('mex');
mexConfig.IntegrityChecks = false;
mexConfig.ResponsivenessChecks = false;

workFolder = fullfile(tempdir, 'mueFastProcess');
fprintf('Compiling mue.processFrame into %s ...\n', compiledName);
clear(compiledName);        % a loaded copy of the file cannot be replaced
try
    codegen('mue.processFrame', '-config', mexConfig, '-d', workFolder, '-o', compiledName, ...
        '-args', {frameType, frameType, inputs.state, inputs.controls, inputs.components});
catch buildError
    if contains(buildError.message, 'Unable to copy') || isfile([compiledName, '.', mexext])
        error('buildFastProcess:fileInUse', ['The compiled file could not be replaced. ' ...
            'Another MATLAB session is probably using it (Audio Test Bench with MUE, or ' ...
            'the panel). Close that session and run buildFastProcess again.\n\n' ...
            'MATLAB Coder reported:\n%s'], buildError.message);
    end
    rethrow(buildError);
end
fprintf('Done: %s\nCreate a new MUE object to use it.\n', which(compiledName));
end
