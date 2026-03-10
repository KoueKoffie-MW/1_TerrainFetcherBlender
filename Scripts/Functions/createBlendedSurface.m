function [combined, track] = createBlendedSurface(track, terrain, config)
%createBlendedSurface Combines the track and terrain elevation data.
% It either drapes the track on the DEM or blends the track's KML
% elevation with the DEM using a distance-based weight.
%
%   INPUTS:
%       track   - Structure with track data.
%       terrain - Structure with terrain grid data.
%       config  - Structure with configuration parameters.
%
%   OUTPUTS:
%       combined - Structure with the final combined surface data.
%       track    - Updated track structure with resampled points and elevation.

    arguments
        track struct
        terrain struct
        config (1,1) TFBConfig
    end

% Resample track boundaries to have the same number of points
interpolation_method = 'linear';
numPoints = config.numPoints_track;

% Resample Left Boundary
Dis_L = linspace(track.distance_L(1), track.distance_L(end), numPoints);
track.lon_L_resampled = interp1(track.distance_L, track.lon_L, Dis_L, interpolation_method);
track.lat_L_resampled = interp1(track.distance_L, track.lat_L, Dis_L, interpolation_method);
track.alt_L_resampled = interp1(track.distance_L, track.alt_L, Dis_L, interpolation_method);

% Resample Right Boundary
Dis_R = linspace(track.distance_R(1), track.distance_R(end), numPoints);
track.lon_R_resampled = interp1(track.distance_R, track.lon_R, Dis_R, interpolation_method);
track.lat_R_resampled = interp1(track.distance_R, track.lat_R, Dis_R, interpolation_method);
track.alt_R_resampled = interp1(track.distance_R, track.alt_R, Dis_R, interpolation_method);

% Create a surface fit of the terrain for elevation sampling
[xData, yData, zData] = prepareSurfaceData(terrain.commonLonGrid, terrain.commonLatGrid, terrain.CommonAltGrid);
terrain.fitResult = fit([xData, yData], zData, 'linearinterp', 'Normalize', 'on');

if track.AltitudeFlag == 0
    % CASE 1: No altitude in KML. Drape track over the terrain DEM.
    disp('Draping track boundaries onto terrain DEM...');
    track.alt_L_resampled = terrain.fitResult(track.lon_L_resampled, track.lat_L_resampled);
    track.alt_R_resampled = terrain.fitResult(track.lon_R_resampled, track.lat_R_resampled);
    
    % The final surface is simply the upsampled terrain
    combined.AltGrid = terrain.CommonAltGrid;
    
else
    % CASE 2: Altitude data exists in KML. Blend it with the terrain.
    disp('Blending KML track elevation with terrain DEM...');
    
    % Create a surface representing the road
    [~, t] = meshgrid(linspace(0, 1, numPoints), [0, 1]);
    track.roadLatGrid = (1 - t) .* track.lat_L_resampled + t .* track.lat_R_resampled;
    track.roadLonGrid = (1 - t) .* track.lon_L_resampled + t .* track.lon_R_resampled;
    track.roadAltGrid = (1 - t) .* track.alt_L_resampled + t .* track.alt_R_resampled;
    
    % Interpolate the road surface onto the common terrain grid
    roadInterp = scatteredInterpolant(track.roadLonGrid(:), track.roadLatGrid(:), track.roadAltGrid(:), 'linear', 'linear');
    roadAltOnTerrainGrid = roadInterp(terrain.commonLonGrid, terrain.commonLatGrid);
    
    %Visualize the Road altitude on the terrain grid
    if config.Plots_Intermediate
        figure
        surf(roadAltOnTerrainGrid, 'EdgeColor', 'none') 
        colorbar;
        view(3);
        xlabel('Longitude');
        ylabel('Latitude');
        zlabel('Elevation');
        title('Road altitude on the terrain grid');
        view(2)
    end
    
    
    % Define the road polygon without NaN for inpolygon
    roadLon = [flip(track.lon_L_resampled(:)); track.lon_R_resampled(:)];
    roadLat = [flip(track.lat_L_resampled(:)); track.lat_R_resampled(:)];
    
    % Mask the road directly on the terrain grid
    disp('Creating road mask using inpolygon...');
    inRoad = inpolygon(terrain.commonLonGrid, terrain.commonLatGrid, roadLon, roadLat);

    % --- Start of distance-based blending logic ---
    disp('Calculating distance map using bwdist for smooth blending...');
    
    % Compute Euclidean distance from the road mask and get the nearest road pixel index
    [~, nearestIdx] = bwdist(inRoad);
    
    % Use the nearest index to look up the geographic coordinate of the closest road boundary
    nearLon = terrain.commonLonGrid(nearestIdx);
    nearLat = terrain.commonLatGrid(nearestIdx);
    
    % Compute the true geometric distance in degrees (Pythagorean)
    distDegrees = sqrt((terrain.commonLonGrid - nearLon).^2 + (terrain.commonLatGrid - nearLat).^2);
    
    % Normalize into a weight from 0 to 1
    distanceMap = distDegrees / config.blendOffsetDist;
    
    % Clamp values to ensure weight is between 0 and 1
    distanceMap(distanceMap > 1) = 1;
    
    % Define the buffer zone as points outside the road but within blendOffsetDist
    inBuffer = (distanceMap > 0) & (distanceMap < 1);
    
    % --- Visualise the distance map if requested ---
    if config.Plots_Intermediate
        plotDistanceMap(terrain, distanceMap);
    end
    % --- End of distance-based blending logic ---

    % Start with the base terrain
    combined.AltGrid = terrain.CommonAltGrid;
    
    % Apply the weighted blend in the buffer zone:
    % weight = distanceMap. Blend is (1-weight)*road + weight*terrain
    combined.AltGrid(inBuffer) = (1 - (distanceMap(inBuffer))) .* roadAltOnTerrainGrid(inBuffer) + ...
                                distanceMap(inBuffer) .* terrain.CommonAltGrid(inBuffer);
                                 
    % Override with the exact road surface
    combined.AltGrid(inRoad) = roadAltOnTerrainGrid(inRoad);
    
    % Fill any NaNs that might have been created during gridding
    nanIndices = isnan(combined.AltGrid);
    if any(nanIndices(:))
       % Use nearest neighbor to fill gaps, filling horizontally then vertically
       combined.AltGrid = fillmissing(combined.AltGrid, 'nearest', 2);
       combined.AltGrid = fillmissing(combined.AltGrid, 'nearest', 1);
    end
end

% Create a final surface fit for the combined grid
[xData, yData, zData] = prepareSurfaceData(terrain.commonLonGrid, terrain.commonLatGrid, combined.AltGrid);
combined.fitResult = fit([xData, yData], zData, 'linearinterp', 'Normalize', 'on');
combined.commonLonGrid = terrain.commonLonGrid;
combined.commonLatGrid = terrain.commonLatGrid;
combined.origin_Lat = (max(terrain.commonLat) + min(terrain.commonLat)) / 2;
combined.origin_Lon = (max(terrain.commonLon) + min(terrain.commonLon)) / 2;

end
