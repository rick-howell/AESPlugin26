# MUE: write-up for the judges (draft, December 12)

Each of the three parts below has one owner, who checks that part tonight and edits its text. A line that starts with "Open" is for the owner to fill in after listening. The numbers come from the scripts in `scripts/` (MATLAB R2026a, Part Variation off).

## What MUE is

MUE is a three-band compressor. Each band is one feedback gain-control loop that moves the band's level toward a Threshold: it raises the band while the level is below Threshold (upward compression) and lowers it while the level is above (downward compression). A Floor with a small trained classifier keeps reverb tails and hiss from being raised. Each plug-in instance draws its own set of analog part deviations. MUE is made for buses and full mixes in electronic music, the material that multiband upward/downward compressors such as OTT are used on.

## What is new

1. **One feedback loop for both directions.** The detector reads the output of the band's own gain element, as in analog compressors, and one gain law covers upward and downward compression. In a feedback compressor the time constant is scaled by the compression ratio (Abel and Berners, AES Convention 115, paper 5914). MUE divides its smoothing coefficients by 1 + loop gain, so the measured times match the knobs: 12.1 ms at Attack 10 ms, 84.9 ms at Release 100 ms.
2. **A Floor that separates tails from new notes.** Upward compression raises reverb tails and hiss together with the music. Below the Floor level MUE removes the boost and expands downward. A logistic-regression classifier (inputs: depth below Floor, slope of the level) holds the Floor back while a band's level rises, so the start of a quiet note is not cut. On synthesized test clips it separates the two cases with 90.1 % accuracy, against 50 % for the plain Floor rule.
3. **Analog character as a distribution of parts.** Each instance draws deviations for its resistors, capacitors and transistor pairs (Monte Carlo sampling; this is not machine learning). They shift each band's Threshold, loop gain, attack, release and crossover frequencies, separately for left and right, with an optional slow temperature drift. Standard deviations over 100 instances: Threshold 0.22 dB, loop gain 0.5 %, attack time 1.6 %, crossover frequency 1.2 %. Six instances of the built VST3, loaded in one host, gave six different outputs.
4. **A loudness-weighted detector.** The level is measured with K-weighting, the weighting of LUFS (ITU-R BS.1770), so the gain follows perceived level. Plain RMS is the second choice.

## Part A: crossover and analog model (owner: Rick)

- Three bands, as in OTT. The code is written for any band count.
- Two crossover knobs, each 20 Hz to 20 kHz. No knob stops at the other one: a knob turned into the other pushes it along, so the low crossover never passes the high one and the two stay at least one critical band (1 Bark, Traunmueller 1990) apart. Close or crossed knobs place both crossovers 1 Bark apart around their centre on the Bark scale; this depends only on the knob values, so a saved session reopens with the same sound. In MATLAB, `visualize(plugin)` opens MUE's own panel. Its graph shows the spectrum of the input, the three bands and each band's Threshold and level; Thresholds, Floor and crossovers are dragged on the graph and have no knob, so a user sees where a Threshold meets the signal and how wide each band is. Below it are the five main knobs, the switches of the analog model on their own strip, and an Advanced button for the remaining controls. A generated plug-in shows the same controls on MATLAB's standard grid, because MATLAB's generated window cannot contain drawings.
- Two crossover types. Linkwitz-Riley, 24 dB per octave: the bands add back to the input within 0.00000001 dB. State variable, 12 dB per octave, with one resonance control per crossover (P1 Res and P2 Res, labelled SVF because they act only on this type): at resonance 2 it adds a 12.1 dB peak at the crossover frequency. A flat sum is not required of the analog type. The state variable type is the default: in listening its resonances sounded best, and the whole resonance range (0.5 to 4) is usable. At the default resonance of 0.5 its bands still add back to a flat magnitude, so the default setting does not colour the sound.
- Saturation: a tanh curve with its ceiling at 0 dBFS, after each band's gain element and once more on the sum of the bands. It limits the short peaks that pass at note starts before the loop has reduced the gain. It is on by default and meant as a simple peak limiter; in listening, 0 dBFS was the right ceiling.
- Part Variation, L/R Mismatch and Temp Comp are switches, because some users want every instance and both channels to be identical. Temp Comp is off by default (Sam, December 13): the modeled temperature drifts slowly, as in analog hardware without compensation, and a user who wants steady values switches the compensation on. There is no unit number (a user who needs identical sound renders the audio) and no tolerance knob (the spreads are tolerance classes: 1 % resistors, 5 % capacitors, 2 mV transistor-pair mismatch).
- In listening the part model is subtle on purpose. Part Variation makes two instances differ by about 0.3 dB, not enough to change the mix. With L/R Mismatch a mono source stays in the centre, with a slight widening that sounds good. With Temp Comp off the drift (about 0.1 dB within 5 s) is not heard as a level change; a null test of two renders shows it, and it is meant as subtle analog character.
- Not built, left for later: datasheet values for the spreads (F27) and a transistor gain-cell curve in place of tanh (F26).

## Part B: compressor loop (owner: Sahan)

- One loop per band and channel, with the band's Threshold as reference. Both channels of a band use the same detected level (stereo link 100 %), so the stereo image stays in place.
- Detector in two stages: a mean-square average of at most 5 ms, then attack and release smoothing of the level in dB (Giannoulis, Massberg and Reiss, JAES 2012, prefer smoothing in the log domain). A unit test checks that level steps of 2 dB and of 20 dB both settle in about the set time.
- Ratios are whole numbers: Upward 1 to 10, Downward 1 to 20. 20:1 is close to limiting; Upward stops lower because upward gain raises noise. Defaults Upward 3 and Downward 5, chosen by listening on a drum bus.
- Largest boost 12 dB. In a feedback loop the boost that a quiet passage built up is still in place when the next note arrives, and it lasts until the loop has pulled it back, about the Attack time. So the note start jumps out by about the largest boost: 13.7 dB with the first value of 18 dB, 11.9 dB with 12 dB (1 kHz tone, -54 to -18 dBFS). With 18 dB the hits of a drum bus sounded too "poppy"; other Attack and Threshold values did not help, because the jump follows the boost, not the times. 12 dB sounded right. The price is less lift for very quiet material (at most about 11 dB). A feedback loop cannot look ahead, so the jump cannot be removed completely without a separate fast path.
- Attack and Release are continuous values in ms. Release goes down to 0.1 ms.
- Knee: the corner at Threshold covers 6 dB of input level at every ratio. A feedback detector reads the output, and near Threshold one dB of output stands for R dB of input, so each side of the corner is made narrower by its own ratio in the detected level. A first version had the 6 dB in output level; at Downward 20 it then reached 60 dB of input, and the loop acted like about 12:1 (the output rose 1.03 dB while a 1 kHz tone rose from -12 to 0 dBFS). Now it rises 0.60 dB, which is 20:1. The corners at the limits of the gain element (12 dB boost, 36 dB cut) are 6 dB wide. No knee knob, as in OTT.
- Depth is fixed at 100 % inside the code. The team considered a Depth knob because OTT has one, and left it out so that it does not distract from the main controls.
- Compared with OTT on drums, bass and a synth line (built VST3 in a DAW): MUE performs very similarly, as a multiband compander that shapes the frequency content; the expansion Floor is an improvement over OTT, and with the 12 dB largest boost the note starts no longer pop. A 15 dB boost for more "oomph" was measured and not taken: its note-start jump (13.1 dB) is close to that of 18 dB (13.7 dB).
- Open: full mixes. Not listened to: Attack or Release below 1 ms on bass, K-weighted against flat RMS.

## Part C: Floor, classifier, levels and output (owner: Sam)

- The Floor measures the band's input, not the loop's output, so its decision does not depend on the gain the loop has applied. It was the first reason for the project: OTT raises hiss and reverb tails.
- Classifier training data: 100 synthesized clips with 400 events (plucked tones, noise bursts, tones that fade in, percussive hits, held quiet tones), with hiss and added reverberation; 70 clips for the fit, 30 for the test. A steady 1 kHz sine at -75 dBFS comes out at -85.7 dBFS, so steady quiet sound is not raised.
- Mute and Gain per band (a listener can hear one band alone). Output from -24 to +24 dB.
- Auto Gain: the K-weighted loudness of the output is matched to the input's over 1 s, so the compression can be judged without a level change. Off by default.
- Open: listening result for Floor and classifier on recordings; a sidechain input per band (the signal path exists and is tested; the plug-in window has no control for it yet).

## Measured results

| Measurement (script) | Result |
|---|---|
| Attack 10 ms, Release 100 ms, 1 kHz blocks (`plotStepResponse`) | 12.1 and 10.9 ms after steps up, 84.9 and 83.3 ms after steps down |
| Sum of the bands, Linkwitz-Riley (`plotBandSum`) | within 0.00000001 dB of the input |
| Spread over 100 instances (`plotUnitSpread`) | Threshold 0.22 dB, loop gain 0.5 %, attack time 1.6 %, crossover frequency 1.2 % |
| Classifier on test clips (`trainTailClassifier`) | 90.1 %, against 50.0 % for the plain Floor |
| All 26 controls (`checkControls`) | each control changes the output as its name says: 26 of 26 rows pass |
| Checks (`checkAll`) | Code Analyzer 0 messages, 74 unit tests pass, `validateAudioPlugin MUE` passes with generated C++ code |
| Build | Audio Unit and VST3 with Xcode 27.2; Apple's `auval` reports "AU VALIDATION SUCCEEDED" |

## Limits

- The default ratios and the largest boost were chosen by listening on drums, bass and a synth line, against OTT; the other defaults are not yet tuned by listening.
- The classifier's accuracy is for synthesized clips, not for recordings. A quiet note that is held steady below Floor is treated like hiss 0.1 to 0.2 s after its start.
- Tones below about 100 Hz are averaged over less than one period, so the measured level ripples there.
- The saturation is a plain tanh curve without oversampling, so it can alias when driven hard.
- A feedback loop cannot look ahead.
- With all three bands on, a band also raises the quiet part of a tone that the crossover sends to it from the neighbouring band: a 1 kHz tone at -12 dBFS comes out 1.7 dB higher than with the mid band alone.

## How the team worked

The three team members designed MUE in a brainstorm and on two whiteboards; `FEATURES.md` lists every idea with its status and the team's reason. The code was written with Claude Code and the MATLAB Agentic Toolkit, as the hackathon invites. Every change was checked with `scripts/checkAll.m`.
