classdef MUE < audioPlugin
%MUE Multiband upward/downward feedback compressor with a floor and modeled analog parts.
%
%   WHAT THIS PLUG-IN DOES
%   MUE splits the signal into three bands with tunable crossover
%   frequencies and runs one automatic gain control loop in each band. Each
%   loop measures the level at the output of its own gain element (a
%   feedback detector, as in analog compressors) and moves that level
%   toward the band's Threshold: bands below Threshold are raised (upward
%   compression) and bands above Threshold are lowered (downward compression),
%   from the same loop. The level is measured with K-weighting, the
%   weighting that LUFS loudness uses, or as plain RMS. A soft saturation
%   after each gain element compresses the short peaks at note starts.
%
%   WHAT IS NEW, AND WHAT MATERIAL IT IS FOR
%   Upward compression normally raises reverb tails and hiss together with
%   the music. MUE has a Floor: it measures each band's input, removes the
%   boost below the Floor level and then expands downward, so tails fall
%   away instead of rising. A small trained classifier (logistic regression
%   on the depth below Floor and the slope of the level) holds the Floor
%   back while a band's level rises clearly, so the start of a quiet note
%   is not cut. The analog character is not a fixed curve: each
%   plug-in instance draws its own set of part deviations (Monte Carlo
%   sampling of resistor, capacitor and transistor-pair tolerances) that
%   shift each band's Threshold, loop gain, attack, release and crossover
%   frequencies, separately for the left and right channel, with an
%   optional slow temperature drift. MUE is meant for buses and full mixes,
%   first of all in electronic music (synth, drum and mix buses, the
%   material multiband upward/downward compressors such as OTT are used
%   on), and is tuned on that material.
%
%   HOW TO BUILD AND CHECK
%   Keep MUE.m, MueXoverType.m, MueWeighting.m and the folders +mue,
%   +mueview and +config together, make that folder the current folder, then run
%     validateAudioPlugin MUE
%     generateAudioPlugin -au MUE        (or -vst3, or no flag for VST 2)
%   With MATLAB R2026a and Xcode 27, generateAudioPlugin stops with a
%   message about MACOSX_DEPLOYMENT_TARGET 10.15; scripts/buildPlugin.m
%   makes the two settings that avoid it and then builds:
%     addpath scripts; buildPlugin
%   MUE has its own window in MATLAB, the panel:
%     plugin = MUE; visualize(plugin)
%   (in Audio Test Bench: the visualization button). Its graph shows the
%   spectrum of the input, the three bands and each band's Threshold and
%   level; Thresholds, Floor and the two crossovers are dragged on the
%   graph, and a crossover that meets the other one pushes it along.
%   Below the graph are the main knobs, the switches of the analog model
%   and the Advanced section. A generated plug-in shows the same controls
%   on MATLAB's standard grid.
%   Nothing else has to be run. The folders tests and scripts hold the
%   team's own unit tests and measurement plots; the build needs neither.
%
%   The signal flow is in mue.processFrame; every stage is one function in
%   +mue. Fixed design values are in config.internalValues. The list of
%   features, with the reason for each decision, is in FEATURES.md.
%
%   Team: University of Miami, Music Engineering (MUE). AES MATLAB Plugin
%   Student Hackathon, December 2026. AI tools (Claude Code with the MATLAB
%   Agentic Toolkit) were used, as the hackathon invites.
%
%   See also mue.processFrame, config.internalValues, audioPlugin.

%#codegen

    properties
        % --- Crossover ---------------------------------------------------
        XoverType = MueXoverType.StateVariable12   % crossover filter type
        LowXoverHz = 120        % Hz; crossover knob 1
        HighXoverHz = 2500      % Hz; crossover knob 2 (a knob turned into the
                                % other pushes it along: the crossovers stay at
                                % least one critical band apart, mue.spaceCrossovers)
        XoverP1 = 0.5           % resonance (Q) of crossover 1, state variable type
        XoverP2 = 0.5           % resonance (Q) of crossover 2, state variable type

        % --- Gain loop, all bands ------------------------------------------
        Weighting = MueWeighting.KWeighted         % detector weighting
        UpwardRatio = 2         % :1 below Threshold (whole numbers)
        DownwardRatio = 4       % :1 above Threshold (whole numbers)
        AttackMs = 10           % ms; time constant while the level rises
        ReleaseMs = 100         % ms; time constant while the level falls
        FloorDb = -60           % dB; band input level below which the boost
                                % is removed and the band is expanded downward

        % --- Each band -----------------------------------------------------
        LowThresholdDb = -24       % dB; level the low band moves toward
        MidThresholdDb = -24       % dB
        HighThresholdDb = -24      % dB
        LowGainDb = 0           % dB; gain after the low band's loop
        MidGainDb = 0           % dB
        HighGainDb = 0          % dB
        LowMute = false         % true: the low band is silent
        MidMute = false
        HighMute = false

        % --- Final stage ---------------------------------------------------
        Saturation = true           % soft saturation after each gain element
        ComponentVariation = true   % false: all modeled parts are nominal
        LRMismatch = true           % true: left and right have their own parts
        TempComp = false            % false (default): the modeled temperature
                                    % drifts slowly; true: compensated, no drift
        AutoGain = false            % true: output loudness is matched to input loudness
        OutputGainDb = 0            % dB
        MlFloor = true              % true: the trained tail-or-note classifier
                                    % (mue.classifyTail) holds the Floor back at
                                    % the start of a quiet note; false: the Floor
                                    % is a plain level rule
        Bypass = false              % true: the output is the unprocessed input,
                                    % for comparing with it
    end

    properties (Access = private)
        pState              % memory between frames (mue.initState)
        pDrawnComponents    % this instance's part deviations (mue.drawComponentSet)
        pDisplaySamples     % most recent input samples, for the panel in
                            % MATLAB (mueview.openPanel)
        pUseCompiled = false    % true: in MATLAB, process calls the compiled
                                % copy of mue.processFrame (scripts/buildFastProcess.m)
    end

    properties (Constant)
        % Layout of the generated plug-in's window: a tall grid of 5
        % columns. Even rows contain the controls, odd rows their names.
        % The order follows MUE's panel in MATLAB (mueview.openPanel):
        %   main       row 2   ratios, times, output
        %              row 4   Threshold of each band, Floor
        %              row 6   the two crossovers; Bypass at the right
        %   advanced   row 8   Gain of each band, the two resonances
        %              row 10  crossover type, detector weighting, Auto Gain,
        %                      ML Floor
        %              row 12  Mute of each band
        %   analog     row 14  Saturation, Part Variation, L/R Mismatch,
        %                      Temp Comp
        % The window cannot hide the advanced controls, so they follow the
        % main controls in rows of their own. On/off controls are
        % checkboxes: filled is on, empty is off.
        PluginInterface = audioPluginInterface( ...
            audioPluginParameter('XoverType', 'DisplayName', 'Xover Type', ...
                'Mapping', {'enum', 'LinkwitzRiley24', 'StateVariable12'}, ...
                'Style', 'dropdown', 'Layout', [10, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('LowXoverHz', 'DisplayName', 'Low Xover', ...
                'Label', 'Hz', 'Mapping', {'log', 20, 20000}, ...
                'Style', 'rotaryknob', 'Layout', [6, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('HighXoverHz', 'DisplayName', 'High Xover', ...
                'Label', 'Hz', 'Mapping', {'log', 20, 20000}, ...
                'Style', 'rotaryknob', 'Layout', [6, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('XoverP1', 'DisplayName', 'P1 Res (SVF)', ...
                'Label', 'Q', 'Mapping', {'log', 0.5, 4}, ...
                'Style', 'rotaryknob', 'Layout', [8, 4], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('XoverP2', 'DisplayName', 'P2 Res (SVF)', ...
                'Label', 'Q', 'Mapping', {'log', 0.5, 4}, ...
                'Style', 'rotaryknob', 'Layout', [8, 5], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('Weighting', 'DisplayName', 'Weighting', ...
                'Mapping', {'enum', 'KWeighted', 'FlatRMS'}, ...
                'Style', 'dropdown', 'Layout', [10, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('UpwardRatio', 'DisplayName', 'Upward', ...
                'Label', ':1', 'Mapping', {'int', 1, 10}, ...
                'Style', 'rotaryknob', 'Layout', [2, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('DownwardRatio', 'DisplayName', 'Downward', ...
                'Label', ':1', 'Mapping', {'int', 1, 20}, ...
                'Style', 'rotaryknob', 'Layout', [2, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('AttackMs', 'DisplayName', 'Attack', ...
                'Label', 'ms', 'Mapping', {'log', 0.1, 200}, ...
                'Style', 'rotaryknob', 'Layout', [2, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('ReleaseMs', 'DisplayName', 'Release', ...
                'Label', 'ms', 'Mapping', {'log', 0.1, 2000}, ...
                'Style', 'rotaryknob', 'Layout', [2, 4], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('FloorDb', 'DisplayName', 'Floor', ...
                'Label', 'dB', 'Mapping', {'lin', -90, -20}, ...
                'Style', 'rotaryknob', 'Layout', [4, 4], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('LowThresholdDb', 'DisplayName', 'Low Threshold', ...
                'Label', 'dB', 'Mapping', {'lin', -60, 0}, ...
                'Style', 'rotaryknob', 'Layout', [4, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('MidThresholdDb', 'DisplayName', 'Mid Threshold', ...
                'Label', 'dB', 'Mapping', {'lin', -60, 0}, ...
                'Style', 'rotaryknob', 'Layout', [4, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('HighThresholdDb', 'DisplayName', 'High Threshold', ...
                'Label', 'dB', 'Mapping', {'lin', -60, 0}, ...
                'Style', 'rotaryknob', 'Layout', [4, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('LowGainDb', 'DisplayName', 'Low Gain', ...
                'Label', 'dB', 'Mapping', {'lin', -24, 12}, ...
                'Style', 'rotaryknob', 'Layout', [8, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('MidGainDb', 'DisplayName', 'Mid Gain', ...
                'Label', 'dB', 'Mapping', {'lin', -24, 12}, ...
                'Style', 'rotaryknob', 'Layout', [8, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('HighGainDb', 'DisplayName', 'High Gain', ...
                'Label', 'dB', 'Mapping', {'lin', -24, 12}, ...
                'Style', 'rotaryknob', 'Layout', [8, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('LowMute', 'DisplayName', 'Low Mute', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [12, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('MidMute', 'DisplayName', 'Mid Mute', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [12, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('HighMute', 'DisplayName', 'High Mute', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [12, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('Saturation', 'DisplayName', 'Saturation', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [14, 1], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('ComponentVariation', 'DisplayName', 'Part Variation', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [14, 2], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('LRMismatch', 'DisplayName', 'L/R Mismatch', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [14, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('TempComp', 'DisplayName', 'Temp Comp', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [14, 4], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('AutoGain', 'DisplayName', 'Auto Gain', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [10, 3], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('OutputGainDb', 'DisplayName', 'Output', ...
                'Label', 'dB', 'Mapping', {'lin', -24, 24}, ...
                'Style', 'rotaryknob', 'Layout', [2, 5], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('MlFloor', 'DisplayName', 'ML Floor', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [10, 4], 'DisplayNameLocation', 'above'), ...
            audioPluginParameter('Bypass', 'DisplayName', 'Bypass', ...
                'Mapping', {'enum', 'Off', 'On'}, ...
                'Style', 'checkbox', 'Layout', [6, 5], 'DisplayNameLocation', 'above'), ...
            audioPluginGridLayout( ...
                'RowHeight', [20, 90, 20, 90, 20, 90, 20, 90, 20, 44, 20, 36, 20, 36], ...
                'ColumnWidth', [104, 104, 104, 104, 104], ...
                'RowSpacing', 8, 'ColumnSpacing', 8, 'Padding', [12, 12, 12, 12]), ...
            'BackgroundColor', [0.88 0.86 0.80], ...    % bone, the face colour of the panel (mueview.panelStyle)
            'PluginName', 'MUE', ...
            'VendorName', 'UM Music Engineering', ...
            'VendorVersion', '1.0.0', ...
            'UniqueId', 'MUE1', ...
            'InputChannels', 2, ...
            'OutputChannels', 2)
    end

    methods
        function plugin = MUE()
            % Creates the memory and draws this instance's part deviations.
            internal = coder.const(config.internalValues());
            spread = coder.const(config.componentSpread());
            plugin.pState = mue.initState(internal.numBands, internal.numChannels, 44100);
            [plugin.pDrawnComponents, plugin.pState.seed] = mue.drawComponentSet( ...
                MUE.makeSeed(), internal.numBands, internal.numChannels, spread);
            plugin.pDisplaySamples = zeros(internal.displayBufferSamples, 1);
            if coder.target('MATLAB')
                plugin.pUseCompiled = MUE.canUseCompiledProcess();
            end
        end

        function out = process(plugin, in)
            % in, out: [numSamples, 2]. All signal processing is in +mue.
            controls = getControls(plugin);
            components = mue.selectComponentSet(plugin.pDrawnComponents, ...
                plugin.ComponentVariation, plugin.LRMismatch);
            % EXTENSION POINT F22: with a second input bus, the sidechain
            % audio replaces the second `in` below, and getControls reads
            % the three sidechain switches.
            if coder.target('MATLAB') && plugin.pUseCompiled
                % The same function, compiled, because MATLAB runs the
                % per-sample loops of the .m code only at about real-time
                % speed (scripts/buildFastProcess.m).
                [out, plugin.pState] = processFrame_mex(in, in, plugin.pState, ...
                    controls, components);
            else
                [out, plugin.pState] = mue.processFrame(in, in, plugin.pState, ...
                    controls, components);
            end
            % With Bypass on, the processing above still runs, so the
            % levels on the panel stay alive and the sound is settled when
            % Bypass is switched off again.
            if plugin.Bypass
                out = in;
            end
            % The panel exists only in MATLAB, so the generated plug-in
            % does not keep these samples.
            if coder.target('MATLAB')
                plugin.pDisplaySamples = mueview.keepLatestSamples( ...
                    plugin.pDisplaySamples, in);
            end
        end

        function reset(plugin)
            % Called when playback restarts or the sample rate changes.
            plugin.pState = mue.resetState(plugin.pState, getSampleRate(plugin));
        end

        function figureHandle = visualize(plugin)
            % Opens MUE's panel (MATLAB only): the band graph with
            % Thresholds, Floor and crossovers that are dragged with the
            % mouse, the main knobs, the analog switches and the advanced
            % section. Audio Test Bench calls this from its visualization
            % button.
            figureHandle = mueview.openPanel(plugin);
        end

        function inputs = getProcessInputs(plugin)
            % The present inputs of mue.processFrame (MATLAB only):
            %   inputs.state        memory between frames (mue.initState)
            %   inputs.controls     control values (getControls)
            %   inputs.components   part deviations (mue.selectComponentSet)
            %   inputs.usesCompiled true when process calls the compiled
            %                       copy of mue.processFrame
            % scripts/buildFastProcess.m takes their types and sizes from here.
            inputs.usesCompiled = plugin.pUseCompiled;
            inputs.state = plugin.pState;
            inputs.controls = getControls(plugin);
            inputs.components = mue.selectComponentSet(plugin.pDrawnComponents, ...
                plugin.ComponentVariation, plugin.LRMismatch);
        end

        function data = getDisplayData(plugin)
            % What the band display draws (MATLAB only):
            %   data.samples         most recent input samples, mean of the
            %                        channels, size [displayBufferSamples, 1]
            %   data.fs              sample rate in Hz
            %   data.inputLevelDb    level of each band at its input, dBFS,
            %                        size [numBands, 1] (the floor detector)
            %   data.outputLevelDb   level of each band after its gain
            %                        element, dB, size [numBands, 1] (the
            %                        level the loop compares with Threshold)
            % Each level is the power mean of the channels.
            floorLevelRow = 2;      % row of the level in state.floor (mue.computeFloor)
            loopLevelRow = 8;       % row of the level in state.loop (mue.runGainLoop)
            data.samples = plugin.pDisplaySamples;
            data.fs = plugin.pState.fs;
            data.inputLevelDb = MUE.meanLevelDb(plugin.pState.floor(floorLevelRow, :, :));
            data.outputLevelDb = MUE.meanLevelDb(plugin.pState.loop(loopLevelRow, :, :));
        end
    end

    methods (Access = private)
        function controls = getControls(plugin)
            % Collects the control values into the struct that +mue expects.
            % Band values are column vectors, band 1 = low.
            controls.xoverType = double(int32(plugin.XoverType));
            controls.xoverHz = [plugin.LowXoverHz; plugin.HighXoverHz];
            controls.xoverRes = [plugin.XoverP1; plugin.XoverP2];
            controls.weighting = double(int32(plugin.Weighting));
            controls.upwardRatio = plugin.UpwardRatio;
            controls.downwardRatio = plugin.DownwardRatio;
            controls.attackMs = plugin.AttackMs;
            controls.releaseMs = plugin.ReleaseMs;
            controls.floorDb = plugin.FloorDb;
            controls.thresholdDb = [plugin.LowThresholdDb; plugin.MidThresholdDb; plugin.HighThresholdDb];
            controls.bandGainDb = [plugin.LowGainDb; plugin.MidGainDb; plugin.HighGainDb];
            controls.mute = [plugin.LowMute; plugin.MidMute; plugin.HighMute];
            controls.sidechainOn = [false; false; false];
            controls.saturationOn = plugin.Saturation;
            controls.tempComp = plugin.TempComp;
            controls.autoGainOn = plugin.AutoGain;
            controls.mlFloorOn = plugin.MlFloor;
            controls.outputGainDb = plugin.OutputGainDb;
        end
    end

    methods (Static, Access = private)
        function canUse = canUseCompiledProcess()
            % True when the compiled copy of mue.processFrame exists and
            % is newer than every file in +mue and +config (MATLAB only).
            % An older copy would play the code as it was before the last
            % change, so it is not used, and a message says so.
            compiledPath = which('processFrame_mex');
            canUse = false;
            if isempty(compiledPath)
                return
            end
            projectFolder = fileparts(mfilename('fullpath'));
            sources = [dir(fullfile(projectFolder, '+mue', '*.m')); ...
                dir(fullfile(projectFolder, '+config', '*.m'))];
            compiled = dir(compiledPath);
            canUse = compiled.datenum > max([sources.datenum]);
            if ~canUse
                warning('MUE:compiledProcessIsOld', ['The compiled audio math ' ...
                    '(processFrame_mex) is older than the code in +mue or +config, ' ...
                    'so MUE uses the slower .m code. Run buildFastProcess (in ' ...
                    'scripts) to compile it again.']);
            end
        end

        function levelDb = meanLevelDb(channelLevelsDb)
            % Power mean over the channels of levels in dB.
            %   channelLevelsDb   size [1, numChannels, numBands]
            %   levelDb           size [numBands, 1]
            meanPower = mean(10.^(channelLevelsDb / 10), 2);
            levelDb = reshape(10 * log10(meanPower), [], 1);
        end

        function seed = makeSeed()
            % A different whole number (1 .. 2147483646) each time a plug-in
            % instance is created, so that every instance is a different
            % unit: the microseconds of the clock. Two instances created
            % one right after the other are more than a microsecond apart.
            % The same line runs in MATLAB and in the generated plug-in,
            % and it leaves MATLAB's random generator alone.
            % rng('shuffle') is not used here: in the generated plug-in it
            % waits for the clock to advance, which made each new instance
            % take about 1.9 s to load in a host instead of about 0.24 s.
            microseconds = floor(posixtime(datetime('now')) * 1e6);
            seed = 1 + mod(microseconds, 2147483646);
        end
    end
end
