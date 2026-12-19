% segment_heart_sounds.m
% Segments heart sound cycles from a denoised audio file using SWT
clc; clear; close all;

%% Paths
% IMPORTANT: Ensure these paths are correct for your system
inputFolder  = 'C:\Users\zurai\OneDrive\Documents\Major Project\test1';
outputFolder = 'C:\Users\zurai\OneDrive\Documents\Major Project\test2';
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end

%% Get list of audio files
audioFiles = dir(fullfile(inputFolder, 'denoised_normalized_*.wav')); 
%% Main Loop: Process each audio file
for k = 1:length(audioFiles)
    fileName = audioFiles(k).name;
    
    % Read the audio file
    [x, fs] = audioread(fullfile(inputFolder, fileName));
    
    %% Step 1: Multi-band filtering for a robust envelope
    % Low-frequency band (S1/S2)
    bpFilt1 = designfilt('bandpassfir', 'FilterOrder', 50, ...
        'CutoffFrequency1', 50, 'CutoffFrequency2', 150, 'SampleRate', fs);
    x_band1 = filter(bpFilt1, x);

    % High-frequency band (S1/S2)
    bpFilt2 = designfilt('bandpassfir', 'FilterOrder', 50, ...
        'CutoffFrequency1', 150, 'CutoffFrequency2', 400, 'SampleRate', fs);
    x_band2 = filter(bpFilt2, x);
    
    % Now, we will combine the energy envelopes from both bands
    
    %% Step 2: Pad the signal for SWT compatibility
    level = 4;
    power_of_2 = 2^level;
    signal_length = length(x);
    remainder = rem(signal_length, power_of_2);
    
    if remainder ~= 0
        pad_length = power_of_2 - remainder;
        x_band1_to_process = [x_band1; zeros(pad_length, 1)];
        x_band2_to_process = [x_band2; zeros(pad_length, 1)];
        fprintf('File: %s | Padded signal from %d to %d samples.\n', ...
            fileName, signal_length, length(x_band1_to_process));
    else
        x_band1_to_process = x_band1;
        x_band2_to_process = x_band2;
        fprintf('File: %s | Signal length is compatible. No padding needed.\n', fileName);
    end
    
    %% Step 3: Compute and Combine Multi-band Energy Envelopes
    wname = 'db6';
    [C1, ~] = swt(x_band1_to_process, level, wname);
    [C2, ~] = swt(x_band2_to_process, level, wname);
    
    D1 = C1(3,:).^2;
    D2 = C2(3,:).^2;

    energy_envelope1 = abs(-D1 .* log(D1));
    energy_envelope2 = abs(-D2 .* log(D2));
    energy_envelope1(isnan(energy_envelope1)) = 0;
    energy_envelope2(isnan(energy_envelope2)) = 0;
    
    % Combine envelopes by summing them
    combined_envelope = energy_envelope1 + energy_envelope2;

    target_fs = 1000;
    envelope_downsampled = resample(combined_envelope, target_fs, fs);
    fs_new = target_fs;
    
    winSize_light = round(fs_new * 0.01);
    smoothed_envelope = smooth(envelope_downsampled, winSize_light, 'sgolay');

    %% Step 4: Robust Peak Detection with Dynamic Threshold
    [pks, locs_ds] = findpeaks(smoothed_envelope, 'MinPeakDistance', round(fs_new * 0.2));
    
    if isempty(pks)
        locs = [];
    else
        local_median = movmedian(smoothed_envelope, round(fs_new * 0.4));
        dynamic_threshold = local_median * 1.5;
        is_above_threshold = smoothed_envelope(locs_ds) > dynamic_threshold(locs_ds);
        locs_ds_filtered = locs_ds(is_above_threshold);

        locs = round(locs_ds_filtered * (fs / fs_new));
    end
    
    %% Step 5: Filter out peaks from the padded region
    if ~isempty(locs)
        end_buffer = round(fs * 0.2);
        locs = locs(locs < (signal_length - end_buffer));
    end
    
    %% Step 6: Plotting for Debugging
    if ~isempty(locs)
        t_new = (0:length(smoothed_envelope)-1)/fs_new;
        figure;
        plot(t_new, smoothed_envelope);
        hold on;
        plot(t_new, dynamic_threshold, 'g--', 'LineWidth', 1.5);
        locs_ds_filtered_plot = locs_ds_filtered(locs_ds_filtered < (round(signal_length * (fs_new / fs)) - round(fs_new * 0.2)));
        plot(t_new(locs_ds_filtered_plot), smoothed_envelope(locs_ds_filtered_plot), 'ro', 'MarkerFaceColor', 'r');
        title(['Segmentation Results for ' fileName]);
        xlabel('Time (s)');
        ylabel('Smoothed Envelope Energy');
        legend('Smoothed Envelope', 'Dynamic Threshold', 'Detected Peaks');
        grid on;
        
        fprintf('Displaying plot for %s. Close the figure to continue.\n', fileName);
        waitfor(gcf);
    else
        fprintf('No valid peaks found for %s. Skipping plot.\n', fileName);
    end
    
    %% Step 7: Save Segmentation Data
    save(fullfile(outputFolder, [fileName(1:end-4) '_locs.mat']), 'locs', 'fs');
    fprintf('Processed and saved segmentation data for %s\n', fileName);
end

disp('✅ All files segmented and saved to output folder.');