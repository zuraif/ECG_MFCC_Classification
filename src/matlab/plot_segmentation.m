% =========================================================================
% --- COMPLETE SCRIPT: SWT-SHANNON + MFCC + DELTAS ---
% =========================================================================

% 1. DEFINE FILE PATH AND SAMPLING FREQUENCY (Fs)
file_path = fullfile('..', '..', 'data', 'raw', 'AS', 'New_AS_001.wav'); % Change this to one of your file paths
% =========================================================================
% SCRIPT VERSION: SWT-SHANNON ENERGY PEAK EXTRACTION (with Padding fix)
% =========================================================================
% 1. LOAD DATA
try
    [audio_data, Fs] = audioread(file_path);
    % If stereo, convert to mono
    if size(audio_data, 2) > 1
        audio_data = audio_data(:, 1);
    end
    
catch ME
    error(['Error loading file: ', ME.message]);
end
% --- START OF PEAK EXTRACTION LOGIC ---
% Ensure the signal is a column vector
audio_data = audio_data(:);
N = length(audio_data);
% 1. Determine SWT Level
level = 6; 
required_divisor = 2^level;
% --- FIX FOR SWT COMPATIBILITY (New Code Block) ---
if mod(N, required_divisor) ~= 0
    num_to_pad = required_divisor - mod(N, required_divisor);
    audio_data_padded = [audio_data; zeros(num_to_pad, 1)];
    
    fprintf('Signal length %d is incompatible with SWT level %d (divisor %d).\n', N, level, required_divisor);
    fprintf('Padding %d zeros. New length is %d.\n', num_to_pad, length(audio_data_padded));
    
    N_padded = length(audio_data_padded);
    data_for_swt = audio_data_padded;
else
    data_for_swt = audio_data;
    N_padded = N;
end
% ---------------------------------------------------
wname = 'db6'; 
% 2. Perform the Stationary Wavelet Transform (SWT)
[A, D] = swt(data_for_swt, level, wname); 
% 3. DENOISING & RECONSTRUCTION (Sum D3 to D6)
useful_levels = D(3:level, :); 
denoise_data_padded = sum(useful_levels, 1)'; 
% 4. SHANNON ENERGY ENVELOPE (using the padded data)
se_signal = denoise_data_padded.^2; 
epsilon = 1e-12; 
se_signal(se_signal == 0) = epsilon; 
envelope_padded = -se_signal .* log(se_signal); 
envelope_padded = envelope_padded / max(envelope_padded); % Normalize the envelope itself
% --- Remove Padding from Denoised Signal and Envelope for Analysis/Plotting ---
denoise_data = denoise_data_padded(1:N);
envelope = envelope_padded(1:N);
% ----------------------------------------------------------------------------
% 5. SMOOTHING AND PEAK EXTRACTION
window_size = floor(Fs / 50); % 20 ms smoothing
envelope = movmean(envelope, window_size);
[~, peak_indices] = findpeaks(envelope, 'MinPeakProminence', 0.15, 'MinPeakDistance', floor(Fs * 0.2)); 
% --- END OF PEAK EXTRACTION LOGIC ---
% 6. PLOTTING 
figure('Name', 'SWT-Shannon Energy Peak Extraction');
t = (0:N-1) / Fs; % Time vector (using the original length N)
subplot(3, 1, 1);
plot(t, audio_data);
title('Original PCG Signal');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;
subplot(3, 1, 2);
plot(t, denoise_data);
title('SWT Denoised Signal (D3-D6 Reconstruction) [Padding Removed]');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;
subplot(3, 1, 3);
plot(t, envelope, 'b');
hold on;
plot(t(peak_indices), envelope(peak_indices), 'ro', 'MarkerSize', 8, 'LineWidth', 2);
title('Shannon Energy Envelope with Extracted Peaks (S1 & S2 Candidates) [Padding Removed]');
xlabel('Time (s)');
ylabel('Normalized Energy');
legend('Energy Envelope', 'Extracted Peak', 'Location', 'best');
grid on;
hold off;
disp('--------------------------------------------------');
disp(['Found ', num2str(length(peak_indices)), ' candidate peaks for S1/S2.']);
disp('Peak Time (s):');
disp((peak_indices'/Fs));


% =========================================================================
% MFCC CALCULATION AND PLOTTING 
% =========================================================================
% 1. Define MFCC Parameters and Window
window_size_ms = 25;   
overlap_ms = 10;       
num_coeffs = 13;       
num_filters = 40;      
% Convert milliseconds to samples
window_length = floor(window_size_ms * Fs / 1000);
overlap_length = floor(overlap_ms * Fs / 1000);
% Create the window vector 
window_vector = hamming(window_length); 
disp('Calculating MFCCs with manual BandEdges and fixed window syntax...');

% 2. Calculate Mel Frequency Band Edges
fmin = 0;
fmax = Fs / 2; 
mel_fmin = 1125 * log(1 + fmin / 700);
mel_fmax = 1125 * log(1 + fmax / 700);
mel_points = linspace(mel_fmin, mel_fmax, num_filters + 1);
band_edges_hz = 700 * (exp(mel_points / 1125) - 1);

% 3. Calculate MFCCs
% M is (Frames x Coefficients), T is the time vector
[M, T] = mfcc(audio_data, Fs, ...
              'Window', window_vector, ...
              'OverlapLength', overlap_length, ...
              'NumCoeffs', num_coeffs, ...
              'BandEdges', band_edges_hz); 

% 4. Plotting the Static MFCCs
T_vector = T(:); 
M_transposed = M';
figure('Name', 'MFCC Plot (Cepstrogram)');
imagesc(T_vector, 1:num_coeffs, M_transposed); 
axis xy; 
colormap(jet); 
c = colorbar;      
title('Mel-Frequency Cepstral Coefficients (MFCCs) of Heart Sound');
xlabel('Time (s)');
ylabel('Cepstral Coefficient Index');
c.Label.String = 'MFCC Magnitude';
yticks(1:num_coeffs);
yticklabels(cellstr(num2str((1:num_coeffs)')));


% =========================================================================
% --- NEW CODE: DELTA AND DELTA-DELTA MFCC CALCULATION AND PLOTTING ---
% =========================================================================

% The deltas function requires the Signal Processing Toolbox or Audio Toolbox
% 1. Calculate Delta (First Derivative) MFCCs
delta_coeffs = deltas(M); 

% 2. Calculate Delta-Delta (Second Derivative / Acceleration) MFCCs
delta_delta_coeffs = deltas(delta_coeffs);

% 3. Plotting the Delta and Delta-Delta MFCCs
figure('Name', 'MFCC Derivatives (Delta and Delta-Delta)');

% --- Subplot 1: Delta MFCCs (First Derivative) ---
subplot(2, 1, 1);
imagesc(T_vector, 1:num_coeffs, delta_coeffs'); 
axis xy; 
colormap(jet); 
c1 = colorbar;      
title('Delta (\Delta) MFCCs (First Derivative)');
xlabel('Time (s)');
ylabel('Cepstral Coefficient Index');
c1.Label.String = '\Delta MFCC Magnitude';
yticks(1:num_coeffs);
yticklabels(cellstr(num2str((1:num_coeffs)')));
grid on;

% --- Subplot 2: Delta-Delta MFCCs (Second Derivative) ---
subplot(2, 1, 2);
imagesc(T_vector, 1:num_coeffs, delta_delta_coeffs'); 
axis xy; 
colormap(jet); 
c2 = colorbar;      
title('Delta-Delta (\Delta\Delta) MFCCs (Second Derivative / Acceleration)');
xlabel('Time (s)');
ylabel('Cepstral Coefficient Index');
c2.Label.String = '\Delta\Delta MFCC Magnitude';
yticks(1:num_coeffs);
yticklabels(cellstr(num2str((1:num_coeffs)')));
grid on;

linkaxes([subplot(2,1,1) subplot(2,1,2)], 'x');
sgtitle('Temporal Feature Dynamics of Heart Sound');