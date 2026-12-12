function [values, seed] = randomNormal(seed, count, clipSigmas)
%RANDOMNORMAL Clipped standard-normal random numbers from MUE's own generator.
%   [values, seed] = mue.randomNormal(seed, count, clipSigmas)
%
%   MUE does not use rand or randn, because they would change MATLAB's
%   global random state and would not give the same numbers in generated
%   C++ code. The generator is the Park-Miller linear congruential
%   generator (seed * 16807 mod 2^31 - 1), and the normal numbers come from
%   the Box-Muller transform.
%
%   Inputs:
%     seed         generator state, whole number from 1 to 2147483646
%     count        how many numbers to return (fixed, >= 1)
%     clipSigmas   values are limited to +/- clipSigmas
%
%   Outputs:
%     values   size [count, 1], mean 0, standard deviation about 1
%     seed     generator state after the draws (pass it to the next call)
%
%   See also mue.drawComponentSet, mue.stepDrift.

modulus = 2147483647;
values = zeros(count, 1);
for k = 1:count
    seed = mod(16807 * seed, modulus);
    uniformA = seed / modulus;
    seed = mod(16807 * seed, modulus);
    uniformB = seed / modulus;
    normal = sqrt(-2 * log(uniformA)) * cos(2 * pi * uniformB);
    values(k) = min(max(normal, -clipSigmas), clipSigmas);
end
end
