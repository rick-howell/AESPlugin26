---
name: readable-audio-code
description: Use whenever writing, editing or reviewing MATLAB or audio plug-in code for the AESPlugin26 project, to keep it modular, human-readable and well commented.
---

# Readable, modular audio plug-in code

Three people and their AI assistants share this codebase during a hackathon, so any teammate must be able to open any file and understand it in a couple of minutes. Follow these rules for all code in the project. They are mostly written for MATLAB and Audio Toolbox, and most of them apply to any other language too.

## 0. Start with the modular-code skill

If the `modular-code` skill is available, load it first and follow it: single responsibility, pure core logic kept apart from I/O, configuration and entry points, dependency injection, reusing code before writing more, and its self-review checklist. This skill adds readability, commenting and audio-specific rules on top of it. If `modular-code` is not available, the short version is:

- Each function does one thing (aim for under ~40 lines). Each file covers one concern (aim for under ~300 lines).
- Keep DSP math in pure functions with no plotting, file I/O or globals.
- Don't hardcode magic numbers. Put them in named constants or parameters.
- Before adding a helper, look for an existing one and reuse it.
- Don't add abstractions until there's a real need for them.

Also read the project's `CLAUDE.md` before writing code. It defines the plug-in class name, the parameters and their ranges, the supported sample rates and how the team validates. Never change that contract silently. If a change is needed, update `CLAUDE.md` in the same commit and say so in your report.

## 1. Project layout

Use this layout (the DSP package is named `+mue`, not `+dsp`, because DSP System Toolbox already has a package named `dsp` and MATLAB would merge the two):

```
AESPlugin26/
  CLAUDE.md            % team contract: class name, parameters, validation
  <PluginName>.m       % the audioPlugin class: thin, it only wires parts together
  FEATURES.md          % feature checklist: status, files, reason for each decision
  +mue/                % pure DSP functions (gain law, detector loop, crossover...)
  +config/             % fixed design values that are not controls
  tests/               % matlab.unittest tests that mirror +mue/
  scripts/             % demos, plots, listening tests (never needed by the plug-in)
  Research Papers/     % reference papers cited in comments
```

- Keep the plug-in class short. Its `process` method should mostly call functions in `+mue/`. That keeps merge conflicts small when three people work at once.
- Put each DSP stage in its own file (for example `+mue/computeGainDb.m`, `+mue/runGainLoop.m`, `+mue/splitBands.m`) so it can be tested and swapped on its own.

## 2. File headers

Every `.m` file starts with a help block that `help` and `doc` can display:

```matlab
function gainDb = computeGainDb(levelDb, thresholdDb, ratio, kneeDb)
%COMPUTEGAINDB Static gain curve of a compressor with a soft knee.
%   gainDb = computeGainDb(levelDb, thresholdDb, ratio, kneeDb) returns
%   the gain reduction in dB for each input level.
%
%   Inputs:
%     levelDb      Input level in dBFS (vector or scalar)
%     thresholdDb  Threshold in dBFS
%     ratio        Compression ratio (>= 1, e.g. 4 means 4:1)
%     kneeDb       Knee width in dB (0 = hard knee)
%
%   Output:
%     gainDb       Gain to apply in dB (<= 0), same size as levelDb
%
%   Reference:
%     Giannoulis, Massberg & Reiss, "Digital Dynamic Range Compressor
%     Design - A Tutorial and Analysis", JAES 2012 (see Research Papers/).
%
%   See also mue.runGainLoop, mue.makeGainLaw.
```

- The first line (the H1 line) is the name in capitals plus a one-line summary, because `lookfor` searches it.
- List every input and output with its **unit** and its valid range.
- When an algorithm comes from a paper, cite the paper (and the equation or section number if you have checked it in the PDF). Never invent an equation number.

## 3. Comments

Comments explain *why* and *what the math means*. They don't repeat the code.

- **Explain every DSP step.** Put a short comment before each block of math: what it computes, and why it is done that way.
  ```matlab
  % One-pole smoothing coefficient: the gain moves ~63% of the way to its
  % target in attackTimeMs. Computed from the sample rate so the attack
  % sounds the same at 44.1 kHz and 96 kHz.
  alphaAttack = exp(-1 / (attackTimeMs * 1e-3 * fs));
  ```
- **Name the units** whenever a value is in dB, linear gain, ms, seconds, samples or Hz.
- **Mark the state.** Say which variables carry state from one buffer to the next and why.
- **Flag the trade-offs** ("cheaper than true RMS, but less accurate on transients").
- Split long scripts into `%%` sections with a title each, so they read like chapters and run cell by cell.
- No noise comments (`i = i + 1; % increment i`), no commented-out code, and no leftover debug `disp` or `plot` calls in `+mue/` or the plug-in class.

## 4. Naming

Follow MATLAB conventions, and make names self-explanatory:

- Functions use lowerCamelCase verbs (`computeGainDb`, `detectLevel`). Classes use UpperCamelCase (`RmsCompressor`).
- **Put the unit in the name** when it is not obvious: `thresholdDb`, `attackTimeMs`, `gainLin`, `delaySamples`, `fs` for the sample rate in Hz.
- Booleans read as questions: `isBypassed`, `hasSidechain`.
- Avoid one-letter names except standard DSP ones that are explained once in a comment (`x` input, `y` output, `fs`, `n` sample index).

## 5. Audio plug-in rules

These keep the code valid for `validateAudioPlugin` and `generateAudioPlugin`:

- **Real-time safe `process`:** no memory growth, no file I/O, no plotting, no `disp`, and no work that depends on the buffer length beyond processing it. Preallocate in `reset` or the constructor.
- **Sample-rate aware:** read `getSampleRate(plugin)` in `reset` and recompute every coefficient that depends on `fs` there. Never assume 44.1 or 48 kHz.
- **Buffer-size independent:** the output must be the same whatever buffer size the DAW uses. Keep state in properties between calls.
- **Code-generation compatible:** use only functions and syntax that support C/C++ code generation. Keep types and sizes fixed, and don't use cell arrays of mixed types or unsupported toolbox calls. If you're unsure, check the function's "Extended Capabilities" section in the documentation.
- **Clear parameter interface:** every `audioPluginParameter` gets a readable `DisplayName`, a `Label` with the unit (`'dB'`, `'ms'`, `':1'`), sensible ranges and a `Mapping` (for example `'log'` for times and frequencies). Control defaults and ranges are typed once, in the plug-in class and in the table in `CLAUDE.md`; every other design value comes from `+config/` rather than being typed inline.
- Validate inputs with `arguments` blocks in offline code (scripts and tools). Functions that `process` calls for every frame do not use them, because they slow the loop and can break code generation; their help block states the valid ranges instead.

## 6. Tests

- Every function in `+mue/` gets a `matlab.unittest` test in `tests/` that checks known values (for example, below the threshold the gain is 0 dB, and above it the slope matches the ratio).
- Keep at least one test that runs `validateAudioPlugin` on the plug-in class.
- Tests are documentation too: give each test method a descriptive name and a one-line comment saying what behaviour it pins down.

## 7. Before you finish: readability review

On top of the modular-code checklist, check:

- [ ] Every file has an H1 line and a help block with inputs, outputs, units and ranges
- [ ] Every DSP step has a comment explaining what it computes and why
- [ ] Units appear in names or comments for every physical quantity
- [ ] Algorithms taken from papers cite the paper
- [ ] `process` is real-time safe, sample-rate aware and code-generation compatible
- [ ] Parameters have display names, unit labels and ranges from the shared config
- [ ] No magic numbers, dead code or debug output
- [ ] A teammate who didn't write it could explain the file after one read
- [ ] `CLAUDE.md` still matches the code

## 8. Reporting back

When you finish a change, tell the user briefly:

- Which files and functions you added or changed, and what each one is responsible for
- What you reused instead of rewriting
- Any change to the parameter contract in `CLAUDE.md`
- Anything nearby that is hard to read or tangled and could be cleaned up later (suggest it, don't do it unasked)
