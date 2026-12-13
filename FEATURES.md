# MUE feature checklist

Every idea from the team's brainstorm, both whiteboards and the plan review is listed here, so that nothing is forgotten and the submission document can state why each thing is in or out.

- **Status:** done (in the code, tested) · next (scheduled) · marked (has an `EXTENSION POINT` comment in the code, not scheduled) · not planned.
- **Who:** write your name here before you start, so two agents do not build the same feature.
- **Reason:** the team's stated reason. Keep it in the team's own terms; the submission document quotes it.

## Open points from Sam's review of the interface (December 13, about 1 AM EST)

Not built; recorded so that the team can decide.

- Layout: a tall rectangular window with a simple section (Upward, Downward, Attack, Release, Output), an advanced section (Thresholds and Gains per band, Auto Gain, Weighting, Xover Type) and an analog section (Temp Comp, L/R Mismatch, perhaps Part Variation). MATLAB's generated window cannot hide a section behind an "Advanced" button; sections side by side or one below the other are possible.
- Switches: a box that is filled or empty instead of the rocker switches, whose on position Sam found hard to read.
- Look: clean, with the analog controls looking analog ("rusty", brownish, steampunk) and some sign of the machine-learning part; must not copy OTT, least of all its colours. Sam wants Rick's ideas on this.
- Knobs in Audio Test Bench react only to a grab on their outer ring. That is MathWorks' knob; a filmstrip picture per knob (`audioPluginParameter`, `Filmstrip`) changes the look, and whether it changes the grab area is not tested.
- Part Variation switch: Sam recalls that the team agreed the user gets no such option ("we said with seeding specifically"); to be confirmed with Rick and Sahan.
- Saturation: Sam does not recall asking for it; it comes from the whiteboard's "PEAK COMP -> VA SAT" (F20). Rick to confirm.
- The classifier F25 is logistic regression: machine learning, and in form a single neuron with no hidden layer. The team will not call it a neural network.

## State of the work (Sam's Mac, December 12, 8:30 PM EST)

- Tonight: each team member checks one third of the 26 controls (`VALIDATION.md`) and edits one part of the write-up for the judges (`WRITEUP.md`). The interface is reworked on December 13, after the checks.
- `scripts/checkControls.m` measures all 26 controls: 26 of 26 rows pass (December 12). A new clone of the repository passes `checkAll` and builds the Audio Unit.
- Verified on MATLAB R2026a: `scripts/checkAll.m` passes (Code Analyzer clean, all unit tests pass, `validateAudioPlugin MUE` passes with C++ code generation and the compiled test bench).
- Built with Xcode 27.2 through `scripts/buildPlugin.m`: Audio Unit and VST3. Apple's `auval -v aufx MUE1 UMMu` reports "AU VALIDATION SUCCEEDED". Both files are installed in Sam's plug-in folders.
- Not done yet: listening tests in a DAW and tuning of the default values; the measured plots in the README are from the scripts, not from listening.
- F22 (sidechain) is not in `MUE.m`: a plug-in with a second input bus passes `validateAudioPlugin` but Audio Test Bench refuses it. The DSP path for it exists and is tested.
- Paper citations in the code comments (knee form and log-domain detector in Giannoulis, Massberg and Reiss; feedback gain computer and time-constant scaling in Abel and Berners) were checked against the text of the PDFs in `Research Papers/` on December 12.

## Done

| ID | Feature | Where | Who | Reason |
|----|---------|-------|-----|--------|
| F01 | Three bands; code written for any band count | `config.internalValues`, `mue.splitBands` | Sam | Three bands as in OTT; a band-count choice was judged too much for a first interface. |
| F02 | Two crossover knobs, 20 Hz to 20 kHz each; the lower value acts as the low crossover | `MUE.m`, `mue.processFrame` | Sam | The team dislikes controls that stop the user; when one knob passes the other, the sound behaves as if it pushed the other along. Sam, December 13: this alone is too confusing, because the knob that was not touched stays where it is on screen; see F46 and F47. |
| F46 | Minimum distance of 0.5 octave between the two crossovers, in the sound and in the band display; the crossover being moved pushes the other one and is never stopped by it | `mue.spaceCrossovers`, `mue.processFrame`, `config.internalValues` (`minXoverSpacingOct`), `tests/spaceCrossoversTest.m` | Sam (agent) | Sam, December 13: "it should just start to push the other knob"; the middle band must not become minuscule, and the minimum distance must be relative to the frequency range. A distance in octaves is a frequency ratio, so the narrowest band is equally wide for the ear everywhere. 0.5 octave is a first value and has not been tuned by listening. In the standard control grid the pushed knob does not move on screen (MATLAB's generated window has no way for a plug-in to move a control); in the band display (F47) both crossover lines move. |
| F47 | Band display in MATLAB: spectrum of the input in third-octave bands, the three bands as coloured areas, per band the Threshold, the input level and the level after the gain element, the Floor; Thresholds, crossovers and Floor are dragged with the mouse | `MUE.m` (`visualize`, `getDisplayData`), `+mueview/openBandDisplay.m`, `smoothSpectrumDb.m`, `keepLatestSamples.m`, `tests/bandDisplayTest.m` | Sam (agent) | Sam, December 13: a visual of low, mid and high "EQ graph style" shows the user when the mid band is squeezed; clicking a band and dragging moves its Threshold against the spectrum of the incoming signal, "so they can literally see where the threshold is activating". Sam's first idea was one slider with two pegs for the crossovers; the two crossover lines on the graph are those two pegs. MATLAB's generated plug-in window can hold only its stock controls, so the display is a MATLAB window opened by `visualize(plugin)` (Audio Test Bench: visualization button). It is not part of a generated VST or Audio Unit. Colours are the team's own (copper, bone, steel blue), not OTT's. This replaces the idea F41. |
| F03 | Crossover type dropdown: Linkwitz-Riley 24 dB/oct, state variable 12 dB/oct with resonance P1 and P2 | `mue.designCrossover`, `MueXoverType.m` | Sam | Whiteboard: type dropdown "SVF" with knobs XOVER1, XOVER2, P1, P2. A flat sum is not required for the analog type. |
| F04 | Mute per band | `mue.processFrame` | Sam | Whiteboard: MUTE box per band; lets a listener hear one band alone. |
| F05 | Gain per band | `mue.processFrame` | Sam | Whiteboard: each stage has its own gain control. |
| F06 | Feedback loop per band: detector on the gain element's output, Threshold as reference, upward and downward compression from one loop | `mue.runGainLoop`, `mue.makeGainLaw` | Sam | Rick's "AGC, VA style" whiteboard; the team judged a feedback loop unusual among student entries. The detector path is not a user switch because it is an inherent part of the design. |
| F07 | K-weighted (LUFS-style) detector by default, flat RMS as the second choice | `mue.designKWeighting`, `MueWeighting.m` | Sam | "It should start with LUFS, not just RMS": the gain should follow perceived level. |
| F07b | Two-stage detector: short mean-square average, then attack and release smoothing of the level in dB, with the loop's coefficients divided by 1 + loop gain | `mue.runGainLoop`, `mue.makeLoopParams` | Sam | Measured with the first detector (power smoothing only): release took about four times the Release value after a large level drop, and the level leaned toward the peaks. With the two stages the measured times match the knobs for 2 dB and 20 dB steps, which the judges' suggested step test shows. |
| F08 | Attack and Release in ms, continuous; Release down to 0.1 ms | `MUE.m`, `mue.makeLoopParams` | Sam | Continuous values instead of fast/slow or fixed steps, because a user who reads the other controls understands milliseconds; 0.1 ms release is used in practice (Maximus). |
| F09 | Whole-number ratios: Upward 1 to 10, Downward 1 to 20 | `MUE.m` | Sam | Whole numbers are common on compressors; 20:1 is close to limiting; upward is capped lower because upward gain raises noise. |
| F10 | Knee: knee width inside the gain law, all corners smoothed, no knob | `mue.computeGainDb`, `kneeWidthDb` | Sam | OTT has no knee control; the knee may later come from the component model itself. |
| F11 | Depth as an internal value at 100 % | `depthPct`, `mue.makeGainLaw` | Sam | Considered because OTT has it; left out as a knob because the team judged it would distract from the main controls. See F44. |
| F12 | Threshold per band | `MUE.m` | Sam | Each band needs its own level to move toward, as OTT has per-band thresholds. Named Threshold everywhere since December 13 (before: Target): Sam asked for the name users know from OTT and other compressors. In this feedback design it is the level the loop moves the band toward, boosting below it and cutting above it. There is no global threshold: each band has its own, as in OTT. |
| F13 | Output gain, -24 to +24 dB | `MUE.m` | Sam | A feedback loop already moves bands toward Threshold, so less make-up is needed, but the team still wants a final level control. |
| F15 | Floor: boost removed below Floor, then downward expansion, measured on the band input | `mue.computeFloor` | Sam | The original reason for the project: OTT raises hiss and reverb tails. |
| F16 | Level and level-slope inputs for the tail-or-note decision | `mue.computeFloor` (4th output) | Sam | Prepared so the classifier (F25) needs no change of structure. |
| F17 | Monte Carlo part model: each instance draws its own part deviations; Component Variation switch | `mue.drawComponentSet`, `config.componentSpread` | Sam | "Stochastic modelling" of component tolerances is the analog character. No Unit number: a user who needs identical sound renders the audio. No Tolerance knob: spreads come from datasheets, not from the user. An instance's seed is the clock in microseconds (`MUE.makeSeed`): six instances of the built VST3 in one host gave six different outputs. `rng('shuffle')` is not used, because in the generated plug-in it waits for the clock to advance: Apple's `auval` measured 587 ms and 1000 ms to open the Audio Unit with it, and 3.7 ms and 0.1 ms without it. |
| F18 | L/R Mismatch switch | `mue.selectComponentSet` | Sam | Two channels of real hardware are two sets of parts; the team wants a switch to turn it off. |
| F19 | Temperature drift with Temp Comp switch (on = no drift), off by default | `mue.stepDrift`, `mue.makeLoopParams` | Sam | Whiteboard: TEMP COMPENSATE box; some users would be annoyed by drifting values, so it is a switch. Off by default since December 13 (before: on): Sam's decision, "it is more of a statement" that the unit drifts like uncompensated analog hardware unless the user switches the compensation on. The name stays Temp Comp, as on the whiteboard. |
| F20 | Saturation after each gain element as peak compression, with a switch | `mue.saturate` | Sam | Whiteboard: PEAK COMP -> VA SAT after the gain element. |
| F14 | Step-response and static-curve plots in the README | `scripts/plotStepResponse.m`, `scripts/plotStaticCurve.m` | Sam | The kickoff video suggests 1 kHz blocks at several amplitudes to show attack and release. |
| F21 | Plot of 100 drawn units in the README | `scripts/plotUnitSpread.m` | Sam | Shows the judges how large the part variation is. |
| F45 | Grid layout of the controls: knobs, two dropdowns, switches (picture in `docs/ui.png`) | `MUE.m` | Sam | Usability in a mix; the judges said the look itself earns no points, so no custom graphics. |
| F23 | Auto Gain switch: output loudness matched to input loudness (K-weighted, 1 s average) | `mue.applyAutoGain` | Sam | So a user can judge the compression without a level change; off by default and can be turned off. |
| F24a | Stereo link as an internal value at 100 % | `stereoLinkPct`, `mue.runGainLoop` | Sam | Keeps the stereo image in place; a knob is F24. |
| F25 | Tail-or-note classifier: logistic regression on depth below Floor and level slope; the Floor acts in proportion to its output. Switched on with fitted weights. It holds the Floor back only while a band's level rises clearly (the start of a quiet note); steady sound and decaying sound keep the action of the Floor | `mue.classifyTail`, `config.internalValues` (`tailClassifierOn`, `tailClassifierWeights`), `scripts/trainTailClassifier.m`, two tests in `tests/computeFloorTest.m` | Sam (agent) | A plain Floor also cuts quiet new notes; the classifier lets the Floor spare the start of a quiet note, while hiss and tails are still not raised. Measured by `scripts/trainTailClassifier.m` on 100 synthesized clips with 400 events (70 clips for the fit, 30 for the test): test accuracy 90.1 % on 13,893 "tail" samples (steady or decaying sound) and 13,893 "start" samples, against 50.0 % for "always tail", which is what the Floor does with the classifier off. Data: dry plucked tones, noise bursts, tones that fade in, percussive hits and held quiet tones, in about half of the clips over steady white or pink hiss 3 to 40 dB below Floor, got reverberation from Audio Toolbox's `reverberator`; in each band a sample counts as "start" where a sound whose level rises by at least 20 dB per second (or did so until 50 ms ago) is within 3 dB of the wet band level, and as "tail" where no such sound is within 12 dB and no sound has risen in the last 250 ms. The fit uses three "tail" samples per "start" sample: with equal numbers (test accuracy 93.1 %) a steady tone 15 dB below Floor kept a boost scale of 0.15, and the team allows 0.1. With the stored weights that tone ends with a boost scale of 0.07, a tone that fades in at 30 dB per second with 0.55 and a tone that decays at 30 dB per second with 0.01. With the default controls and Part Variation off, a steady 1 kHz sine at -75 dBFS RMS comes out of MUE at -85.7 dBFS RMS with the classifier on and at -87.8 dBFS RMS with it off. A first fit with the labels "direct sound" and "reverberation" and no hiss in the data (test accuracy 86.7 %) was replaced, because it left a steady sound below Floor about 60 % of its boost. Limit: the Floor spares a quiet note for the first 0.1 to 0.2 s after its start; a quiet note that is then held steady is treated like hiss. |

## Next

| ID | Feature | Where it goes | Who | Reason |
|----|---------|---------------|-----|--------|
| F22 | External sidechain input through the same crossover, one switch per band. The DSP path exists and is tested (`runGainLoopTest/sidechainSourceFollowsTheSidechainSignal`); the second input bus and the three switches are not in `MUE.m` yet | `MUE.m` (mark F22), `mue.processFrame` (already reads `sidechainOn`) | | "Per-band sidechain is the keeper": a kick can duck only the low band. Not in `MUE.m` because Audio Test Bench refuses a plug-in with a second input bus. |
| F43 | README: team background, block diagram, measured plots, features not built | `README.md` | Sam | Every decision is to be justified in the submission. |
| F48 | Listening-test script for Rick, Sahan and Sam: many known damage cases, each a certain kind of audio at certain settings (for example pumping, raised hiss and reverb tails, cut note starts, clicks from knob moves, harshness from the saturation), rendered through MUE so that all three listen to the same files and note what they hear | `scripts/` (new script; `renderFile.m` already renders one file with given settings), results in `VALIDATION.md` | | Sam, December 13: "known damage cases in audio ... a certain type of audio at a certain setting", as many as possible, run through different parameters with different audio. To be done toward the end, not now; Sam asked to be reminded. |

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
| F44 | Depth knob, -200 % to +200 % | `config.internalValues` | | The team will try it later; negative values invert the gain change. |
| F38 | Two macro knobs from principal component analysis of presets | none yet | | "The last thing we do." |
| F39 | Match button from a reference track | none yet | | Possible advanced option. |
| F40 | Small network that sets time constants | none yet | | From the list of machine-learning ideas. |
| F42 | Ratio and time knobs per band | none yet (`controls` already has per-band Threshold and Gain) | | Kept global to limit the number of controls. |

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
