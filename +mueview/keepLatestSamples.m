function buffer = keepLatestSamples(buffer, frame)
%KEEPLATESTSAMPLES Adds an audio frame to a buffer that holds the most recent samples.
%   buffer = mueview.keepLatestSamples(buffer, frame) drops the oldest
%   samples of the buffer and appends the mean of the frame's channels, so
%   that the buffer always holds the last samples the plug-in received.
%   The band display computes the spectrum of this buffer.
%
%   Inputs:
%     buffer   most recent samples, oldest first, size [bufferLength, 1]
%     frame    new audio frame, size [numSamples, numChannels]
%
%   Output:
%     buffer   updated buffer, same size
%
%   MUE.process calls this only when it runs in MATLAB; the generated
%   plug-in does not contain it.
%
%   See also mueview.openBandDisplay, mueview.smoothSpectrumDb.

bufferLength = size(buffer, 1);
mono = mean(frame, 2);
numNew = size(mono, 1);

if numNew >= bufferLength
    buffer = mono(numNew - bufferLength + 1:numNew);
else
    buffer = [buffer(numNew + 1:bufferLength); mono];
end
end
