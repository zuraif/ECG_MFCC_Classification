function [peak_indices, envelope, denoise_data] = extract_pcg_peaks(audio_data, Fs)
% EXTRACT_PCG_PEAKS Generates a robust energy envelope using SWT and Shannon Energy
% and extracts the main heart sound peaks (S1 and S2).
%
% INPUTS:
%   audio_data: The heart sound signal (PCG).
%   Fs: The sampling frequency of the signal (Hz).
%
% OUTPUTS:
%   peak_indices: Indices of the extracted peaks in the envelope.
%   envelope: The final robust energy envelope.
%   denoise_data: The denoised signal (sum of useful wavelet levels).

% --- 1. PRE-PROCESSING & STATIONARY WAVELET TRANSFORM (SWT) ---

% Ensure the signal is a column vector
audio_data = audio_data(:);
N = length(audio_data);

% Determine the appropriate level for the SWT
% A common practice for PCG is to analyze levels 3-6 (corresponding roughly to 20-250 Hz)
% Max level should be log2(length(data))
max_level = floor(log2(N));
if max_level < 6
    level = max_level - 1; % Use a safer lower level if signal is short
else
    level = 6; % Use level 6 as per typical PCG literature
end

% Use 'db6' or similar Daubechies wavelet family
wname = 'db6'; 

% Perform the Stationary Wavelet Transform (SWT)
% A: Approximation coefficients, D: Detail coefficients
% The SWT is preferred over DWT as it is translation-invariant.
[A, D] = swt(audio_data, level, wname); 

% --- 2. DENOISING & RECONSTRUCTION ---

% Sum the detail coefficients that capture the main heart sound energy (S1/S2: 20-250 Hz)
% This usually corresponds to levels D3 to D6.
% D(1,:) is level 1 (high frequency, mostly noise)
% D(6,:) is level 6 (low frequency)
useful_levels = D(3:level, :); 

% Reconstruct the denoised signal by summing the useful detail coefficients.
% This acts as a robust band-pass filter.
denoise_data = sum(useful_levels, 1)'; 

% --- 3. SHANNON ENERGY ENVELOPE ---

% The Shannon Energy (SE) of a signal x is: SE = -x^2 * log(x^2)
% It amplifies large values and suppresses small ones, sharpening the peaks.
se_signal = denoise_data.^2; % Square the signal
% Add a small epsilon to avoid log(0)
epsilon = 1e-12; 
se_signal(se_signal == 0) = epsilon; 
envelope = -se_signal .* log(se_signal); 
envelope = envelope / max(envelope); % Normalize the envelope itself

% --- 4. SMOOTHING AND PEAK EXTRACTION ---

% Smooth the envelope to remove high-frequency noise created by squaring/log
% A moving average or Gaussian filter is common.
window_size = floor(Fs / 50); % Approximately 20 ms smoothing window
envelope = movmean(envelope, window_size);

% Find the peaks
% 'MinPeakProminence' is a crucial parameter to ensure only the major S1 and S2 peaks are found.
% This value depends heavily on the signal quality. A prominence of 0.1 to 0.3 is a good starting point.
[~, peak_indices] = findpeaks(envelope, 'MinPeakProminence', 0.15, 'MinPeakDistance', floor(Fs * 0.2)); 
% MinPeakDistance (0.2s = 200ms) ensures S1 and S2 are not identified as a single peak.

% --- 5. PLOTTING ---
figure('Name', 'SWT-Shannon Energy Peak Extraction');
t = (0:N-1) / Fs; % Time vector

subplot(3, 1, 1);
plot(t, audio_data);
title('Original PCG Signal');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

subplot(3, 1, 2);
plot(t, denoise_data);
title('SWT Denoised Signal (D3-D6 Reconstruction)');
xlabel('Time (s)');
ylabel('Amplitude');
grid on;

subplot(3, 1, 3);
plot(t, envelope, 'b');
hold on;
plot(t(peak_indices), envelope(peak_indices), 'ro', 'MarkerSize', 8, 'LineWidth', 2);
title('Shannon Energy Envelope with Extracted Peaks (S1 & S2 Candidates)');
xlabel('Time (s)');
ylabel('Normalized Energy');
legend('Energy Envelope', 'Extracted Peak');
grid on;
hold off;

end % End of function
