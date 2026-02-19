function [varargout] = getSRTM(limits)
%GETSRTM Downloads and merges SRTM tiles. 
%   Matches 'readhgt' output format exactly.
%
%   Usage: 
%      X = getSRTM(limits)              -> Returns struct X with .lat, .lon, .z
%      [lon, lat, Z] = getSRTM(limits)  -> Returns separate variables
%
%   Inputs:
%       limits - [minLat, maxLat, minLon, maxLon] (e.g. [47 48 10 11])
%                Upper bounds are exclusive for tile selection.

    % --- 1. Load Index File (Robust Search) ---
    indexFilename = 'readhgt_srtm_index.txt';
    indexFile = '';
    
    % 1. Check Current Directory
    if isfile(fullfile(pwd, indexFilename))
        indexFile = fullfile(pwd, indexFilename);
    % 2. Check MATLAB Path
    elseif ~isempty(which(indexFilename))
        indexFile = which(indexFilename);
    % 3. Check folder containing this m-file
    else
        funcPath = fileparts(mfilename('fullpath'));
        if isfile(fullfile(funcPath, indexFilename))
            indexFile = fullfile(funcPath, indexFilename);
        % 4. Check one level up from m-file (e.g. if inside Scripts/)
        elseif isfile(fullfile(funcPath, '..', indexFilename))
             indexFile = fullfile(funcPath, '..', indexFilename);
        end
    end

    if isempty(indexFile)
        error('Index file "%s" not found. Please ensure it is in the path or the current folder.', indexFilename);
    end
    
    fid = fopen(indexFile, 'r');
    rawIndex = textscan(fid, '%s'); 
    fclose(fid);
    fileList = string(rawIndex{1}); 

    baseUrl = 'https://srtm.kurviger.de'; 
    
    % --- 2. Plan Grid ---
    % Use epsilon to exclude exact upper bound (e.g. 48.0 should not fetch N48)
    epsilon = 1e-5;
    
    % Tiles are identified by their lower-left corner.
    % Rows: North to South for processing (Descending)
    reqLats = floor(limits(2)-epsilon):-1:floor(limits(1)); 
    % Cols: West to East (Ascending)
    reqLons = floor(limits(3)):floor(limits(4)-epsilon);    
    
    numRows = length(reqLats);
    numCols = length(reqLons);
    
    if numRows == 0 || numCols == 0
        error('Invalid limits or area too small.');
    end

    % Check resolution availability for ALL requested tiles first
    useSRTM1 = false; 
    
    % Use a struct array to store plan
    tilePlan = repmat(struct('url', "", 'isSRTM1', false, 'exists', false), numRows, numCols);
    
    fprintf('Checking availability for %d tiles...\n', numRows*numCols);

    for i = 1:numRows
        for j = 1:numCols
            latVal = reqLats(i);
            lonVal = reqLons(j);
            
            % Name format
            if latVal >= 0, latStr = sprintf('N%02d', latVal); else, latStr = sprintf('S%02d', abs(latVal)); end
            if lonVal >= 0, lonStr = sprintf('E%03d', lonVal); else, lonStr = sprintf('W%03d', abs(lonVal)); end
            baseName = sprintf('%s%s.hgt', latStr, lonStr);
            zipName  = [baseName, '.zip'];
            
            % Search Index
            hits = fileList(endsWith(fileList, zipName, 'IgnoreCase', true));
            
            if ~isempty(hits)
                tilePlan(i,j).exists = true;
                % Prefer SRTM1
                srtm1Hit = hits(contains(hits, '/SRTM1/'));
                if ~isempty(srtm1Hit)
                    tilePlan(i,j).url = srtm1Hit(1);
                    tilePlan(i,j).isSRTM1 = true;
                    useSRTM1 = true; 
                else
                    tilePlan(i,j).url = hits(1);
                end
            end
        end
    end

    % --- 3. Set Global Resolution ---
    if useSRTM1
        fprintf('High resolution (SRTM1) detected. Output will be 1 arc-second.\n');
        tileSize = 3601;
    else
        fprintf('Only standard resolution (SRTM3) found. Output will be 3 arc-seconds.\n');
        tileSize = 1201;
    end
    
    overlap = 1;
    effSize = tileSize - overlap;
    
    totalH = length(reqLats) * effSize + overlap;
    totalW = length(reqLons) * effSize + overlap;
    
    % Use DOUBLE precision
    Z = zeros(totalH, totalW, 'double'); 
    
    % --- 4. Download and Fill ---
    % We fill Z North-to-South (Top-Down) initially because it matches tile layout
    currRow = 1;
    for i = 1:numRows
        latVal = reqLats(i);
        currCol = 1;
        
        for j = 1:numCols
            lonVal = reqLons(j);
            
            % Reconstruct filename
            if latVal >= 0, latStr = sprintf('N%02d', latVal); else, latStr = sprintf('S%02d', abs(latVal)); end
            if lonVal >= 0, lonStr = sprintf('E%03d', lonVal); else, lonStr = sprintf('W%03d', abs(lonVal)); end
            baseName = sprintf('%s%s.hgt', latStr, lonStr);
            zipName = [baseName, '.zip'];
            
            thisTile = tilePlan(i,j);
            tileData = zeros(tileSize, tileSize, 'double'); 
            
            if thisTile.exists
                if ~isfile(baseName) && ~isfile(zipName)
                    relPath = char(thisTile.url);
                    if relPath(1) == '/', relPath = relPath(2:end); end
                    fullUrl = sprintf('%s/%s', baseUrl, relPath);
                    
                    fprintf('Downloading %s... ', zipName);
                    try
                        websave(zipName, fullUrl, weboptions('Timeout', 15));
                        fprintf('Done.\n');
                    catch
                        fprintf('Failed.\n');
                    end
                end
                
                if isfile(zipName)
                    unzip(zipName);
                    delete(zipName);
                end
                
                if isfile(baseName)
                    fid = fopen(baseName, 'rb', 'ieee-be');
                    raw = fread(fid, inf, 'int16=>double');
                    fclose(fid);
                    
                    raw(raw == -32768) = NaN;
                    
                    nPix = numel(raw);
                    srcDim = sqrt(nPix);
                    
                    if srcDim == floor(srcDim) 
                        rawMat = (reshape(raw, [srcDim, srcDim]))';
                        
                        if any(isnan(rawMat(:)))
                            rawMat = fillmissing(rawMat, 'nearest', 1);
                            rawMat = fillmissing(rawMat, 'nearest', 2);
                        end
                        
                        if srcDim == tileSize
                            tileData = rawMat;
                        elseif srcDim == 1201 && tileSize == 3601
                            [X, Y] = meshgrid(linspace(1,1201,1201), linspace(1,1201,1201));
                            [Xq, Yq] = meshgrid(linspace(1,1201,3601), linspace(1,1201,3601));
                            tileData = interp2(X, Y, rawMat, Xq, Yq, 'linear');
                        elseif srcDim == 3601 && tileSize == 1201
                            tileData = rawMat(1:3:end, 1:3:end);
                        end
                    end
                end
            end
            
            rEnd = currRow + tileSize - 1;
            cEnd = currCol + tileSize - 1;
            Z(currRow:rEnd, currCol:cEnd) = tileData;
            
            currCol = currCol + effSize;
        end
        currRow = currRow + effSize;
    end

    % --- 5. Final Formatting ---
    % Z should be flipped to match Ascending Latitude (South-Up)
    Z = flipud(Z);
    
    % Create lat/lon vectors
    minLatGrid = min(reqLats);
    maxLatGrid = max(reqLats) + 1;
    latVec = linspace(minLatGrid, maxLatGrid, totalH);
    latVec = latVec(:); % Column vector
    
    minLonGrid = min(reqLons);
    maxLonGrid = max(reqLons) + 1;
    lonVec = linspace(minLonGrid, maxLonGrid, totalW);
    % lonVec stays Row vector
    
    % Handle Output Arguments to match readhgt
    if nargout <= 1
        % Return Structure
        X.lat = latVec;
        X.lon = lonVec;
        X.z = Z;
        varargout{1} = X;
    else
        % Return separate variables
        varargout{1} = lonVec;
        varargout{2} = latVec;
        varargout{3} = Z;
    end
end