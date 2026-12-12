# MUE feature checklist

Every idea from the team's brainstorm, both whiteboards and the plan review is listed here, so that nothing is forgotten and the submission document can state why each thing is in or out.

- **Status:** done (in the code, tested) · next (scheduled) · marked (has an `EXTENSION POINT` comment in the code, not scheduled) · not planned.
- **Who:** write your name here before you start, so two agents do not build the same feature.
- **Reason:** the team's stated reason. Keep it in the team's own terms; the submission document quotes it.

## State of the work (Sam's Mac, December 12, 5:45 PM EST)

- Verified on MATLAB R2026a: `runtests("tests")` 50 of 50 pass; `validateAudioPlugin MUE` passes including C++ code generation and the compiled test bench.
- Not yet verified: `generateAudioPlugin` (Audio Unit, VST3, VST 2). It fails on Sam's Mac because it calls `xcodebuild`, which only full Xcode contains. A Mac with full Xcode must build the Audio Unit once before the upload, because the judges build it themselves.
- Listening without a built plug-in: `audioTestBench(MUE)` in MATLAB, or `scripts/renderFile.m`.
- F22 (sidechain) waits for a Mac with full Xcode: a plug-in with a second input bus passes `validateAudioPlugin` but Audio Test Bench refuses it, and Audio Test Bench is the only way to listen on a Mac without Xcode.
- Still to do in the repository: change the layout section of `.claude/skills/readable-audio-code/SKILL.md` from `+dsp` to `+mue`; unzip `.claude/skills/aes-matlab-compressor-hackathon.skill` into a skill folder; read the five papers in `Research Papers/` and check every paper citation in the code comments against them.

## Done

| ID | Feature | Where | Who | Reason |
|----|---------|-------|-----|--------|
| F01 | Three bands; code written for any band count | `config.internalValues`, `mue.splitBands` | Sam | Three bands as in OTT; a band-count choice was judged too much for a first interface. |
| F02 | Two crossover knobs, 20 Hz to 20 kHz each; the lower value acts as the low crossover | `MUE.m`, `mue.processFrame` | Sam | The team dislikes controls that stop the user; when one knob passes the other, the sound behaves as if it pushed the other along. |
| F03 | Crossover type dropdown: Linkwitz-Riley 24 dB/oct, state variable 12 dB/oct with resonance P1 and P2 | `mue.designCrossover`, `MueXoverType.m` | Sam | Whiteboard: type dropdown "SVF" with knobs XOVER1, XOVER2, P1, P2. A flat sum is not required for the analog type. |
| F04 | Mute per band | `mue.processFrame` | Sam | Whiteboard: MUTE box per band; lets a listener hear one band alone. |
| F05 | Gain per band | `mue.processFrame` | Sam | Whiteboard: each stage has its own gain control. |
| F06 | Feedback loop per band: detector on the gain element's output, Target as reference, upward and downward compression from one loop | `mue.runGainLoop`, `mue.makeGainLaw` | Sam | Rick's "AGC, VA style" whiteboard; the team judged a feedback loop unusual among student entries. The detector path is not a user switch because it is an inherent part of the design. |
| F07 | K-weighted (LUFS-style) detector by default, flat RMS as the second choice | `mue.designKWeighting`, `MueWeighting.m` | Sam | "It should start with LUFS, not just RMS": the gain should follow perceived level. |
| F08 | Attack and Release in ms, continuous; Release down to 0.1 ms | `MUE.m`, `mue.makeLoopParams` | Sam | Continuous values instead of fast/slow or fixed steps, because a user who reads the other controls understands milliseconds; 0.1 ms release is used in practice (Maximus). |
| F09 | Whole-number ratios: Upward 1 to 10, Downward 1 to 20 | `MUE.m` | Sam | Whole numbers are common on compressors; 20:1 is close to limiting; upward is capped lower because upward gain raises noise. |
| F10 | Knee: knee width inside the gain law, all corners smoothed, no knob | `mue.computeGainDb`, `kneeWidthDb` | Sam | OTT has no knee control; the knee may later come from the component model itself. |
| F11 | Depth as an internal value at 100 % | `depthPct`, `mue.makeGainLaw` | Sam | Considered because OTT has it; left out as a knob because the team judged it would distract from the main controls. See F44. |
| F12 | Target per band | `MUE.m` | Sam | Each band needs its own level to move toward, as OTT has per-band thresholds. |
| F13 | Output gain, -24 to +24 dB | `MUE.m` | Sam | A feedback loop already moves bands toward Target, so less make-up is needed, but the team still wants a final level control. |
| F15 | Floor: boost removed below Floor, then downward expansion, measured on the band input | `mue.computeFloor` | Sam | The original reason for the project: OTT raises hiss and reverb tails. |
| F16 | Level and level-slope inputs for the tail-or-note decision | `mue.computeFloor` (4th output) | Sam | Prepared so the classifier (F25) needs no change of structure. |
| F17 | Monte Carlo part model: each instance draws its own part deviations; Component Variation switch | `mue.drawComponentSet`, `config.componentSpread` | Sam | "Stochastic modelling" of component tolerances is the analog character. No Unit number: a user who needs identical sound renders the audio. No Tolerance knob: spreads come from datasheets, not from the user. |
| F18 | L/R Mismatch switch | `mue.selectComponentSet` | Sam | Two channels of real hardware are two sets of parts; the team wants a switch to turn it off. |
| F19 | Temperature drift with Temp Comp switch (on = no drift) | `mue.stepDrift`, `mue.makeLoopParams` | Sam | Whiteboard: TEMP COMPENSATE box; some users would be annoyed by drifting values, so it is a switch. |
| F20 | Saturation after each gain element as peak compression, with a switch | `mue.saturate` | Sam | Whiteboard: PEAK COMP -> VA SAT after the gain element. |
| F45 | Grid layout of the controls: knobs, two dropdowns, switches (picture in `docs/ui.png`) | `MUE.m` | Sam | Usability in a mix; the judges said the look itself earns no points, so no custom graphics. |
| F23 | Auto Gain switch: output loudness matched to input loudness (K-weighted, 1 s average) | `mue.applyAutoGain` | Sam | So a user can judge the compression without a level change; off by default and can be turned off. |
| F24a | Stereo link as an internal value at 100 % | `stereoLinkPct`, `mue.runGainLoop` | Sam | Keeps the stereo image in place; a knob is F24. |

## Next

| ID | Feature | Where it goes | Who | Reason |
|----|---------|---------------|-----|--------|
| F14 | Step-response and static-curve plots in the README | `scripts/plotStepResponse.m`, `scripts/plotStaticCurve.m` | Sam | The kickoff video suggests 1 kHz blocks at several amplitudes to show attack and release. |
| F21 | Plot of 100 drawn units in the README | `scripts/plotUnitSpread.m` | Sam | Shows the judges how large the part variation is. |
| F22 | External sidechain input through the same crossover, one switch per band. The DSP path exists and is tested (`runGainLoopTest/sidechainSourceFollowsTheSidechainSignal`); the second input bus and the three switches are not in `MUE.m` yet | `MUE.m` (mark F22), `mue.processFrame` (already reads `sidechainOn`) | | "Per-band sidechain is the keeper": a kick can duck only the low band. Waits for a Mac with full Xcode (see the state above). |
| F25 | Tail-or-note classifier (logistic regression on depth below Floor and level slope) | `mue.classifyTail` (mark F25), `scripts/trainTailClassifier.m` | | A plain Floor also cuts quiet new notes; the classifier lets the Floor act only on decaying tails. Starts off. |
| F43 | README: team background, block diagram, measured plots, features not built | `README.md` | Sam | Every decision is to be justified in the submission. |

## Marked in the code, not scheduled

| ID | Feature | Mark is in | Who | Reason / note |
|----|---------|-----------|-----|---------------|
| F24 | Stereo link knob | `config.internalValues` | | Suggested in the kickoff video. |
| F26 | Transistor gain-cell law, transistor rectifier and difference amplifier | `mue.runGainLoop`, `mue.saturate`, `mue.designCrossover`, `mue.drawComponentSet` | Rick | Whiteboard: TRANSISTORS arrows to the band filter, the gain element and the RMS block; "V DIFF". |
| F27 | Datasheet tables per component type, component-type dropdown, script from datasheet table to `+config` | `config.componentSpread`, `mue.drawComponentSet` | Rick | Users cannot upload a datasheet into the plug-in window, so tables are compiled in. |
| F28 | Vactrol (opto) gain element with level-dependent release | `mue.runGainLoop` | | Reading-list paper on vactrols. |
| F29 | Signal-dependent release | `mue.runGainLoop` | | Reading-list article by Chowdhury. |
| F30 | Level-dependent equal-loudness weighting; detector low-cut and high-cut | `mue.designKWeighting`, `MueWeighting.m` | | "Psychoacoustic activation"; Ableton-style sidechain EQ. |
| F31 | Transient and sustain split in the detector (high-pass minus low-pass) | `mue.runGainLoop` | | Rick: the detector block "can be whatever we want". |
| F32 | Rectifier choice: absolute value or square | `mue.runGainLoop` | | Whiteboard: \|x\| against x squared. |
| F33 | Floor that follows the measured noise level; floor linked across bands | `mue.computeFloor` | | From the list of floor ideas. |
| F34 | Power-supply sag; saturation that grows with gain reduction | `mue.saturate` | | From the list of component ideas. |
| F35 | Anti-aliasing for the saturation (oversampling or antiderivative method) | `mue.saturate` | | The saturation creates harmonics above half the sample rate. |
| F36 | Four or five bands; five-band mixing layout (sub, mud, tonal, harsh, highs) | `config.internalValues` | | Discussed as a later preset. |
| F37 | Subtractive crossover that sums exactly; LC-ladder crossover | `mue.designCrossover`, `MueXoverType.m` | | More crossover types for the dropdown. |
| F41 | MATLAB-only figure with gain-change meters per band | `mue.processFrame` | | Whiteboard: DISPLAY per band. The generated plug-in window cannot show meters. |
| F44 | Depth knob, -200 % to +200 % | `config.internalValues` | | The team will try it later; negative values invert the gain change. |
| F38 | Two macro knobs from principal component analysis of presets | none yet | | "The last thing we do." |
| F39 | Match button from a reference track | none yet | | Possible advanced option. |
| F40 | Small network that sets time constants | none yet | | From the list of machine-learning ideas. |
| F42 | Ratio and time knobs per band | none yet (`controls` already has per-band Target and Gain) | | Kept global to limit the number of controls. |

## Not planned

| Idea | Reason |
|------|--------|
| Look-ahead | A feedback loop measures its own output, so it cannot act before a sound arrives. |
| Hidden advanced pane | The generated plug-in window cannot show or hide controls. |
| Datasheet upload in the plug-in window | No file control exists; F27 replaces it. |
| Masking-aware upward gain | Three bands are too coarse for a masking model. |
| Content classifier, network fitted to circuit simulations, deep-learning gain computer | The team decided against them: the Monte Carlo model is not machine learning and will not be called that; the classifier F25 is the machine-learning part. |
| Fast/slow or stepped time controls, Knee knob, Tolerance knob, Unit number, detector-path switch | The team chose continuous times and internal values. |
| Video | The kickoff does not ask for one. |
