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

- **Mac, full Xcode:** everything works: `validateAudioPlugin MUE` and `generateAudioPlugin` (Audio Unit, VST3, VST 2).
- **Mac, only Apple's Command Line Tools:** measured on Sam's Mac (MATLAB R2026a, Command Line Tools 26.6): `validateAudioPlugin MUE` works, including C++ code generation and the compiled test, after this setting (it records the Xcode license as accepted; MathWorks does not officially support it):
  ```bash
  defaults write com.apple.dt.Xcode IDEXcodeVersionForAgreedToGMLicense 26.6
  ```
  `generateAudioPlugin` does not work there for any format, because it calls `xcodebuild`, which only full Xcode contains.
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

```bash
matlab -batch "addpath('scripts'); buildPlugin"
```

Copy `build/MUE.component` to `~/Library/Audio/Plug-Ins/Components/` or `build/MUE.vst3` to `~/Library/Audio/Plug-Ins/VST3/`, then rescan plug-ins in the DAW. To process a file without a DAW: `renderFile("song.wav")` in `scripts/`.
