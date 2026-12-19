% main.m - Main program for Heart Sound Classification project
clc;
clear all;

% Resolve project root relative to this script
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(scriptDir));
rawPath = fullfile(projectRoot, 'data', 'raw');
normalizedPath = fullfile(projectRoot, 'data', 'normalized');
featuresPath = fullfile(projectRoot, 'features');

while true
    fprintf('\nSelect an option:\n');
    fprintf('1) Normalize Audio Files\n');
    fprintf('2) Extract Features\n');
    fprintf('3) Exit\n');
    
    choice = input('Enter your choice: ');      
    
    switch choice
        case 1
            normalizeAudio(rawPath, normalizedPath);
        case 2
            extractFeatures(normalizedPath, featuresPath);
        case 3
            fprintf('Exiting program.\n');
            return;
        otherwise
            fprintf('Invalid choice. Please try again.\n');
    end
end