# MUE: project rules for every Claude session

MUE is a MATLAB `audioPlugin` for the AES MATLAB Plugin Student Hackathon (deadline: December 13, 2026, 2:00 PM EST). Three people work on it, each through an AI agent. Read this file and `FEATURES.md` before changing anything, and follow the skill `readable-audio-code`.

## What the judges require (kickoff video)

- The plug-in must contain a dynamic range compressor; new and unusual features raise the score.
- Judges receive only the .m files, build the plug-in themselves (MATLAB R2026a, Apple Silicon) and read the code.
- `MUE.m` must start with a comment block: what the plug-in does, what is new, which material it is for. Keep that block true after every change.
- Sound quality and usefulness in a mix affect the score strongly. The look of the interface earns nothing.

## Signal flow (`+mue/processFrame.m`)

```
in -> spaceCrossovers (knobs to frequencies, at least 1 Bark apart) -> splitBands (crossover) -> per band:
        computeFloor (band INPUT level and slope -> boost scale, floor cut)
        runGainLoop  (detector on the gain element's OUTPUT -> computeGainDb -> gain element)
        saturate, mute, band gain
   -> sum of bands -> applyAutoGain (optional) -> output gain -> saturate (the sum, last) -> out
part deviations: drawComponentSet (once per instance) -> selectComponentSet (switches) -> makeLoopParams
temperature: stepDrift (once per frame) -> makeLoopParams
```

## File map

| File | Responsibility |
|------|----------------|
| `MUE.m` | Plug-in class: required comment block, controls (defaults and ranges), state storage, `visualize` and `getDisplayData` for the band display. No DSP math. |
| `MueXoverType.m`, `MueWeighting.m` | Enumerations behind the two dropdown controls. |
| `+mue/processFrame.m` | The whole signal flow for one frame; calls the stage functions. |
| `+mue/designCrossover.m`, `splitBands.m`, `spaceCrossovers.m` | Crossover coefficients; band split with filter memory; knob values to crossover frequencies at least one critical band apart. |
| `+mueview/openPanel.m`, `BandGraph.m`, `Knob.m`, `BoxSwitch.m`, `Selector.m`, `panelStyle.m`, `pushCrossovers.m`, `smoothSpectrumDb.m`, `keepLatestSamples.m` | MUE's panel in MATLAB (`visualize(plugin)`): window and layout; band graph (spectrum, bands, Thresholds, Floor, crossovers, dragged with the mouse); the three kinds of controls; colours and sizes; spectrum in third-octave bands; buffer of recent input. Not part of the generated plug-in; not bound by rule 3. |
| `+mue/designKWeighting.m` | K-weighting (LUFS) biquads for any sample rate. |
| `+mue/computeFloor.m`, `classifyTail.m`, `makeFloorParams.m` | Floor; tail-or-note classifier (on, weights in `config.internalValues`, fitted by `scripts/trainTailClassifier.m`); floor coefficients. |
| `+mue/runGainLoop.m` | Per-sample loop of one band: detector, stereo link, gain law, gain element. |
| `+mue/computeGainDb.m`, `makeGainLaw.m` | Static gain law with knee and limits; slopes from ratios. |
| `+mue/makeLoopParams.m` | Knobs + part deviations + temperature -> loop coefficients. |
| `+mue/saturate.m` | Soft saturation after the gain element. |
| `+mue/applyAutoGain.m` | Loudness of the output matched to the input's (Auto Gain switch). |
| `+mue/drawComponentSet.m`, `selectComponentSet.m`, `randomNormal.m`, `stepDrift.m` | Monte Carlo part model and temperature drift. |
| `+mue/initState.m`, `resetState.m` | Memory between frames. |
| `+config/internalValues.m` | Every fixed design value that is not a control. |
| `+config/componentSpread.m` | Part tolerances. |
| `tests/` | One `matlab.unittest` class per function group. |
| `submission/` | The five `.m` files sent to the hackathon form (December 13, 2026): the same plug-in with every function inside `MUE.m`. Not edited by hand. |
| `vst/` | MUE as a VST3, AU and standalone plug-in built with JUCE: the C++ that MATLAB Coder generates (`Engine/`) and a hand-written window (`Source/`). See `vst/README.md`. Not part of the hackathon entry. |
| `WRITEUP.md` | Draft of the document for the judges: what is new, the reason for each decision, measured results, limits. One part per team member. |
| `VALIDATION.md` | Who checks which of the 26 controls, how to hear the plug-in, tables for the results, facts about the submission and the interface. |
| `scripts/` | `playMue.m` (listen in MATLAB with a short delay), `buildFastProcess.m` (compiles the audio math for MATLAB), `checkAll.m` (full check), `plotStepResponse.m`, `plotStaticCurve.m`, `plotBandSum.m`, `plotUnitSpread.m`, `renderFile.m` (process an audio file), `buildPlugin.m`, `trainTailClassifier.m` (fits the classifier weights), `checkControls.m` (measures for each of the 26 controls whether the output changes as its name says). Not needed by the plug-in. |

## Rules

1. **Where numbers live.** Control defaults and ranges: `MUE.m` only (and the table below). Every other design value: `+config/internalValues.m` or `+config/componentSpread.m`. No numbers typed inside `+mue` except physical or mathematical constants.
2. **Function contracts.** Do not change the inputs or outputs of a `+mue` function without updating its help block, its test, every caller and this file in the same commit.
3. **Pure functions.** `+mue` functions get state in and return state out. No globals, no `persistent`, no plotting, no file access, no `rand` or `randn` (use `mue.randomNormal`).
4. **Code generation.** Everything reachable from `MUE.process` must pass C++ code generation: fixed sizes, a struct gets all its fields before it is read, `coder.const(config.internalValues())` for constants. Use only MATLAB, Signal Processing Toolbox, DSP System Toolbox and Audio Toolbox there.
5. **Extension points.** Advanced features have a marked place: `grep -rn "EXTENSION POINT" .` Each mark names a feature ID from `FEATURES.md`. Build the feature at its mark; keep the mark's comment up to date or remove it when the feature is done.
6. **Before every commit:** `matlab -batch "addpath('scripts'); ok = checkAll(); exit(double(~ok))"` must print PASS (Code Analyzer clean, all tests pass, `validateAudioPlugin MUE` passes).
7. **One feature, one branch.** Write your user's name in the feature's row in `FEATURES.md`, work on a branch named like `f26-gain-cell`, open a pull request. Sam merges.
8. **Reasons.** When the team decides something, record the decision and its reason in the feature's row in `FEATURES.md`. The submission document is written from those rows.
9. **Papers.** Cite a paper in a comment when an algorithm comes from it; give an equation number only after checking it in the PDF in `Research Papers/`.

## Controls (defined in `MUE.m`)

| Property | Display name | Range | Default |
|----------|--------------|-------|---------|
| `XoverType` | Xover Type | LinkwitzRiley24, StateVariable12 | StateVariable12 |
| `LowXoverHz`, `HighXoverHz` | Low Xover, High Xover | 20 to 20000 Hz, log (a knob turned into the other pushes it; at least 1 Bark apart) | 120, 2500 |
| `XoverP1`, `XoverP2` | P1 Res (SVF), P2 Res (SVF) | Q 0.5 to 4, log (state variable type only) | 0.5 |
| `Weighting` | Weighting | KWeighted, FlatRMS | FlatRMS |
| `UpwardRatio` | Upward | 1 to 10, whole numbers | 3 |
| `DownwardRatio` | Downward | 1 to 20, whole numbers | 5 |
| `AttackMs` | Attack | 0.1 to 200 ms, log | 10 |
| `ReleaseMs` | Release | 0.1 to 2000 ms, log | 100 |
| `FloorDb` | Floor | -90 to -20 dB | -60 |
| `LowThresholdDb`, `MidThresholdDb`, `HighThresholdDb` | Low/Mid/High Threshold | -60 to 0 dB | -24 |
| `LowGainDb`, `MidGainDb`, `HighGainDb` | Low/Mid/High Gain | -24 to +12 dB | 0 |
| `LowMute`, `MidMute`, `HighMute` | Low/Mid/High Mute | Off, On | Off |
| `Saturation` | Saturation | Off, On | On |
| `ComponentVariation` | Part Variation | Off, On | On |
| `LRMismatch` | L/R Mismatch | Off, On | On |
| `TempComp` | Temp Comp | Off, On (Off = the temperature drifts; On = no drift) | Off |
| `AutoGain` | Auto Gain | Off, On | Off |
| `OutputGainDb` | Output | -24 to +24 dB | 0 |
| `MlFloor` | ML Floor | Off, On (On = the classifier F25 acts on the Floor) | On |
| `Bypass` | Bypass | Off, On (On = output is the unprocessed input) | Off |

Two windows show the controls. In MATLAB, `visualize(plugin)` opens MUE's panel (`+mueview/openPanel.m`): band graph on which Thresholds, Floor and crossovers are dragged, main knobs, analog strip, Advanced section. A generated plug-in shows a 5-column grid defined at the end of `PluginInterface` in `MUE.m` (even rows hold controls, odd rows their names; rows grouped as main, advanced, analog; on/off controls are checkboxes); `parameterTuner(MUE)` shows that grid without a DAW. The panel repeats the ranges of the controls it moves (`mueview.BandGraph`, `openPanel.m`): change them together with `MUE.m`.

Stereo in, stereo out, no added latency. Sample rates: every rate `validateAudioPlugin` tests (8 kHz to 192 kHz). Defaults are temporary until the listening tests.

## Facts about the detector

- Two stages (`+mue/runGainLoop.m`): a short mean-square average (a quarter of the shorter of Attack and Release, at most 5 ms), then attack and release smoothing of the level in dB.
- It reads the mean-square level (RMS, or K-weighted), not the peak level, also when Attack is shorter than Release.
- A level change takes about the Attack or Release value whatever its size, because the smoothing acts on dB and the loop divides its coefficients by 1 + loop gain (`compensateLoopTimes`). `tests/runGainLoopTest.m` checks this for 2 dB and 20 dB steps.
- Tones below about 100 Hz are averaged over less than one period, so the measured level ripples there (`maxMeanSquareTimeMs`).
- K-weighting with Attack and Release as smoothing times is "LUFS-style". It is not a LUFS meter, which averages over a fixed 400 ms window.

## Where to look when something sounds wrong

| Symptom | Look in |
|---------|---------|
| Gain flutters or the level oscillates | `+mue/runGainLoop.m` (coefficient division by 1 + loop gain), `maxSmoothingCoeff` |
| A band is too loud after silence, or note starts jump out | `maxBoostDb`, Attack, `+mue/saturate.m` |
| Tails cut off too early or quiet notes disappear | `+mue/computeFloor.m`, `floorKneeDb`, `floorExpansionRatio`, classifier (F25) |
| Coloration with all ratios at 1 | `+mue/designCrossover.m`, `tests/splitBandsTest.m` |
| Clicks when a crossover knob moves | coefficients change once per frame in `+mue/processFrame.m` |
| Left and right differ | `LRMismatch`, `+mue/drawComponentSet.m`, `stereoLinkPct` |
| `validateAudioPlugin` fails at code generation | rule 4 above; the error names the file and line |

## Commands

```
matlab -batch "addpath('scripts'); ok = checkAll(); exit(double(~ok))"   # full check
matlab -batch "runtests('tests')"                                        # tests only
matlab -r "addpath('scripts'); playMue('song.wav')"                       # listen in MATLAB: panel + low-latency audio, until the panel is closed
matlab -batch "addpath('scripts'); buildFastProcess"                     # compile the audio math for smooth audio inside MATLAB; again after changes in +mue or +config
matlab -batch "validateAudioPlugin MUE"                                  # plug-in check with code generation
matlab -batch "generateAudioPlugin -au -outdir build MUE"                # Audio Unit, as the judges build it
```
