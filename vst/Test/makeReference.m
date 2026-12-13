function makeReference(folder)
%MAKEREFERENCE Writes test audio and MATLAB's MUE output of it for Test/CompareWithMatlab.cpp.
%   makeReference(folder) writes input.bin and reference.bin (doubles, left
%   and right in turn) into folder. Run it in the MATLAB project folder.
%   The audio is 1 s of noise at -10 dBFS RMS, then 0.5 s at -60 dBFS,
%   rounded to single precision because the plug-in receives single precision.
generator = RandStream('mt19937ar', 'Seed', 1);
x = double(single([0.3 * randn(generator, 48000, 2); 0.001 * randn(generator, 24000, 2)]));
plugin = MUE;
plugin.ComponentVariation = false;
plugin.TempComp = true;
plugin.AutoGain = true;
setSampleRate(plugin, 48000);
reset(plugin);
y = zeros(size(x));
for first = 1:512:size(x, 1)
    last = min(first + 511, size(x, 1));
    y(first:last, :) = process(plugin, x(first:last, :));
end
writeDoubles(fullfile(folder, 'input.bin'), x);
writeDoubles(fullfile(folder, 'reference.bin'), y);
end

function writeDoubles(file, samples)
fileId = fopen(file, 'w');
fwrite(fileId, samples', 'double');
fclose(fileId);
end
