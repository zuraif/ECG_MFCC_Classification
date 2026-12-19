%==========================================================================
% HEART SOUND ANALYSIS FOR 5 INDIVIDUAL FILES
%==========================================================================

% --- USER ACTION REQUIRED: SPECIFY YOUR 5 AUDIO FILE PATHS HERE ---

% IMPORTANT: Replace the example paths with the FULL path to your actual files.
% Use single quotes (') and ensure the path is correct for your operating system.
audio_file_paths = {
    fullfile('..', '..', 'data', 'raw', 'AS', 'New_AS_001.wav'),
    fullfile('..', '..', 'data', 'raw', 'MR', 'New_MR_001.wav'),
    fullfile('..', '..', 'data', 'raw', 'MS', 'New_MS_001.wav'),
    fullfile('..', '..', 'data', 'raw', 'MVP', 'New_MVP_001.wav'),
    fullfile('..', '..', 'data', 'raw', 'N', 'New_N_001.wav')
};
% -------------------------------------------------------------

num_files = length(audio_file_paths);

if num_files ~= 5
    error('Expected exactly 5 file paths, but found %d. Please check the "audio_file_paths" cell array.', num_files);
end

scaling_factors = [0.8, 1.5, 0.5, 1.2, 0.9]; 

% Initialize cell arrays to store the data
denormalized_sounds = cell(1, num_files);
renormalized_sounds = cell(1, num_files);
file_names = cell(1, num_files);

disp('Starting audio file loading and processing...');
fprintf('---------------------------------------------------\n');

% 2. Load, Denormalize, and Renormalize Each File
for i = 1:num_files
    file_path = audio_file_paths{i};
    
    [~, name, ext] = fileparts(file_path);
    file_names{i} = [name, ext];

    try
        [data, ~] = audioread(file_path); 
        
        if size(data, 2) > 1
            data = data(:, 1); 
        end
        
        % --- STEP A: DELIBERATE DENORMALIZATION ---
        % Multiply the (already normalized) data by a factor to create peak differences
        denorm_data = data * scaling_factors(i);
        denormalized_sounds{i} = denorm_data;

        % --- STEP B: RENORMALIZATION ---
        % Find the absolute peak of the new "raw" (denormalized) signal
        peak_value = max(abs(denorm_data));
        
        if peak_value > 0
            % Normalize the signal by its new peak value
            renorm_data = denorm_data / peak_value;
            renormalized_sounds{i} = renorm_data;
        else
            renormalized_sounds{i} = denorm_data; % Keep as is if peak is zero
        end

        disp(['Processed: ', file_names{i}, ' | Denormalized Peak: ', num2str(peak_value, '%.4f')]);

    catch ME
        warning(['Could not read file: ', file_names{i}, '. Error: ', ME.message]);
        denormalized_sounds{i} = [];
        renormalized_sounds{i} = [];
        continue; 
    end
end

% Filter out any failed loads
valid_indices = ~cellfun(@isempty, denormalized_sounds);
denormalized_sounds = denormalized_sounds(valid_indices);
renormalized_sounds = renormalized_sounds(valid_indices);
file_names = file_names(valid_indices);

num_processed = length(denormalized_sounds);

if num_processed == 0
    error('No audio data successfully loaded. Please check your file paths and formats.');
end

fprintf('---------------------------------------------------\n');
disp('Processing complete. Generating subplots...');


% 3. Plotting: One Figure, Two Subplots
figure('Name', 'Heart Sound Normalization Comparison', 'Position', [100, 100, 1000, 700]); % Custom size for better viewing
hold on; 

% Find the length of the shortest successful sound for consistent plotting
min_length = min(cellfun(@length, denormalized_sounds));


% --- SUBPLOT 1: Denormalized Sounds (Showing peak energy difference) ---
subplot(2, 1, 1); % 2 rows, 1 column, position 1
hold on;
title('1. Non-Normalized Heart Sounds (Simulated Raw Data)');
xlabel('Sample Index'); 
ylabel('Amplitude (Simulated Raw Energy)');

for i = 1:num_processed
    peak = max(abs(denormalized_sounds{i}));
    plot(denormalized_sounds{i}(1:min_length), 'DisplayName', ...
         [file_names{i}, ' (Peak: ', num2str(peak, '%.2f'), ')']);
end

legend('Location', 'bestoutside', 'Interpreter', 'none', 'FontSize', 8);
grid on;
hold off;


% --- SUBPLOT 2: Renormalized Sounds (Peak energy is unity) ---
subplot(2, 1, 2); % 2 rows, 1 column, position 2
hold on;
title('2. Normalized Heart Sounds (Peak Energy is Unity)');
xlabel('Sample Index'); 
ylabel('Normalized Amplitude');

for i = 1:num_processed
    plot(renormalized_sounds{i}(1:min_length), 'DisplayName', ['Normalized ', file_names{i}]);
end

legend('Location', 'bestoutside', 'Interpreter', 'none', 'FontSize', 8);
grid on;
% Draw reference lines at y=1 and y=-1
yline(1, '--r', 'Peak Limit');
yline(-1, '--r');
hold off;

% Add a super title for the entire figure
sgtitle('Comparison of Heart Sounds Before and After Normalization');

