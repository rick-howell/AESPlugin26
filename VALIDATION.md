# Validation: who checks which controls (evening of December 12)

MUE has 26 controls: 16 knobs, 2 dropdowns, 8 switches. The split below gives each person the part closest to their background. It is a suggestion; to swap, change the names here and in `WRITEUP.md`.

| Part | Owner | Controls | Code | Plot script |
|---|---|---|---|---|
| A: crossover and analog model | Rick | Xover Type, Low Xover, High Xover, P1, P2, Saturation, Part Variation, L/R Mismatch, Temp Comp (9) | `+mue/designCrossover.m`, `splitBands.m`, `saturate.m`, `drawComponentSet.m`, `selectComponentSet.m`, `stepDrift.m`, `+config/componentSpread.m` | `plotBandSum`, `plotUnitSpread` |
| B: compressor loop | Sahan | Weighting, Upward, Downward, Attack, Release, Low/Mid/High Threshold (8) | `+mue/runGainLoop.m`, `computeGainDb.m`, `makeGainLaw.m`, `makeLoopParams.m`, `designKWeighting.m` | `plotStepResponse`, `plotStaticCurve` |
| C: Floor, classifier, levels, output | Sam | Floor, Low/Mid/High Gain, Low/Mid/High Mute, Auto Gain, Output (9) | `+mue/computeFloor.m`, `classifyTail.m`, `applyAutoGain.m`, `processFrame.m` | `trainTailClassifier` |

## A control is validated when

1. **Measured:** its row in `scripts/checkControls.m` says PASS. The script sets each control to two or three values and compares the measured change of the output with what the control's name says (`addpath scripts; checkControls`, about 1 minute). On December 12 all 26 rows were PASS; the numbers are in the tables below.
2. **Heard:** on electronic material (drum bus, synth bus, full mix) the control changes the sound as its name says over its whole range, without clicks, and its default is a usable starting value.
3. **Recorded:** its row in the table of your part below is filled in.
4. **Written:** the reason for it is in your part of `WRITEUP.md`.

A change to a default or a range goes into `MUE.m` and the control table in `CLAUDE.md`. A change to a fixed value goes into `+config/internalValues.m`. Each change on its own branch with a pull request; Sam merges (rule 7 in `CLAUDE.md`).

## How to hear MUE

- In MATLAB, no compiler needed: `audioTestBench(MUE)` plays a file through the plug-in and shows all 26 controls.
- A file, offline: `addpath scripts; s.UpwardRatio = 3; renderFile("song.wav", "", s)` writes `scripts/output/song_mue.wav`.
- In a DAW (Mac with Xcode, or Windows with Visual Studio): `addpath scripts; buildPlugin(["au" "vst3"], true)`, then a plug-in rescan in the DAW.

## How to start an agent that has the context

After `git pull` (or `git clone https://github.com/rick-howell/AESPlugin26`), open Claude Code in the project folder. It reads `CLAUDE.md` by itself (rules, signal flow, file map, control table) and loads the two skills in `.claude/skills`. A first message such as "I am Rick. Read FEATURES.md, VALIDATION.md and WRITEUP.md. I am checking part A." gives the agent every decision the team made, with its reason. `SETUP.md` lists the installs.

The dictated brainstorm, the whiteboard photos and the two videos are not in the repository; what the team decided from them is in `FEATURES.md`. An idea you remember that has no row there needs a new row.

## Part A (Rick): crossover and analog model

Questions that only listening can answer:
- State variable type: at resonance 2 the crossover adds a 12 dB peak. Is the range of P1 and P2 (0.5 to 4) usable, or should it be narrower?
- Saturation: with the ceiling at 0 dBFS each of the two tanh stages (band, then sum) lowers a peak at -6 dBFS by 0.7 dB and a peak at -20 dBFS by 0.03 dB; a sine with a 0 dBFS peak passes both stages and comes out with a peak of -3.9 dBFS. So the saturation acts only near full scale and is strong there. Is 0 dBFS the right value for `saturationCeilingDb`, and is On the right default?
- Part Variation: the spread is small (Threshold 0.22 dB, crossover frequency 1.2 %). Can it be heard, and should the tolerance classes in `+config/componentSpread.m` follow datasheet values (F27)?

Found by the measurements and changed on December 12:
- **Time to open an instance.** The built plug-in took up to 1 s to open each instance, because `rng('shuffle')` in generated code waits for the clock to advance. The seed now comes from the clock in microseconds. Apple's `auval` reports 3.7 ms and 0.1 ms to open the Audio Unit (before: 587 ms and 1000 ms), and six instances of the built VST3 in one host still give six different outputs (levels of a 1 kHz tone within 0.3 dB of each other).

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Xover Type | StateVariable12 (was LinkwitzRiley24) | sum of the bands within 0.000 dB of the input for both types; band slope 24.1 and 11.7 dB per octave | The state variable type with its resonances sounds great. | Default changed to StateVariable12 (December 13). |
| Low Xover | 120 Hz | low band is 6.02 dB down at the knob frequency (120, 500 Hz); exchanged knob values: see the note below the table | Default works well. The knobs could pass each other. | Knobs push each other and stay at least 1 Bark apart (`mue.spaceCrossovers`, December 13). |
| High Xover | 2500 Hz | high band is 6.02 dB down at the knob frequency (2500, 6000 Hz) | Default works well. | Same as Low Xover. |
| P1 Res (SVF) | 0.5 | resonance 0.5 to 2: +12.04 dB at its own crossover, +0.04 dB at the other | Sounds great; the full range 0.5 to 4 is usable. No effect with LinkwitzRiley24, which keeps a fixed Q for its flat sum. | Range kept. Renamed from P1 Resonance, because the generated window cannot grey out a knob that does nothing in Linkwitz-Riley mode. |
| P2 Res (SVF) | 0.5 | resonance 0.5 to 2: +12.03 dB at its own crossover, +0.01 dB at the other | Same as P1. | Range kept. Renamed from P2 Resonance, for the same reason. |
| Saturation | On | tone with a +6 dBFS peak: peak -2.33 dBFS out (off: +5.99); tone with a -36 dBFS peak: -0.001 dB | 0 dBFS is the right ceiling; works as a simple peak limiter. | None: On stays the default. |
| Part Variation | On | off: two objects give the same output; on: a tone's level differs by 0.31 dB between two objects (new value on every run) | Subtle, on purpose. | None. |
| L/R Mismatch | On | off: left and right are the same; on: a tone's level differs by 0.25 dB between left and right (new value on every run) | A mono source stays basically in the centre; the subtle widening sounds good. | None. |
| Temp Comp | Off (drift); was On (no drift) | off: the level of a steady tone moves by 0.10 dB within 5 s; on: 0.00 dB | Off: the drift is not audible to an average listener; an A-B null test shows it. Meant as subtle analog warmth. | Default changed to Off (December 13, Sam): the unit drifts like uncompensated analog hardware unless the user switches the compensation on. |

Crossover knobs (changed December 13): with the knob values exchanged (Low 2500 Hz, High 120 Hz) the crossovers sit 1 Bark apart around the knobs' centre on the Bark scale; `checkControls` measures where they sit and the band level at each.

## Part B (Sahan): compressor loop

Questions that only listening can answer:
- Defaults (Upward 2, Downward 4, Attack 10 ms, Release 100 ms, Thresholds -24 dB): how do they compare with OTT on the same material, and which defaults should replace them?
  **Answer (Sahan, December 13, drum bus):** Upward 3 and Downward 5 as the new defaults; Attack, Release and Thresholds kept. Compared with OTT in a DAW (built VST3) on drums, bass and a synth line: MUE performs very similarly to OTT, as a multiband compander that can shape the frequency content of the sound; the expansion Floor is an improvement over OTT, and with `maxBoostDb` at 12 dB the note starts no longer pop. A 15 dB boost for more "oomph" was first not taken (note-start jump 13.1 dB, close to the 13.7 dB of 18 dB), then chosen after the clipping fix (see the next answer). The full mix also sounded good. Inside MATLAB, Audio Test Bench and `playMue` did not play MUE without gaps on Sahan's laptop, so the listening was done with the built VST3.
- Note starts after a quiet passage: in the measured step response the output is 12 to 13 dB above its settled level for about the Attack time. Is that the wanted emphasis, or should `maxBoostDb` (18 dB) be lower?
  **Answer (Sahan, December 13): lowered to 12 dB.** On a drum bus with Auto Gain on and Output at 0 dB, the peaks rose and the hits sounded too "poppy"; other Attack and Threshold values did not help, Upward 1 removed it. The jump is the boost that is still in place when a note arrives, so it follows `maxBoostDb` almost dB for dB. Measured with a 1 kHz tone stepping from -54 to -18 dBFS: overshoot 13.7 dB (18 dB), 11.9 dB (12 dB), 9.8 dB (9 dB). On a synthetic drum loop at -18 dBFS with Saturation off, the peak at equal loudness rose 2.6 dB with 18 dB and 1.1 dB with 12 dB. The price: a quiet band is lifted by at most about 11 dB instead of 17 dB. 12 dB sounded right on the drum bus. **Then raised to 15 dB (Sahan, December 13, after the clipping fix of PR #3):** with Auto Gain and the last saturation keeping the output below 0 dBFS, 15 dB gives back a little of the pop as punch. Overshoot 13.1 dB, largest lift of a quiet tone 13.8 dB at Upward 4.
- Attack or Release below 1 ms on bass: tones below about 100 Hz make the measured level ripple. Is the distortion acceptable?
  **Answer (Sahan, December 13):** yes. The distortion sounds good; the range down to 0.1 ms stays.
- K-weighted against Flat RMS on bass-heavy material: is the difference audible and is K-weighted the right default?
  **Answer (Sahan, December 13): Flat RMS is the new default.** K-weighting counts the high frequencies louder, and to Sahan's ears it held back the high end more than flat RMS did. This changes the team's first choice (F07, "start with LUFS"); K-weighting stays as the second choice.

Found by the measurements, for the owner of this part to decide:
- **Knee and high ratios.** The 6 dB knee is applied to the detected output level. In input level it covers 3 dB times the ratio above Threshold: 12 dB at 4:1, 60 dB at 20:1. So Downward 20 acts like about 12:1 (the output rises 0.99 dB while the input rises from -12 to 0 dBFS), and with Upward 2 and Downward 20 an input at Threshold comes out 1.7 dB below Threshold. Downward 4 follows 4:1 from 12 dB above Threshold upward. A possible change: divide the knee width by the ratio on each side of Threshold, so that the knee covers 6 dB of input level (`+mue/makeGainLaw.m`, `+mue/computeGainDb.m`).
  **Decided (Sahan, December 13): changed** on branch `f10-knee-input-width`. Measured with a 1 kHz tone, mid band alone, Saturation off: at Downward 20 the output rises 0.60 dB while the input rises from -12 to 0 dBFS (before: 1.03 dB; 20:1 gives 0.60); with Upward 2 and Downward 20 an input at Threshold comes out 0.85 dB below Threshold (before: 1.87 dB; the rest is the K-weighting, which reads a 1 kHz tone 0.7 dB high, and 0.15 dB of crossover loss). Downward 4 above 12 dB from Threshold is unchanged. `checkControls`: DownwardRatio at 20 gives -23.50 dBFS (formula -23.4; before -24.2).
- **Neighbouring bands.** With all three bands on, a 1 kHz tone at -12 dBFS comes out at -19.4 dBFS; with the mid band alone it comes out at -21.1 dBFS. The high band raises the quiet part of the tone that the crossover sends to it.
  **Decided (Sahan, December 13): kept.** Measured again with the December 13 defaults (state variable crossover, Upward 3, Downward 5, largest boost 12 dB; 1 kHz tone, Saturation off): all three bands minus mid band alone is +1.4, +2.2, +4.0, +5.2 dB at -44, -34, -24, -12 dBFS input; with the Linkwitz-Riley crossover +0.2, +0.4, +0.8, +2.3 dB. So a loud sound near a crossover gets less downward compression than the Downward knob says: at -12 dBFS the whole plug-in acts like about 1.7:1 at Downward 5 (this is also why Downward 4 and 5 measure almost the same). The reason to keep it: the state variable crossover was chosen on purpose to emulate analog imperfection, and its gentler 12 dB per octave slopes, which cause most of the effect, are part of that choice. Linkwitz-Riley is the setting for tighter control of loud sounds.

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Weighting | FlatRMS (was KWeighted) | output with KWeighted minus output with FlatRMS: +3.10 dB for a 40 Hz tone, -1.67 dB for an 8 kHz tone (K-weighting predicts +3.13 and -1.67) | K-weighting held back the high end more than flat RMS | default FlatRMS (December 13) |
| Upward | 3 (was 2) | tone 10 dB below Threshold, mid band alone, ratios 1, 2, 4: -34.2, -29.2, -26.6 dBFS (formula: -34, -29, -26.5). The tone moved from 20 to 10 dB below Threshold, because 4:1 at 20 dB needs 15 dB of boost, the whole largest boost | drum bus: the peaks rose at the default; Upward 1 gave back essentially the dry signal. With the lower `maxBoostDb`, 3 sounded like a good starting point | default 3 (December 13). With the 12 dB cap, Upward 2 reaches the cap 24 dB below Threshold and Upward 3 already 18 dB below, so 3 keeps the knob doing useful work |
| Downward | 5 (was 4) | tone 12 dB above Threshold, mid band alone, ratios 1, 4, 20: -12.2, -21.1, -23.5 dBFS (formula: -12, -21, -23.4) | drum bus: 5 sounded like a good starting point | default 5 (December 13). Through all three bands a 1 kHz tone comes out at most 0.3 dB lower with 5 than with 4 (neighbouring bands and saturation shape the loud end), so the change is small |
| Attack | 10 ms | knob 2, 20, 200 ms: 2.8, 22.4, 230.5 ms; at 10 ms with the new defaults: 11.3 and 10.0 ms (`plotStepResponse`) | drum bus: other Attack values did not remove the pop at note starts (solved by `maxBoostDb`) | none |
| Release | 100 ms | knob 5, 100, 2000 ms: 7.0, 84.4, 1570 ms; at 100 ms with the new defaults: 88.0 and 89.3 ms (`plotStepResponse`) | below 1 ms on bass: the distortion sounds good | none |
| Low Threshold | -24 dB | Threshold +6 dB: the band's tone +2.96 dB (formula: +3.0; with the 12 dB boost it was +2.21, because K-weighting reads the 40 Hz tone 6 dB low and the loop worked near the cap), other bands at most 0.01 dB | drum bus: other Threshold values did not remove the pop (solved by `maxBoostDb`) | none |
| Mid Threshold | -24 dB | Threshold +6 dB: the band's tone +2.99 dB, other bands at most 0.03 dB | as Low Threshold | none |
| High Threshold | -24 dB | Threshold +6 dB: the band's tone +2.98 dB, other bands 0.00 dB | as Low Threshold | none |

## Part C (Sam): Floor, classifier, levels and output

Questions that only listening can answer:
- Floor at -60 dB on a recording with a reverb tail and hiss: does the tail fall away instead of rising, and is the start of a quiet note after silence kept?
- Auto Gain: does the loudness stay the same when the compression is switched in, and does the 1 s average cause audible level movement?

Also in this part: a check of a new clone in an empty folder (`checkAll`, Audio Unit build, `auval`), and the upload.

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Floor | -60 dB | tone at -70 dBFS with Floor -90, -60, -40 dB: -55.2, -75.9, -96.2 dBFS out (December 13, after `maxBoostDb` went from 18 to 15 dB in part B; before: -52.2, -75.6, -96.1) | | |
| Low Gain | 0 dB | +6 dB: the band's tone +5.96 dB, other bands at most 0.04 dB | | |
| Mid Gain | 0 dB | +6 dB: the band's tone +5.98 dB, other bands at most 0.08 dB | | |
| High Gain | 0 dB | +6 dB: the band's tone +5.96 dB, other bands at most 0.01 dB | | |
| Low Mute | Off | the band's tone 40.5 dB lower (the rest reaches the next band through the crossover) | | |
| Mid Mute | Off | the band's tone 45.1 dB lower | | |
| High Mute | Off | the band's tone 41.7 dB lower | | |
| Auto Gain | Off | pink noise at -30 dBFS, output loudness minus input loudness: +5.28 dB off, -0.03 dB on | | |
| Output | 0 dB | -12 and +6 dB on the knob: -12.00 and +6.00 dB at the output | | |

## Facts the team asked about on December 12

- **Saturation.** A tanh curve with its ceiling at 0 dBFS, applied after each band's gain element and once more to the sum of the bands, as the last stage after Auto Gain and Output (December 13: before, Auto Gain or Output above 0 dB could raise the output above 0 dBFS with Saturation on); one switch turns both on or off. It stands where the whiteboard has "PEAK COMP -> VA SAT": it limits the peaks at note starts that pass before the loop has reduced the gain. It is not a circuit model yet; the marks F26, F34 and F35 in `+mue/saturate.m` name the planned additions (transistor curve, saturation that grows with gain reduction, anti-aliasing).
- **Auto Gain** is LUFS-based: input and output loudness are measured with K-weighting, the weighting of LUFS, over 1 s, and the output is moved to the input's loudness by at most 24 dB.
- **C++ code.** Only the .m files are submitted. The judges' MATLAB generates C++ code from them when it builds the plug-in; `validateAudioPlugin MUE` passing with code generation is the evidence that their build will work.
- **Submission** (kickoff video and hackaudio.com/aes-matlab-competition): the M files, through the Google Form behind the "Submission Page" link, before 2:00 PM Eastern on December 13. The form asks for name, email address and AES membership number. In the workshop video the answer to whether all members of a team have to be AES members was yes. The form opens only after a Google sign-in, so its upload field (which file types, one file or several) has not been read yet.
- **Write-up.** Required by the kickoff video: a comment block at the top of the primary M file, a couple of paragraphs long, that says what the plug-in does, which features are unique and which material it is for. The judge also encourages documenting the plug-in's focus and including that in the submission. `WRITEUP.md` is the draft of that document. If the form accepts only .m files, its text can go into a comments-only .m file.
- **Video.** The kickoff video asks for no video, and the competition page asks for "the MATLAB m-files of your work". A video could reach the judges only as a link in the comment block or in the write-up. The competition page encourages the use of AI tools.
- **Classifier accuracy 90.1 %.** Of 100 test samples the classifier labels 90 correctly. The plain Floor labels 50 correctly, because half of the test samples are note starts and it treats every sample as a tail. The clips are synthesized, so the number shows that the two inputs separate the cases; whether it sounds right on recordings is a listening question in part C.
- **Interface.** The judge in the workshop video: no extra points for how the interface looks; "I'm going to judge you based on your DSP". A plug-in window generated by MATLAB can show: rotary knob, horizontal slider, vertical slider, checkbox, rocker switch, toggle switch, dropdown; a background color or image; custom images per control (filmstrips, shown only in the built plug-in, not in `audioTestBench` or `parameterTuner`); all on one fixed grid. It cannot open a second pane, hide controls or show meters, so an "advanced" section can only be a region of the same window.
- **One session for three people.** The Claude Code documentation describes no way for another account to send prompts into this session. According to the same documentation, a share link can let a person who is signed in to claude.ai view the messages of a session that has Remote Control on. The state the three of us share is the GitHub repository: each person runs an agent in their own clone.
