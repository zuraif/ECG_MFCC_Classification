% normalizeAudio.m - Normalizes all audio files and saves them to a new folder
function normalizeAudio(rawPath, preprocessedPath)

    if ~isfolder(preprocessedPath)
        mkdir(preprocessedPath);
    end

    DBFolder = dir(rawPath);
    DBSize = length(DBFolder);

    for i = 3:DBSize
        class_name = DBFolder(i).name;
        classPath = fullfile(rawPath, class_name);
        
        if isfolder(classPath)
            SFolder = dir(fullfile(classPath, '*.wav'));
            
            preprocessedClassPath = fullfile(preprocessedPath, class_name);
            if ~isfolder(preprocessedClassPath)
                mkdir(preprocessedClassPath);
            end
            
            fprintf('Normalizing files for class: %s\n', class_name);
            
            for j = 1:length(SFolder)
                filename = SFolder(j).name;
                filePath = fullfile(classPath, filename);
                
                try
                    [y, Fs] = audioread(filePath, 'native');
                    y = double(y); % Convert to double for processing

                    % Normalization Logic
                    y_normalized = y / max(abs(y));

                    outputFilePath = fullfile(preprocessedClassPath, filename);
                    audiowrite(outputFilePath, y_normalized, Fs);

                catch ME
                    fprintf('Warning: Could not normalize file %s due to error: %s\n', filePath, ME.message);
                end
            end
        end
    end
    fprintf('Normalization complete. Files saved to %s\n', preprocessedPath);
end