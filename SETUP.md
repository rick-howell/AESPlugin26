# Setup for teammates

What each laptop needs to work on MUE with an AI agent. The steps follow the organizers' guide (`MATLAB-Claude-Code-Audio-Plug-in-Setup-Distribution-Guide.pdf` in this repository).

## 1. MATLAB R2026a

The judge's guide uses R2026a, so the team uses R2026a. Products: MATLAB, Signal Processing Toolbox, DSP System Toolbox, Audio Toolbox, MATLAB Coder (Statistics and Machine Learning Toolbox only for the classifier training script).

Free hackathon license: https://www.mathworks.com/licensecenter/classroom/5474500/

Command-line install on an Apple Silicon Mac (no sign-in needed until MATLAB first opens):

```bash
curl -L -o mpm https://www.mathworks.com/mpm/maca64/mpm && chmod +x mpm
./mpm install --release=R2026a --destination=/Applications/MATLAB_R2026a.app --products MATLAB Signal_Processing_Toolbox DSP_System_Toolbox Audio_Toolbox MATLAB_Coder Statistics_and_Machine_Learning_Toolbox
```

On Windows, use the MathWorks installer from the license page and tick the same products.

## 2. C++ compiler (only to build the plug-in file or run the full validation)

Measured on Sam's Mac (MATLAB R2026a, Apple Silicon):

- **Full Xcode (27.2 from the App Store):** everything works through `scripts/buildPlugin.m`: Audio Unit and VST3 build, and Apple's `auval` reports "AU VALIDATION SUCCEEDED". Xcode must be opened once to accept its license. Two things fail without `buildPlugin`: MATLAB does not find `xcodebuild` while `xcode-select -p` names the Command Line Tools (`sudo xcode-select -s /Applications/Xcode.app/Contents/Developer` changes that for the whole system), and Xcode 27 refuses the macOS deployment target 10.15 that MATLAB R2026a asks for. `buildPlugin` handles both for its own MATLAB session with the environment variables `DEVELOPER_DIR` and `XCODE_XCCONFIG_FILE`.
- **Only Apple's Command Line Tools:** `validateAudioPlugin MUE` works, including C++ code generation and the compiled test, after `defaults write com.apple.dt.Xcode IDEXcodeVersionForAgreedToGMLicense 26.6` (the setting records the Xcode license as accepted; MathWorks does not officially support it). `generateAudioPlugin` does not work for any format.
- **Windows:** Microsoft Visual Studio with the "Desktop development with C++" workload.
- Check in MATLAB: `mex -setup C++`.
- Without a compiler you can still run everything except the build: `validateAudioPlugin -nomex MUE`, and listen in MATLAB with `audioTestBench(MUE)`.

## 3. Claude Code and the MATLAB Agentic Toolkit

```bash
# Claude Code command-line program (Mac, Homebrew)
brew install --cask claude-code

# MATLAB Agentic Toolkit (Apple Silicon); other systems: github.com/matlab/agentic-toolkit-installer
curl -L -o agentic-toolkit-installer https://github.com/matlab/agentic-toolkit-installer/releases/latest/download/agentic-toolkit-installer-macos-arm64 && chmod +x agentic-toolkit-installer
./agentic-toolkit-installer install --non-interactive --matlab-root /Applications/MATLAB_R2026a.app --disable-telemetry --skip-configure
./agentic-toolkit-installer configure --non-interactive --scope user --toolkit matlab-agentic-toolkit --skill-group matlab-software-development --skill-group signal-processing
./agentic-toolkit-installer status
```

These are the two skill groups the judge's guide names. Start a new Claude session afterward and ask: "What version of MATLAB is running?"

## 4. Work on the project

```bash
gh repo clone rick-howell/AESPlugin26 ~/Documents/MATLAB/AESPlugin26
cd ~/Documents/MATLAB/AESPlugin26
claude
```

The agent reads `CLAUDE.md` (rules, file map, controls) and `FEATURES.md` (what is done, what is next, where each advanced feature goes) by itself. Before every commit:

```bash
matlab -batch "addpath('scripts'); ok = checkAll(); exit(double(~ok))"
```

## 5. Hear the plug-in

Inside MATLAB, without a build: on Windows, double-click `Open MUE.bat` in the project folder. It starts MATLAB and opens Audio Test Bench with MUE (the standard control window) and MUE's panel, which is what a judge with MATLAB sees; choose an input in Audio Test Bench and press Run. The same from the MATLAB command line: `plugin = MUE; audioTestBench(plugin); visualize(plugin)`. For listening with a short delay between a control and the ear, `addpath scripts; playMue("song.wav")` plays a file in a loop through MUE with its panel, through the low-latency sound driver, so a control is heard right after it is moved; it runs until the panel is closed. In Audio Test Bench a control is heard about half a second late on Windows, and the Test Bench's own knobs follow the panel only after some seconds (both are properties of Audio Test Bench). Run this once first, and again after every change in `+mue` or `+config`, or the audio stutters (the .m code runs at about real-time speed; the compiled copy is about 11 times faster and sounds the same):

```bash
matlab -batch "addpath('scripts'); buildFastProcess"
```

As a plug-in in a DAW:

```bash
matlab -batch "addpath('scripts'); buildPlugin([\"au\" \"vst3\"], true)"
```

This builds `build/MUE.component` and `build/MUE.vst3` and, because of `true`, copies them to `~/Library/Audio/Plug-Ins/Components/` and `~/Library/Audio/Plug-Ins/VST3/`. Then rescan plug-ins in the DAW (in Ableton Live: Settings, Plug-Ins, with Audio Units or VST3 switched on). To process a file without a DAW: `renderFile("song.wav")` in `scripts/`.
