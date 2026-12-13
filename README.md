# MUE

Multiband upward/downward feedback compressor with a floor and modeled analog parts. MATLAB `audioPlugin`, entry for the AES MATLAB Plugin Student Hackathon, December 2026. Team: University of Miami, Music Engineering.

## What it does

MUE splits the signal into three bands and runs one automatic gain control loop in each band. Each loop measures the level at the output of its own gain element (a feedback detector) and moves that level toward the band's Threshold: quiet bands are raised, loud bands are lowered, from the same loop. The level is measured with K-weighting (the weighting LUFS uses) or as plain RMS.

What is different from a standard multiband compressor:

- **Feedback detector with upward and downward compression in one loop.** The Attack and Release knobs set the closed-loop times; the loop is kept stable at every ratio.
- **Floor.** Upward compression normally raises reverb tails and hiss. MUE measures each band's input and, below the Floor level, removes the boost and then expands downward. A small trained classifier (logistic regression on the depth below Floor and the slope of the level) holds the Floor back while a band's level rises clearly, so the start of a quiet note is not cut, while decaying tails and steady hiss still get the full Floor. On synthesized test clips it separates the two cases with 90.1 % accuracy, against 50 % for the plain Floor rule (`scripts/trainTailClassifier.m`; details and limits in `FEATURES.md`, F25).
- **Monte Carlo part model.** Each plug-in instance draws its own deviations of resistors, capacitors and transistor pairs. They shift each band's Threshold, loop gain, attack, release and crossover frequencies, separately for left and right, with an optional slow temperature drift.
- **Saturation as peak compression** after each gain element, for the short peaks at note starts.

Intended material: buses and full mixes, first of all in electronic music (synth, drum and mix buses).

## Signal flow

```
in -> crossover (2 frequencies, type dropdown) -> 3 bands
per band:
   band in -> gain element -+-> saturation -> mute -> band gain -> band out
                            |
                            +-> detector (K-weighting or flat -> square -> attack/release) -> level
   gain = gain law(Threshold - level): boost below Threshold, cut above, smoothed corners, limits
   floor: band input level and slope -> removes boost below Floor, then expands downward
sum of bands -> output gain -> out
```

## Build and check

Keep `MUE.m`, `MueXoverType.m`, `MueWeighting.m`, `+mue/`, `+mueview/` and `+config/` together and make that folder the current folder in MATLAB R2026a (Audio Toolbox, DSP System Toolbox, Signal Processing Toolbox):

```matlab
validateAudioPlugin MUE
generateAudioPlugin -au MUE      % or -vst3, or no flag for VST 2
```

These two commands are all that is needed to build the plug-in. The unit tests in `tests/` are the team's own checks and do not have to be run; anyone who wants to run them can use `runtests("tests")`.

With MATLAB R2026a and Xcode 27, `generateAudioPlugin` stops with a message about `MACOSX_DEPLOYMENT_TARGET` 10.15. `scripts/buildPlugin.m` makes the two settings that avoid it: `addpath scripts; buildPlugin`.

## Controls

![MUE control window](docs/ui.png)

The picture shows the grid of the generated plug-in as it was on December 12. Since December 13 the grid is tall (5 columns), in the order of the panel below, and its on/off controls are checkboxes.

| Group | Controls |
|-------|----------|
| Crossover | Xover Type; Low Xover, High Xover (20 Hz to 20 kHz each; a knob turned into the other pushes it along, at least one critical band apart); P1 Res (SVF), P2 Res (SVF) (resonance, state variable type only) |
| Loop | Weighting (K-weighted, flat RMS); Upward 1 to 10; Downward 1 to 20; Attack 0.1 to 200 ms; Release 0.1 to 2000 ms; Floor -90 to -20 dB |
| Each band | Threshold -60 to 0 dB; Gain -24 to +12 dB; Mute |
| Final stage | Saturation; Part Variation; L/R Mismatch; Temp Comp; Auto Gain; Output -24 to +24 dB |

## The panel (MATLAB)

![MUE panel](docs/panel.png)

`plugin = MUE; visualize(plugin)`, or the visualization button of Audio Test Bench, opens MUE's own window. The graph shows the spectrum of the input, the three bands, each band's Threshold and level, the Floor and the two crossovers: drag inside a band to move its Threshold, drag the dashed line to move the Floor, and drag a crossover line to move it; a crossover that meets the other one pushes it along. Below the graph are the main knobs (grab anywhere on a knob and move up or down; double-click for the default), the switches of the analog model, and the Advanced button for the remaining controls. The panel is a MATLAB figure; a generated VST or Audio Unit shows the control grid instead, in the same order.

`addpath scripts; playMue("song.wav")` plays a file through MUE with the panel and a short delay between a control and the ear. For smooth audio inside MATLAB, run `addpath scripts; buildFastProcess` once (MATLAB Coder and a C compiler): it compiles the audio math, which the .m code runs only at about real-time speed. The sound is the same; a generated plug-in does not need it.

## Where things are

- `MUE.m`: plug-in class and controls. `+mue/processFrame.m`: the signal flow. One file in `+mue/` per stage.
- `+mueview/`: the panel in MATLAB.
- `+config/`: every fixed design value.
- `tests/`: unit tests. `scripts/`: measurement plots, offline render, build.
- `FEATURES.md`: every feature considered, its status and the reason for each decision.
- `CLAUDE.md`, `SETUP.md`: rules and setup for the team's AI-assisted work.

## Measurements

All numbers are printed by the scripts in `scripts/` on MATLAB R2026a, with part variation off so that they repeat.

**Attack and release (`plotStepResponse.m`).** A 1 kHz tone in 0.5 s blocks at -40, -12, -40, -6, -40 dBFS, default settings (Attack 10 ms, Release 100 ms). Time until the output level has covered 63 % of its change in dB: 12.4 ms and 11.8 ms after the two steps up, 82.9 ms and 83.5 ms after the two steps down.

![Step response](docs/stepResponse.png)

**Static curve (`plotStaticCurve.m`).** Output level against input level for a 1 kHz sine, for three pairs of Upward and Downward ratio. Below Floor the boost is removed and the level is expanded downward.

![Static curve](docs/staticCurve.png)

**Crossover (`plotBandSum.m`).** With no gain change the three bands add back to the input within 0.00000001 dB for the Linkwitz-Riley type and for the state variable type at resonance 0.5. At resonance 2 the state variable type has a peak of +12.1 dB at the crossover frequency.

![Sum of the bands](docs/bandSum.png)

**Part variation (`plotUnitSpread.m`).** Standard deviations over 100 drawn units: Threshold 0.22 dB, loop gain 0.5 %, attack time 1.6 %, crossover frequency 1.2 %. These follow from common tolerance classes (1 % resistors, 5 % capacitors, 2 mV transistor-pair mismatch), so one unit differs from another by small amounts.

![Spread of 100 units](docs/unitSpread.png)

**Tail-or-note classifier (`trainTailClassifier.m`).** 100 synthesized clips with 400 events, hiss and added reverberation; 70 clips for the fit, 30 for the test. Test accuracy 90.1 % (27,786 samples, half of each class) against 50.0 % for the plain Floor rule. The accuracy is for synthesized clips, not for recordings.

![Classifier test samples](docs/tailClassifier.png)

**Controls.** `scripts/checkControls.m` sets each of the 26 controls to two or three values and compares the measured change of the output with what the control's name says: 26 of 26 rows pass.

**Checks.** `scripts/checkAll.m`: Code Analyzer 0 messages, 70 unit tests pass, `validateAudioPlugin MUE` passes with generated C++ code. Built with Xcode 27.2 as Audio Unit and VST3; Apple's `auval` reports "AU VALIDATION SUCCEEDED".

## Known limits

- The detector's mean-square average is at most 5 ms long, so for tones below about 100 Hz the measured level ripples within each period.
- The saturation has no anti-aliasing yet (F35).
- Crossover coefficients, band gains and the output gain change once per audio frame, so fast knob movements can click.
- The part tolerances are common tolerance classes, not yet values from specific datasheets (F27).

## Use of AI

The hackathon invites AI tools. The team designed the plug-in in discussion and on a whiteboard; Claude Code with the MATLAB Agentic Toolkit wrote and tested the code under the team's direction. References are in `Research Papers/`.
