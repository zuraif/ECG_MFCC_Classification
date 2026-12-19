% Corrected extractFeatures.m - Extracts MFCC features from preprocessed files and saves to separate CSV files

function extractFeatures(preprocessedPath, featuresPath)
    
    if ~isfolder(featuresPath)
        mkdir(featuresPath);
    end
    DBFolder = dir(preprocessedPath);
    
    % Loop through each subfolder (each class)
    for i = 3:length(DBFolder)
        class_name = DBFolder(i).name;
        classPath = fullfile(preprocessedPath, class_name);
        
        if isfolder(classPath)
            SFolder = dir(fullfile(classPath, '*.wav'));
            
            % --- CRITICAL FIX: Re-initialize tables for each class ---
            FeaturesX = table();
            lablesY = table();

            for j = 1:length(SFolder)
                filename = SFolder(j).name;
                filePath = fullfile(classPath, filename);
                
                try
                    [y, Fs] = audioread(filePath, 'native');
                    y = double(y);
                    
                    % Call the MFCC feature extraction function
                    current_features = extractMfccFeat(y, Fs);
                    
                    if ~isempty(current_features)
                        tempFeaturesTable = array2table(current_features);
                        tempLabelsTable = cell2table({class_name}, 'VariableNames', {'Label'});
                        
                        if isempty(FeaturesX)
                            FeaturesX = tempFeaturesTable;
                            lablesY = tempLabelsTable;
                        else
                            [~, current_cols] = size(tempFeaturesTable);
                            [~, existing_cols] = size(FeaturesX);
                            
                            if current_cols > existing_cols
                                pad_size = current_cols - existing_cols;
                                FeaturesX = [FeaturesX, array2table(zeros(height(FeaturesX), pad_size))];
                            elseif current_cols < existing_cols
                                pad_size = existing_cols - current_cols;
                                tempFeaturesTable = [tempFeaturesTable, array2table(zeros(1, pad_size))];
                            end
                            
                            FeaturesX = [FeaturesX; tempFeaturesTable];
                            lablesY = [lablesY; tempLabelsTable];
                        end
                    end
                catch ME
                    fprintf('Warning: Could not process file %s due to error: %s\n', filename, ME.message);
                end
            end
            
            % --- CRITICAL FIX: Save the data inside the loop ---
            TrainingData = [FeaturesX, lablesY];
            if ~isempty(TrainingData)
                outputFileName = fullfile(featuresPath, sprintf('%s_MFCC_Features.csv', class_name));
                writetable(TrainingData, outputFileName);
                disp(['MFCC features extracted and saved to ' outputFileName]);
            else
                disp(['No features were extracted for class ' class_name]);
            end
        end
    end
end