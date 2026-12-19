% Adaptive Bandpass Denoiser
% Reads audio files from input folder, analyzes them, and applies a custom bandpass filter
clc; clear; close all;

%% Paths
inputFolder  = 'C:\Users\zurai\OneDrive\Documents\Major Project\test';   % folder with raw audio
outputFolder = 'C:\Users\zurai\OneDrive\Documents\Major Project\test1';  % folder to save denoised audio
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% Get list of audio files
audioFiles = dir(fullfile(inputFolder, '*.wav')); % change extension if needed

%% Process each audio file
for k = 1:length(audioFiles)
    
    %% Step 1: Read Audio
    fileName = audioFiles(k).name;
    [x, fs] = audioread(fullfile(inputFolder, fileName));
    
    % If stereo, convert to mono
    if size(x,2) > 1
        x = mean(x,2);
    end
    
    %% Step 2: Adaptive Analysis - Determine Cutoff Frequencies
    
    % Use pwelch to get the Power Spectral Density (PSD)
    [pxx, f] = pwelch(x, hamming(round(fs/10)), [], [], fs);
    
    % Normalize the PSD for easier analysis
    pxx = pxx / max(pxx);
    
    % --- Determine Lower Cutoff (High-Pass) ---
    % Find the frequency where the power drops below a certain threshold
    % This helps remove low-frequency rumble.
    low_idx = find(pxx(f < 200) < 0.05, 1, 'first'); % Look for low-power region below 200 Hz
    if isempty(low_idx)
        fLow = 40; % Default if no clear low-freq noise found
    else
        fLow = f(low_idx);
        if fLow < 20 % Don't go too low
            fLow = 20;
        end
    end
    
    % --- Determine Upper Cutoff (Low-Pass) ---
    % Find the frequency where the power drops off significantly
    % This helps remove high-frequency noise/hiss.
    high_idx = find(pxx(f > 100) < 0.01, 1, 'first'); % Look for low-power region above 100 Hz
    if isempty(high_idx)
        fHigh = 500; % Default if no clear high-freq noise found
    else
        fHigh = f(high_idx) + 50; % Add a buffer to not cut off too early
        if fHigh > 1500 % Don't go too high
            fHigh = 1500;
        end
    end
    
    % Ensure fLow is less than fHigh
    if fLow >= fHigh
        fLow = 40;
        fHigh = 500;
    end

    %% Step 3: Design and Apply Dynamic Filter
    filterOrder = 300;
    bpFilt = designfilt('bandpassfir', ...
        'FilterOrder', filterOrder, ...
        'CutoffFrequency1', fLow, ...
        'CutoffFrequency2', fHigh, ...
        'SampleRate', fs);

    %% Step 4: Apply Filter
    y = filter(bpFilt, x);

%% Step 5: Normalize the Denoised Signal
y = y / max(abs(y)); % Scale the signal by its maximum absolute value
y(y > 1) = 1;        % Cap values at 1 to prevent clipping
y(y < -1) = -1;      % Cap values at -1

%% Step 6: Save to Output Folder
outFile = fullfile(outputFolder, ['denoised_normalized_' fileName]);
audiowrite(outFile, y, fs);
    %% Log
    fprintf('Processed %s → Adaptive Bandpass [%.1f Hz – %.1f Hz]\n', fileName, fLow, fHigh);
end

disp('✅ All files processed and saved to output folder.');