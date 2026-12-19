% visualize_segmentation.m
% Visualizes segmentation results for a single file
clc; clear; close all;

%% Paths
denoisedFolder = 'C:\Users\zurai\OneDrive\Documents\Major Project\test1';
segmentedFolder = 'C:\Users\zurai\OneDrive\Documents\Major Project\test2';
fileName = 'denoised_normalized_New_MVP_001.wav'; % CHANGE THIS TO YOUR FILE
%% Load Data
[x, fs] = audioread(fullfile(denoisedFolder, fileName));
load(fullfile(segmentedFolder, [fileName(1:end-4) '_locs.mat']), 'locs');

%% NEW STEP: Pad the signal for SWT compatibility (for the plot)
level = 4;
power_of_2 = 2^level;
signal_length = length(x);
remainder = rem(signal_length, power_of_2);

if remainder ~= 0
    pad_length = power_of_2 - remainder;
    x_to_process = [x; zeros(pad_length, 1)];
else
    x_to_process = x;
end

%% Visualization
t = (0:length(x)-1)/fs;

figure;
subplot(2,1,1);
plot(t, x);
hold on;
plot(t(locs), x(locs), 'ro', 'MarkerFaceColor', 'r'); % Plot the detected peaks
title('Normalized Denoised Audio with Detected Peaks');
xlabel('Time (s)');
ylabel('Amplitude');
legend('Signal', 'S1/S2 Peaks');
grid on;

subplot(2,1,2);
% Recompute envelope for plotting using the padded signal
wname = 'db6'; 
C = swt(x_to_process, level, wname); % Use the padded signal here
D = C(3,:).^2;
energy_envelope = -D .* log(D);
energy_envelope(isnan(energy_envelope)) = 0;
smoothed_envelope = smooth(energy_envelope, round(fs * 0.05));

% Truncate the envelope to match the original signal length for plotting
plot(t, smoothed_envelope(1:signal_length)); 
hold on;
plot(t(locs), smoothed_envelope(locs), 'ro', 'MarkerFaceColor', 'r');
title('Shannon Energy Envelope');
xlabel('Time (s)');
ylabel('Energy');
grid on;

linkaxes([subplot(2,1,1) subplot(2,1,2)], 'x');