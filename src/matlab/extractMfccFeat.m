function features = extractMfccFeat(y, Fs)
% extractMfccFeat: Extracts MFCC features with delta and delta-delta coefficients.
%   
%   Inputs:
%       y: The input audio signal data.
%       Fs: The sampling frequency of the signal.
%
%   Output:
%       features: A 1x78 vector containing the extracted MFCC features.

    windowLength = floor(0.025 * Fs); % 25 ms window
    hopLength = floor(0.010 * Fs);    % 10 ms hop

    afe = audioFeatureExtractor( ...
        'SampleRate', Fs, ...
        'Window', hann(windowLength, 'periodic'), ...
        'OverlapLength', windowLength - hopLength, ...
        'mfcc', true);
    
    mfccs_per_frame = extract(afe, y);
    
    numCoeffs = 13;
    if size(mfccs_per_frame, 2) >= numCoeffs
        mfccs_per_frame = mfccs_per_frame(:, 1:numCoeffs);
    else
        features = [];
        return;
    end

    delta = deltas(mfccs_per_frame);
    delta_delta = deltas(delta);
    
    all_coeffs = [mfccs_per_frame, delta, delta_delta];
    
    mean_coeffs = mean(all_coeffs, 1);
    std_coeffs = std(all_coeffs, 0, 1);
    
    features = [mean_coeffs, std_coeffs];
    
    if size(features, 1) > size(features, 2)
        features = features';
    end
end