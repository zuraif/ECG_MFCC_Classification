function d = deltas(X)
% Simplified implementation of the deltas function for compatibility with R2023b.
% It calculates the difference between adjacent frames.

    % Get the size of the input feature matrix
    [numFrames, numFeatures] = size(X);

    % Initialize the output delta matrix
    d = zeros(numFrames, numFeatures);

    % Loop through each frame to calculate the delta
    for i = 2:numFrames
        d(i, :) = X(i, :) - X(i-1, :);
    end

    % Handle the first frame by setting its delta to be equal to the second frame
    if numFrames > 1
        d(1, :) = d(2, :);
    end
end