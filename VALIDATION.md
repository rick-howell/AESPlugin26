# Validation: who checks which controls (evening of December 12)

MUE has 26 controls: 16 knobs, 2 dropdowns, 8 switches. The split below gives each person the part closest to their background. It is a suggestion; to swap, change the names here and in `WRITEUP.md`.

| Part | Owner | Controls | Code | Plot script |
|---|---|---|---|---|
| A: crossover and analog model | Rick | Xover Type, Low Xover, High Xover, P1, P2, Saturation, Part Variation, L/R Mismatch, Temp Comp (9) | `+mue/designCrossover.m`, `splitBands.m`, `saturate.m`, `drawComponentSet.m`, `selectComponentSet.m`, `stepDrift.m`, `+config/componentSpread.m` | `plotBandSum`, `plotUnitSpread` |
| B: compressor loop | Sahan | Weighting, Upward, Downward, Attack, Release, Low/Mid/High Target (8) | `+mue/runGainLoop.m`, `computeGainDb.m`, `makeGainLaw.m`, `makeLoopParams.m`, `designKWeighting.m` | `plotStepResponse`, `plotStaticCurve` |
| C: Floor, classifier, levels, output | Sam | Floor, Low/Mid/High Gain, Low/Mid/High Mute, Auto Gain, Output (9) | `+mue/computeFloor.m`, `classifyTail.m`, `applyAutoGain.m`, `processFrame.m` | `trainTailClassifier` |

## A control is validated when

1. **Measured:** a number shows that the output changes as the control's name says (a level in dB, a time in ms). `renderFile` prints the peak and RMS level of its input and output; the plot scripts print their numbers.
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
- Saturation: with the ceiling at 0 dBFS it lowers a peak at -6 dBFS by 0.7 dB and a peak at -20 dBFS by 0.03 dB, so it acts only near full scale. Should `saturationCeilingDb` be lower?
- Part Variation: the spread is small (Target 0.22 dB, crossover frequency 1.2 %). Can it be heard, and should the tolerance classes in `+config/componentSpread.m` follow datasheet values (F27)?

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Xover Type | LinkwitzRiley24 | | | |
| Low Xover | 120 Hz | | | |
| High Xover | 2500 Hz | | | |
| P1 Resonance | 0.5 | | | |
| P2 Resonance | 0.5 | | | |
| Saturation | On | | | |
| Part Variation | On | | | |
| L/R Mismatch | On | | | |
| Temp Comp | On (no drift) | | | |

## Part B (Sahan): compressor loop

Questions that only listening can answer:
- Defaults (Upward 2, Downward 4, Attack 10 ms, Release 100 ms, Targets -24 dB): how do they compare with OTT on the same material, and which defaults should replace them?
- Note starts after a quiet passage: in the measured step response the output is 12 to 13 dB above its settled level for about the Attack time. Is that the wanted emphasis, or should `maxBoostDb` (18 dB) be lower?
- Attack or Release below 1 ms on bass: tones below about 100 Hz make the measured level ripple. Is the distortion acceptable?
- K-weighted against Flat RMS on bass-heavy material: is the difference audible and is K-weighted the right default?

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Weighting | KWeighted | | | |
| Upward | 2 | | | |
| Downward | 4 | | | |
| Attack | 10 ms | 12.4 and 11.8 ms (`plotStepResponse`) | | |
| Release | 100 ms | 82.9 and 83.5 ms (`plotStepResponse`) | | |
| Low Target | -24 dB | | | |
| Mid Target | -24 dB | | | |
| High Target | -24 dB | | | |

## Part C (Sam): Floor, classifier, levels and output

Questions that only listening can answer:
- Floor at -60 dB on a recording with a reverb tail and hiss: does the tail fall away instead of rising, and is the start of a quiet note after silence kept?
- Auto Gain: does the loudness stay the same when the compression is switched in, and does the 1 s average cause audible level movement?

Also in this part: a check of a new clone in an empty folder (`checkAll`, Audio Unit build, `auval`), and the upload.

| Control | Default | Measured | Heard | Proposed change |
|---|---|---|---|---|
| Floor | -60 dB | -75 dBFS sine in, -85.7 dBFS out | | |
| Low Gain | 0 dB | | | |
| Mid Gain | 0 dB | | | |
| High Gain | 0 dB | | | |
| Low Mute | Off | | | |
| Mid Mute | Off | | | |
| High Mute | Off | | | |
| Auto Gain | Off | output loudness within 0.5 dB of input loudness (unit test) | | |
| Output | 0 dB | | | |

## Facts the team asked about on December 12

- **Saturation.** A tanh curve with its ceiling at 0 dBFS, applied after each band's gain element and once more to the sum of the bands; one switch turns both on or off. It stands where the whiteboard has "PEAK COMP -> VA SAT": it limits the peaks at note starts that pass before the loop has reduced the gain. It is not a circuit model yet; the marks F26, F34 and F35 in `+mue/saturate.m` name the planned additions (transistor curve, saturation that grows with gain reduction, anti-aliasing).
- **Auto Gain** is LUFS-based: input and output loudness are measured with K-weighting, the weighting of LUFS, over 1 s, and the output is moved to the input's loudness by at most 24 dB.
- **C++ code.** Only the .m files are submitted. The judges' MATLAB generates C++ code from them when it builds the plug-in; `validateAudioPlugin MUE` passing with code generation is the evidence that their build will work.
- **Submission** (kickoff video and hackaudio.com/aes-matlab-competition): the M files, through the Google Form behind the "Submission Page" link, before 2:00 PM Eastern on December 13. The form asks for name, email address and AES membership number. In the workshop video the answer to whether all members of a team have to be AES members was yes. The form opens only after a Google sign-in, so its upload field (which file types, one file or several) has not been read yet.
- **Write-up.** Required by the kickoff video: a comment block at the top of the primary M file, a couple of paragraphs long, that says what the plug-in does, which features are unique and which material it is for. The judge also encourages documenting the plug-in's focus and including that in the submission. `WRITEUP.md` is the draft of that document. If the form accepts only .m files, its text can go into a comments-only .m file.
- **Video.** The kickoff video asks for no video, and the competition page asks for "the MATLAB m-files of your work". A video could reach the judges only as a link in the comment block or in the write-up. The competition page encourages the use of AI tools.
- **Classifier accuracy 90.1 %.** Of 100 test samples the classifier labels 90 correctly. The plain Floor labels 50 correctly, because half of the test samples are note starts and it treats every sample as a tail. The clips are synthesized, so the number shows that the two inputs separate the cases; whether it sounds right on recordings is a listening question in part C.
- **Interface.** The judge in the workshop video: no extra points for how the interface looks; "I'm going to judge you based on your DSP". A plug-in window generated by MATLAB can show: rotary knob, horizontal slider, vertical slider, checkbox, rocker switch, toggle switch, dropdown; a background color or image; custom images per control (filmstrips, shown only in the built plug-in, not in `audioTestBench` or `parameterTuner`); all on one fixed grid. It cannot open a second pane, hide controls or show meters, so an "advanced" section can only be a region of the same window.
- **One session for three people.** The Claude Code documentation describes no way for another account to send prompts into this session. According to the same documentation, a share link can let a person who is signed in to claude.ai view the messages of a session that has Remote Control on. The state the three of us share is the GitHub repository: each person runs an agent in their own clone.
