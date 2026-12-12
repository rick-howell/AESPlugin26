# MUE

Multiband upward/downward feedback compressor with a floor and modeled analog parts. MATLAB `audioPlugin`, entry for the AES MATLAB Plugin Student Hackathon, December 2026. Team: University of Miami, Music Engineering.

## What it does

MUE splits the signal into three bands and runs one automatic gain control loop in each band. Each loop measures the level at the output of its own gain element (a feedback detector) and moves that level toward the band's Target: quiet bands are raised, loud bands are lowered, from the same loop. The level is measured with K-weighting (the weighting LUFS uses) or as plain RMS.

What is different from a standard multiband compressor:

- **Feedback detector with upward and downward compression in one loop.** The Attack and Release knobs set the closed-loop times; the loop is kept stable at every ratio.
- **Floor.** Upward compression normally raises reverb tails and hiss. MUE measures each band's input and, below the Floor level, removes the boost and then expands downward. A tail-or-note classifier that lets the Floor act only on decaying tails is prepared and switched off (see `FEATURES.md`, F25).
- **Monte Carlo part model.** Each plug-in instance draws its own deviations of resistors, capacitors and transistor pairs. They shift each band's Target, loop gain, attack, release and crossover frequencies, separately for left and right, with an optional slow temperature drift.
- **Saturation as peak compression** after each gain element, for the short peaks at note starts.

Intended material: buses and full mixes, first of all in electronic music (synth, drum and mix buses).

## Signal flow

```
in -> crossover (2 frequencies, type dropdown) -> 3 bands
per band:
   band in -> gain element -+-> saturation -> mute -> band gain -> band out
                            |
                            +-> detector (K-weighting or flat -> square -> attack/release) -> level
   gain = gain law(Target - level): boost below Target, cut above, smoothed corners, limits
   floor: band input level and slope -> removes boost below Floor, then expands downward
sum of bands -> output gain -> out
```

## Build and check

Keep `MUE.m`, `MueXoverType.m`, `MueWeighting.m`, `+mue/` and `+config/` together and make that folder the current folder in MATLAB R2026a (Audio Toolbox, DSP System Toolbox, Signal Processing Toolbox):

```matlab
validateAudioPlugin MUE
generateAudioPlugin -au MUE      % or -vst3, or no flag for VST 2
runtests("tests")
```

With MATLAB R2026a and Xcode 27, `generateAudioPlugin` stops with a message about `MACOSX_DEPLOYMENT_TARGET` 10.15. `scripts/buildPlugin.m` makes the two settings that avoid it: `addpath scripts; buildPlugin`.

## Controls

![MUE control window](docs/ui.png)

| Group | Controls |
|-------|----------|
| Crossover | Xover Type; Low Xover, High Xover (20 Hz to 20 kHz each; the lower value acts as the low crossover); P1, P2 Resonance (state variable type) |
| Loop | Weighting (K-weighted, flat RMS); Upward 1 to 10; Downward 1 to 20; Attack 0.1 to 200 ms; Release 0.1 to 2000 ms; Floor -90 to -20 dB |
| Each band | Target -60 to 0 dB; Gain -24 to +12 dB; Mute |
| Final stage | Saturation; Part Variation; L/R Mismatch; Temp Comp; Auto Gain; Output -24 to +24 dB |

## Where things are

- `MUE.m`: plug-in class and controls. `+mue/processFrame.m`: the signal flow. One file in `+mue/` per stage.
- `+config/`: every fixed design value.
- `tests/`: unit tests. `scripts/`: measurement plots, offline render, build.
- `FEATURES.md`: every feature considered, its status and the reason for each decision.
- `CLAUDE.md`, `SETUP.md`: rules and setup for the team's AI-assisted work.

## Measurements

To be filled in from `scripts/plotStepResponse.m`, `scripts/plotStaticCurve.m`, `scripts/plotBandSum.m` and `scripts/plotUnitSpread.m`.

## Known limits

- The detector's mean-square average is at most 5 ms long, so for tones below about 100 Hz the measured level ripples within each period.
- The saturation has no anti-aliasing yet (F35).
- Crossover coefficients, band gains and the output gain change once per audio frame, so fast knob movements can click.
- The part tolerances are common tolerance classes, not yet values from specific datasheets (F27).

## Use of AI

The hackathon invites AI tools. The team designed the plug-in in discussion and on a whiteboard; Claude Code with the MATLAB Agentic Toolkit wrote and tested the code under the team's direction. References are in `Research Papers/`.
