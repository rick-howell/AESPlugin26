---
name: aes-matlab-compressor-hackathon
description: Playbook for the AES MATLAB Plugin Hackathon when the task involves a compressor or analog dynamics emulation: architecture, equations, detectors, validation, MATLAB audioPlugin packaging.
---

# AES MATLAB hackathon: compressor and analog-emulation playbook

Use this when the hackathon task is, or turns out to be, a dynamics processor: a compressor, a limiter, or an emulation of hardware such as an FET (1176-style) or optical (LA-2A-style) unit. The brief is announced at the event, so confirm the task first. If it is something else, use only sections 1, 2, 8, 9 and 10 (event facts, first hour, plugin skeleton, validation, packaging).

## 0. Ground rules

- The human owns the submission and must be able to defend every line. Comment the *why* in code, keep functions small, and say which paper or measurement each design choice comes from.
- Never report a number you did not measure. Never describe MATLAB code as tested unless you ran it. If MATLAB is not available in your environment, prototype the dynamics in Python or NumPy to check the logic, port line by line, and tell the human the MATLAB is unrun.
- If the brief, the baseline code or the test data disagree with this file, the brief wins. Point out the disagreement.
- The public competition page says nothing about AI tools. The human has said agentic use is allowed; if the submission form or rules ask for disclosure, follow them.

## 1. Event facts (as of 2026-12-11; re-verify against the brief)

- Entries open 10:00 AM EST on December 12, 2026 and close 2:00 PM EST on December 13. Judging is December 14.
- The task is announced at the event by a partner. Test data, baseline code and reference papers are handed out then.
- Submission is an upload of code plus all required documentation, through a link given at the event.
- Judging criteria: meeting the challenge criteria, technical merit, innovation and originality, creative value, execution and code quality.
- The 2023 edition asked teams to improve a baseline MATLAB program so a VST emulated a real-world effect and matched pre-captured test signals. Do not assume 2026 is the same.

## 2. First hour

1. Read the brief twice. Extract the deliverable, how it is scored, the reference signals, and any constraints (sample rate, channel count, latency, required parameters, toolboxes).
2. Run the baseline end to end: `audioTestBench`, `validateAudioPlugin`, `generateAudioPlugin`. Save that state; it is the fallback submission.
3. Build the scoring harness (section 9) before changing any DSP, so every change is measured against the provided reference signals.
4. Choose a strategy: (a) fix structural flaws in the baseline, (b) fit parameters to the reference, (c) add new behavior. Do (a) and (b) first; (c) is for spare time.
5. Work in vertical slices. After each slice the plugin must still validate and generate.

## 3. Reference architecture (Giannoulis, Massberg & Reiss, JAES 2012)

Feedforward, log-domain detector placed after the gain computer. Per sample:

```
xG = 20*log10(max(abs(x), 1e-9))        % level in dB (floor avoids -Inf)
yG = static curve(xG; T, R, W)           % gain computer
xL = xG - yG                             % gain reduction wanted, >= 0
yL = detector(xL; tauA, tauR)            % attack/release smoothing
out = x * 10^((M - yL)/20)               % M = make-up gain in dB
```

Static curve, threshold T, ratio R, knee width W (all dB):

```
xG - T < -W/2           : yG = xG
|xG - T| <= W/2         : yG = xG + (1/R - 1) * (xG - T + W/2)^2 / (2*W)    (only if W > 0)
xG - T >  W/2           : yG = T + (xG - T)/R
```

One-pole smoother: `alpha = exp(-1/(tau*fs))`, `s[n] = alpha*s[n-1] + (1-alpha)*r[n]`. A 10-90 percent rise takes about 2.2 tau (tau * ln 9). Always state which convention you use for "attack time".

## 4. Detector choice

All are in the dB domain, acting on xL. Prefer the first row.

| Detector | Update | Notes |
| --- | --- | --- |
| Smooth decoupled (default) | `y1 = max(xL, aR*y1 + (1-aR)*xL); yL = aA*yL + (1-aA)*y1` | Continuous release; uses the full release time |
| Smooth branching | `if xL > yL: yL = aA*yL + (1-aA)*xL else yL = aR*yL + (1-aR)*xL` | Kink in slope at the attack/release switch |
| Branching | `if xL > yL: attack, else yL = aR*yL` | Correct release constant, but release can stop early on a plateau |
| Decoupled | `y1 = max(xL, aR*y1); yL = aA*yL + (1-aA)*y1` | Measured release is about tauA + tauR |

Checked numerically with tauA = 5 ms and tauR = 50 ms: decoupled release to 1/e took 55.2 ms, branching 50.0 ms. RMS detection: filter x squared with the same one-pole and take the root; it behaves like the amplitude version up to a time-constant scaling.

## 5. Emulating a feedback unit (Abel & Berners, AES 115, paper 5914)

A feedback compressor equals a feedforward compressor whose detector time constants are divided by the compression ratio, for a constant ratio. Digital update in amplitude units, with `Ts = 1/fs`, `lamT = 10^(T/20)`, `x = abs(input)` and a level state `mu`:

```
rho  = ratio at level mu           % R above threshold, 1 below it. Use the local inverse slope for a soft knee.
gain = (max(mu, lamT)/lamT)^(1/rho - 1)
if x >= mu:  mu = mu + Ts*rho/tauA*(x - mu)
else:        mu = mu - Ts*rho/tauR*mu
```

Verified in Python against a true sample-by-sample feedback loop (4:1, tauA = 10 ms, tauR = 100 ms, 20 dB above threshold): gain agreed to within 0.02, and the attack reached 90 percent of its drop in 2.5 ms versus 8.6 ms for plain feedforward with the same tau. Using rho = R at all levels, including below threshold, gave a gain error of 0.31 at the attack onset. Feedback also cannot be a perfect limiter and cannot look ahead.

## 6. Matching a reference unit (Gerat, Eichas & Zolzer, AES 143, paper 9852, UREI 1176)

Gray-box recipe. Fit one block at a time using a probe that isolates it:

1. Linear path H(z): exponential swept sine below threshold.
2. Static curve: slow 1 kHz amplitude ramp, output level versus input level. The 1176 has a different threshold and knee for each ratio button.
3. Level detector: branching peak detector; the paper adds an unweighted copy of |x| to match the release shape.
4. Gain smoothing: three attack-coefficient smoothers with one release coefficient, mixed with complementary weights.
5. Fit remaining parameters by minimizing time-domain RMSE with bounds.
6. Map hardware knobs to parameters with low-order polynomials (second degree sufficed).

Caution: Eq. 7 of that paper assigns the attack coefficient when |x(n)| < |x(n-1)|, which reads inverted. Decide attack versus release from the direction of gain reduction.

Fitting sketch in MATLAB (Optimization Toolbox; confirm it is available, and check which `lsqnonlin` algorithm accepts bounds; as far as I know the Levenberg-Marquardt option does not):

```matlab
% p = [thresholdDb, ratio, attackMs, releaseMs]. Bounds keep every parameter physical.
residual = @(p) refOut - simulateCompressor(p, xIn, fs);   % simulateCompressor: your own function returning a column vector
lb = [-60   1   0.05     5];
ub = [  0  20 100     2000];
opts  = optimoptions('lsqnonlin', 'Algorithm', 'trust-region-reflective', 'Display', 'iter');
pBest = lsqnonlin(residual, p0, lb, ub, opts);             % minimizes sum(residual.^2), the RMSE cost up to a constant
```

A per-sample MATLAB loop is slow inside an optimizer. Fit on short excerpts (a few seconds) that exercise attack, release and several levels.

## 7. Optical (vactrol) behavior (Najnudel et al., DAFx-23)

The paper's physical model (photoresistor charge ODEs, softplus LED law, power-law optical coupling, Newton solve) is not a one-day port. What it establishes, usable as design targets: attack is fast and gets faster with more light; release takes hundreds of milliseconds and gets longer with higher drive; in a minimal circuit the ratio and knee follow R1 / R2.

Heuristic, not from the papers: use a feedforward detector whose attack coefficient shrinks as the detected level rises, and whose release coefficient grows with gain-reduction depth and duration (a second, slower release stage). Label it as an approximation in the documentation.

## 8. Plugin skeleton (MATLAB)

Feedforward, log-domain, smooth decoupled detector. The class is a starting point: confirm `getSampleRate`, `reset` and code-generation rules against the `audioPlugin` documentation, since the tutorial page does not cover them.

```matlab
classdef MyCompressor < audioPlugin
    % Feedforward compressor, log-domain detector, smooth decoupled peak detector
    % (Giannoulis et al., JAES 60(6), 2012).

    properties                          % public properties become the plugin parameters
        Threshold = -20;                % dB, level where compression starts
        Ratio     = 4;                  % input dB per output dB above threshold
        Knee      = 6;                  % dB, total knee width; 0 gives a hard knee
        Attack    = 10;                 % ms, attack time constant tauA
        Release   = 100;                % ms, release time constant tauR
        MakeUp    = 0;                  % dB, constant gain added at the output
    end

    properties (Constant)               % maps each property to a host-visible control
        PluginInterface = audioPluginInterface( ...
            audioPluginParameter('Threshold', 'DisplayName', 'Threshold', 'Label', 'dB', 'Mapping', {'lin', -60, 0}), ...
            audioPluginParameter('Ratio',     'DisplayName', 'Ratio',     'Label', ':1', 'Mapping', {'lin', 1, 20}), ...
            audioPluginParameter('Knee',      'DisplayName', 'Knee',      'Label', 'dB', 'Mapping', {'lin', 0, 24}), ...
            audioPluginParameter('Attack',    'DisplayName', 'Attack',    'Label', 'ms', 'Mapping', {'log', 0.1, 200}), ...
            audioPluginParameter('Release',   'DisplayName', 'Release',   'Label', 'ms', 'Mapping', {'log', 5, 2000}), ...
            audioPluginParameter('MakeUp',    'DisplayName', 'Make-up',   'Label', 'dB', 'Mapping', {'lin', 0, 24}));
    end

    properties (Access = private)       % detector state must survive between process() calls
        y1 = 0;                         % peak-stage state, in dB of gain reduction
        yL = 0;                         % smoothed gain reduction, in dB
    end

    methods
        function out = process(plugin, in)
            % in: [samples x channels]. Returns audio of the same size.
            fs = getSampleRate(plugin);

            % One-pole coefficients from time constants: alpha = exp(-1/(tau*fs)).
            aA = exp(-1 / (plugin.Attack  * 1e-3 * fs));
            aR = exp(-1 / (plugin.Release * 1e-3 * fs));
            T = plugin.Threshold;  R = plugin.Ratio;  W = plugin.Knee;  M = plugin.MakeUp;

            y1 = plugin.y1;  yL = plugin.yL;      % copy state to locals: faster inside the loop
            out = zeros(size(in), 'like', in);    % preallocate for code generation

            for n = 1:size(in, 1)
                % Stereo link: drive both channels from the louder one (my choice, not from the papers).
                xG = 20*log10(max(max(abs(in(n, :))), 1e-9));

                % Static curve: below the knee, inside the knee, above the knee.
                if 2*(xG - T) < -W
                    yG = xG;
                elseif W > 0 && 2*abs(xG - T) <= W
                    yG = xG + (1/R - 1) * (xG - T + W/2)^2 / (2*W);
                else
                    yG = T + (xG - T) / R;
                end

                xL = xG - yG;                           % gain reduction wanted (dB, >= 0)

                % Smooth decoupled peak detector (Giannoulis Eq. 17).
                y1 = max(xL, aR*y1 + (1 - aR)*xL);      % peak stage: instant attack, smooth release
                yL = aA*yL + (1 - aA)*y1;               % attack smoothing of the peak stage

                g = 10^((M - yL) / 20);                 % control voltage c = -yL, plus make-up
                out(n, :) = in(n, :) * g;
            end

            plugin.y1 = y1;  plugin.yL = yL;            % save state for the next frame
        end

        function reset(plugin)
            % Called by the host to clear state, for example when playback restarts.
            plugin.y1 = 0;
            plugin.yL = 0;
        end
    end
end
```

## 9. Validation toolkit

Generate probes at the plugin's own sample rate, and call `reset(plugin)` before each run. Feed stereo, as the default interface has two channels.

```matlab
plugin = MyCompressor;
fs = getSampleRate(plugin);              % verify this value; resample reference audio to match if it differs
t  = (0:5*fs-1)' / fs;

% (a) Slow 1 kHz amplitude ramp: the compressor settles, so output level versus input level
%     traces the static curve (Gerat et al. used a 0 to 1 ramp over 120 s on the real unit).
xRamp = linspace(0, 1, numel(t))' .* sin(2*pi*1000*t);

% (b) Amplitude-modulated sine: probes effective compression ratio (Giannoulis Eq. 24).
m = 0.5;  fm = 8;  fc = 1000;
xAM = (1 + m*cos(2*pi*fm*t)) .* cos(2*pi*fc*t);

% (c) Level steps, quiet then loud then quiet: shows attack and release envelopes.
xStep = [0.05*ones(fs,1); 0.5*ones(fs,1); 0.05*ones(fs,1)] .* sin(2*pi*1000*t(1:3*fs));

reset(plugin);
yRamp = process(plugin, [xRamp xRamp]);  yRamp = yRamp(:, 1);
```

Static curve: compute windowed RMS of input and output in dB, plot output versus input, and check that the slope above threshold is 1/R. Effective ratio: the ratio of input to output envelope swing in dB for probe (b). Giannoulis defines it from sideband and carrier amplitudes, but his wording leaves units open, so check the definition before coding it.

Scoring against reference audio (RMSE, Pearson correlation, magnitude-squared coherence, as in Gerat et al.):

```matlab
function s = scoreAgainstReference(ref, mdl, fs)
    % ref, mdl: column vectors at the same sample rate.
    n = min(numel(ref), numel(mdl));  ref = ref(1:n);  mdl = mdl(1:n);

    % Align in time: latency from look-ahead or filters would otherwise count as error.
    [c, lags] = xcorr(ref, mdl, round(0.01*fs), 'coeff');   % Signal Processing Toolbox
    [~, k] = max(c);  lag = lags(k);
    if lag > 0
        mdl = [zeros(lag, 1); mdl(1:end-lag)];       % model arrives early: delay it
    elseif lag < 0
        mdl = [mdl(1-lag:end); zeros(-lag, 1)];      % model arrives late: advance it
    end
    % Do not level-match unless the brief scores that way; a gain error is a real error.

    rmse = sqrt(mean((ref - mdl).^2));               % time-domain error (the fitting cost)
    r    = corrcoef(ref, mdl);  r = r(1, 2);          % envelope similarity
    [Cxy, ~] = mscohere(ref, mdl, hann(4096), 2048, 4096, fs);   % linear relation per frequency
    s = struct('RMSE', rmse, 'Pearson', r, 'MeanCoherence', mean(Cxy), 'LagSamples', lag);
end
```

Other checks from the papers: THD of a unity-amplitude sine versus frequency (fast detectors raise gain ripple and odd harmonics), fidelity of envelope shape (correlation of dB envelopes before and after), and PEAQ (GstPEAQ) as an indicative perceptual score.

## 10. Packaging and submission

- `audioTestBench(MyCompressor)` to audition; `validateAudioPlugin MyCompressor` before every generate; `generateAudioPlugin MyCompressor` to build.
- Per the MATLAB reference page: the default output is VST 2; `-vst3` builds VST 3 and adds a Bypass parameter; `-au` is macOS only; `-exe` builds a standalone; `-outdir` and `-output` set where the file goes and what it is called. The class must be on the MATLAB path, and folder names with spaces can break builds. Reference pages were read from stored copies, so recheck defaults.
- Configure a supported C++ compiler before the event day and generate the tutorial's `StereoWidth` once end to end.
- Parameter mappings: `{'lin',min,max}`, `{'log',min,max}` (min above 0), `{'pow',exponent,min,max}`, `{'int',min,max}`, `{'enum',...}`.
- Submit early. The deadline is 2:00 PM EST on December 13; the upload link is given at the event.
- Documentation counts for judging: include your measured plots (static curve, step envelopes, scores against the reference), a block diagram, the parameter table, and what each design choice rests on.

## 11. Pitfalls

1. Time-constant conventions differ. Check what the baseline calls attack and release before tuning against reference audio.
2. A linear-domain detector that returns to zero gives attack lag and a release kink at threshold. Keep the detector in the log domain after the gain computer.
3. Decoupled release is about tauA + tauR. Plain branching can end a release early on a plateau. Use the smooth variants.
4. Feedback hardware needs time constants divided by the instantaneous ratio, and rho must be 1 below threshold.
5. Hardware such as the 1176 changes threshold and knee with the ratio button. One static curve will not match it.
6. Detector state must persist across `process` calls and be cleared in `reset`.
7. Clamp the level before the log; 20*log10(0) is minus infinity.
8. Align latency before computing error against a reference.
9. Do not edit the plugin class while a generated binary is loaded in a DAW; rebuild and reload.

## 12. References

- Giannoulis, Massberg & Reiss, "Digital Dynamic Range Compressor Design: A Tutorial and Analysis," JAES 60(6), 2012.
- Floru, "Attack and Release Time Constants in RMS-Based Feedback Compressors," JAES 47(10), 1999.
- Abel & Berners, "On Peak-Detecting and RMS Feedback and Feedforward Compressors," AES Convention Paper 5914, 2003.
- Gerat, Eichas & Zolzer, "Virtual Analog Modeling of a UREI 1176LN Dynamic Range Control System," AES Convention Paper 9852, 2017.
- Najnudel, Muller, Helie & Roze, "Power-balanced dynamic modeling of vactrols: application to a VTL5C3/2," DAFx-23, 2023.
- MathWorks: Design an Audio Plugin; audioPluginParameter; generateAudioPlugin (documentation pages).
- AES Student Competition: MATLAB Hackathon page (dates, criteria).
