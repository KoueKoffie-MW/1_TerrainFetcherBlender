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

    % -------------------------------------------------------------
    % 1) MASTER REFERENCE: Adaptive Curvature-Based Resampling (Inner Track)
    % -------------------------------------------------------------
    total_length_L = track.distance_L(end);
    
    % Step 1A: Sample track at an ultra-fine resolution to profile curvature
    fine_step = min(0.2, config.Desired_res_Track / 5);
    num_fine_points = ceil(total_length_L / fine_step);
    s_fine = linspace(0, total_length_L, num_fine_points);
    
    lon_fine = interp1(track.distance_L, track.lon_L, s_fine, 'spline');
    lat_fine = interp1(track.distance_L, track.lat_L, s_fine, 'spline');
    
    % Calculate geometric gradients (approx)
    % Convert to meters approx for curvature calculation
    lat_m_per_deg = 111132;
    lon_m_per_deg = 111132 * cosd(mean(lat_fine));
    
    x_fine = lon_fine * lon_m_per_deg;
    y_fine = lat_fine * lat_m_per_deg;
    
    dx_fine = gradient(x_fine, fine_step);
    dy_fine = gradient(y_fine, fine_step);
    
    ddx_fine = gradient(dx_fine, fine_step);
    ddy_fine = gradient(dy_fine, fine_step);
    
    % Curvature kappa = |dx*ddy - dy*ddx| / (dx^2 + dy^2)^(3/2)
    curvature = abs(dx_fine .* ddy_fine - dy_fine .* ddx_fine) ./ max((dx_fine.^2 + dy_fine.^2).^(3/2), 1e-8);
    
    % Step 1B: Define target spacing based on curvature
    max_spacing = config.Desired_res_Track;       % e.g. 1m on straights
    min_spacing = 0.05;                           % e.g. 5cm on hairpins
    max_turn_angle_rad = deg2rad(1.0);            % Max 1.0 degree turn per point (aggressive cornering density)
    
    % target_spacing = turning_angle / curvature
    target_spacing = max_turn_angle_rad ./ max(curvature, 1e-8);
    
    % Clamp and moderately smooth spacing transitions (e.g. over 5 meters, to allow sharp density spikes)
    target_spacing = max(min(target_spacing, max_spacing), min_spacing);
    target_spacing = smoothdata(target_spacing, 'movmean', ceil(5 / fine_step));
    
    % Step 1C: Cumulative Density Function (CDF) Integration
    density = 1 ./ target_spacing;
    cdf = cumtrapz(s_fine, density);
    
    % Total points required
    total_points = round(cdf(end));
    
    % Enforce circuit flag multiple of 3 (for RRHD generation downstream)
    if config.circuit_flag == 1 && mod(total_points, 3) ~= 0
        total_points = total_points + (3 - mod(total_points, 3));
        disp(['   -> Curvature CDF requested ~', num2str(round(cdf(end))), ' points. Snapped to ', num2str(total_points), ' (multiple of 3).']);
    else
        disp(['   -> Curvature CDF generated ', num2str(total_points), ' adaptive track points.']);
    end
    
    % Normalize CDF to exact index range
    cdf_normalized = (cdf / cdf(end)) * (total_points - 1);
    
    % Inverse lookup: map the desired integer indices back to exact physical distances 's'
    [cdf_uniq, idx_uniq] = unique(cdf_normalized);
    s_uniq = s_fine(idx_uniq);
    target_indices = 0:(total_points - 1);
    
    % The adaptive distance vector! Dense in corners, sparse on straights.
    Dis_L = interp1(cdf_uniq, s_uniq, target_indices, 'linear', 'extrap');
    numPoints_L = length(Dis_L);

    % Interpolate the inner track to the new resolution
    track.lon_L_resampled = interp1(track.distance_L, track.lon_L, Dis_L, interpolation_method);
    track.lat_L_resampled = interp1(track.distance_L, track.lat_L, Dis_L, interpolation_method);
    if isfield(track, 'alt_L') && ~isempty(track.alt_L)
        track.alt_L_resampled = interp1(track.distance_L, track.alt_L, Dis_L, interpolation_method);
    else
        track.alt_L_resampled = zeros(size(track.lon_L_resampled)); % Placeholder if no altitude
    end
    
    % We define numPoints based on the inner master
    numPoints = length(track.lon_L_resampled);

    % -----------------------------------------------------------------
    % 2) PERPENDICULAR PROJECTION: Resample OUTER Track (Right) from L
    % -----------------------------------------------------------------
    % Calculate the gradients of the new Inner track to find its exact normal vectors
    dx_c = gradient(track.lon_L_resampled);
    dy_c = gradient(track.lat_L_resampled);
    dL_c = sqrt(dx_c.^2 + dy_c.^2);

    % Use the ported optimal racing line script to cast normal vectors 
    % from the Inner master track across the raw Outer geometry.
    % We use an extremely large geometric search span (0.005 degrees ~ 500m)
    % to guarantee it crosses the track width regardless of scale.
    [track.lon_R_resampled, track.lat_R_resampled] = resamplePerpendicularBounds( ...
        track.lon_L_resampled, track.lat_L_resampled, ...
        track.lon_R, track.lat_R, ...
        dx_c, dy_c, dL_c, 0.005);
        
    % Re-map the altitude of the new outer track points based on the original raw data
    if isfield(track, 'alt_R') && ~isempty(track.alt_R)
        % Interpolate altitude at exactly the perpendicular intersection coordinates
        alt_interpolant = scatteredInterpolant(track.lon_R(:), track.lat_R(:), track.alt_R(:), 'linear', 'nearest');
        track.alt_R_resampled = alt_interpolant(track.lon_R_resampled(:), track.lat_R_resampled(:))';
    else
        track.alt_R_resampled = zeros(size(track.lon_R_resampled)); % Placeholder if no altitude
    end

% Create a surface fit of the terrain for elevation sampling
[xData, yData, zData] = prepareSurfaceData(terrain.commonLonGrid, terrain.commonLatGrid, terrain.CommonAltGrid);
terrain.fitResult = fit([xData, yData], zData, 'linearinterp', 'Normalize', 'on');

if track.AltitudeFlag == 0
    % CASE 1: No altitude in KML. Drape track over the terrain DEM.
    disp('Draping track boundaries onto terrain DEM...');
    % -----------------------------------------------------------------
    % Optional: Update Z coordinate utilizing DEM data 
    % -----------------------------------------------------------------
    % Define useDEM based on config or other logic if needed.
    % For this context, if AltitudeFlag is 0, we are draping, so useDEM should be true.
    useDEM = true; 
    if useDEM
        disp('   -> Sampling DEM for precise track altitude...');
        track.alt_L_resampled = terrain.fitResult(track.lon_L_resampled, track.lat_L_resampled);
        track.alt_R_resampled = terrain.fitResult(track.lon_R_resampled, track.lat_R_resampled);
    end
    % The final surface is simply the upsampled terrain
    combined.AltGrid = terrain.CommonAltGrid;
    
else
    % CASE 2: Altitude data exists in KML. Blend it with the terrain.
    disp('Blending KML track elevation with terrain DEM...');
    
    % Calculate resolution for extrapolation distance
    resLat = mean(abs(diff(terrain.commonLat)));
    resLon = mean(abs(diff(terrain.commonLon)));
    d_extrap = 3 * sqrt(resLat^2 + resLon^2); % 3x diagonal resolution

    % Calculate transverse vectors and extrapolate boundaries
    lon_diff = track.lon_R_resampled - track.lon_L_resampled;
    lat_diff = track.lat_R_resampled - track.lat_L_resampled;
    alt_diff = track.alt_R_resampled - track.alt_L_resampled;
    
    % Current geometric distance between L and R (in degrees, approximate for scaling)
    L_geo = sqrt(lon_diff.^2 + lat_diff.^2);
    
    % Extrapolation factor (prevent division by zero just in case)
    L_geo(L_geo == 0) = eps;
    f = d_extrap ./ L_geo;
    
    % New Buffer Boundaries (InnerB and OuterB)
    lon_LB = track.lon_L_resampled - f .* lon_diff;
    lat_LB = track.lat_L_resampled - f .* lat_diff;
    alt_LB = track.alt_L_resampled - f .* alt_diff;
    
    lon_RB = track.lon_R_resampled + f .* lon_diff;
    lat_RB = track.lat_R_resampled + f .* lat_diff;
    alt_RB = track.alt_R_resampled + f .* alt_diff;

    % OuterE Extrapolation
    f_E = (d_extrap + config.blendOffsetDist) ./ L_geo;
    lon_RE = track.lon_R_resampled + f_E .* lon_diff;
    lat_RE = track.lat_R_resampled + f_E .* lat_diff;
    alt_RE = track.alt_R_resampled + f_E .* alt_diff;

    % InnerE Extrapolation
    lon_LE = track.lon_L_resampled - f_E .* lon_diff;
    lat_LE = track.lat_L_resampled - f_E .* lat_diff;
    alt_LE = track.alt_L_resampled - f_E .* alt_diff;

    % Fix self-intersections for Plateau boundaries (Global Sweep)
    [lon_LB, lat_LB, alt_LB] = fixSelfIntersectionsGlobal(lon_LB, lat_LB, alt_LB);
    [lon_RB, lat_RB, alt_RB] = fixSelfIntersectionsGlobal(lon_RB, lat_RB, alt_RB);

    % --- LAYER 1 SNAP: Plateau Bounds (B) vs Physical Track ---
    trackLon = [flip(track.lon_L_resampled(:)); track.lon_R_resampled(:)];
    trackLat = [flip(track.lat_L_resampled(:)); track.lat_R_resampled(:)];
    
    inTrack_LB = inpolygon(lon_LB, lat_LB, trackLon, trackLat);
    lon_LB(inTrack_LB) = track.lon_L_resampled(inTrack_LB);
    lat_LB(inTrack_LB) = track.lat_L_resampled(inTrack_LB);
    alt_LB(inTrack_LB) = track.alt_L_resampled(inTrack_LB);
    
    inTrack_RB = inpolygon(lon_RB, lat_RB, trackLon, trackLat);
    lon_RB(inTrack_RB) = track.lon_R_resampled(inTrack_RB);
    lat_RB(inTrack_RB) = track.lat_R_resampled(inTrack_RB);
    alt_RB(inTrack_RB) = track.alt_R_resampled(inTrack_RB);
    % -------------------------------------------------------------

    % Fix self-intersections for Extrapolated boundaries (Global Sweep)
    [lon_LE, lat_LE, alt_LE] = fixSelfIntersectionsGlobal(lon_LE, lat_LE, alt_LE);
    [lon_RE, lat_RE, alt_RE] = fixSelfIntersectionsGlobal(lon_RE, lat_RE, alt_RE);

    % --- LAYER 2 SNAP: Extrapolated Bounds (E) vs Plateau Bounds (B) ---
    plateauLon = [flip(lon_LB(:)); lon_RB(:)];
    plateauLat = [flip(lat_LB(:)); lat_RB(:)];
    
    inPlateau_LE = inpolygon(lon_LE, lat_LE, plateauLon, plateauLat);
    lon_LE(inPlateau_LE) = lon_LB(inPlateau_LE);
    lat_LE(inPlateau_LE) = lat_LB(inPlateau_LE);
    alt_LE(inPlateau_LE) = alt_LB(inPlateau_LE);
    
    inPlateau_RE = inpolygon(lon_RE, lat_RE, plateauLon, plateauLat);
    lon_RE(inPlateau_RE) = lon_RB(inPlateau_RE);
    lat_RE(inPlateau_RE) = lat_RB(inPlateau_RE);
    alt_RE(inPlateau_RE) = alt_RB(inPlateau_RE);
    % -------------------------------------------------------------------

    % Apply 1D Smoothing to the Extrapolated Boundary Altitudes
    % Smooth over ~10% of the track length to ensure very gradual transitions
    smoothWindow = max(5, round(numPoints * 0.1));
    alt_LE_smooth = smoothdata(alt_LE, 'movmean', smoothWindow);
    alt_RE_smooth = smoothdata(alt_RE, 'movmean', smoothWindow);

    % Create a surface representing the road using all four boundaries
    % We stack them to create an explicit 4xN grid for the interpolant
    track.roadLatGrid = [lat_LE(:), lat_LB(:), lat_RB(:), lat_RE(:)]';
    track.roadLonGrid = [lon_LE(:), lon_LB(:), lon_RB(:), lon_RE(:)]';
    track.roadAltGrid = [alt_LE_smooth(:), alt_LB(:), alt_RB(:), alt_RE_smooth(:)]';
    
    % Interpolate the road surface onto the common terrain grid
    roadInterp = scatteredInterpolant(track.roadLonGrid(:), track.roadLatGrid(:), track.roadAltGrid(:), 'linear', 'linear');
    roadAltOnTerrainGrid = roadInterp(terrain.commonLonGrid, terrain.commonLatGrid);
    
    if config.Plots_Intermediate
        % --- 2D Boundary Spline Debug Figure ---
        figure; hold on; axis equal;
        % Inner Track (Light Blue)
        plot(track.lon_L_resampled, track.lat_L_resampled, 'Color', [0.5, 0.8, 1], 'LineWidth', 1, 'DisplayName', 'Inner Track');
        % Outer Track (Light Red)
        plot(track.lon_R_resampled, track.lat_R_resampled, 'Color', [1, 0.5, 0.5], 'LineWidth', 1, 'DisplayName', 'Outer Track');
        % Inner Plateau Boundary (Solid Blue)
        plot(lon_LB, lat_LB, 'b-', 'LineWidth', 2, 'DisplayName', 'InnerB (Plateau)');
        % Outer Plateau Boundary (Solid Red)
        plot(lon_RB, lat_RB, 'r-', 'LineWidth', 2, 'DisplayName', 'OuterB (Plateau)');
        % Inner Extrapolated Boundary (Dashed Blue)
        plot(lon_LE, lat_LE, 'b--', 'LineWidth', 1.5, 'DisplayName', 'InnerE (Extrapolated)');
        % Outer Extrapolated Boundary (Dashed Red)
        plot(lon_RE, lat_RE, 'r--', 'LineWidth', 1.5, 'DisplayName', 'OuterE (Extrapolated)');
        
        % Plot Extrapolation Vectors (Green lines, every single point at high opacity to see density)
        for idx = 1:numPoints
            % Inner Left Extrapolation Vector
            plot([track.lon_L_resampled(idx), lon_LB(idx), lon_LE(idx)], ...
                 [track.lat_L_resampled(idx), lat_LB(idx), lat_LE(idx)], ...
                 'g-', 'LineWidth', 0.25, 'HandleVisibility', 'off', 'Color', [0 1 0 0.3]);
             
            % Outer Right Extrapolation Vector
            plot([track.lon_R_resampled(idx), lon_RB(idx), lon_RE(idx)], ...
                 [track.lat_R_resampled(idx), lat_RB(idx), lat_RE(idx)], ...
                 'g-', 'LineWidth', 0.25, 'HandleVisibility', 'off', 'Color', [0 1 0 0.3]);
        end
        
        % Overplot nodes as tiny black dots to make the true density instantly obvious
        plot(track.lon_L_resampled, track.lat_L_resampled, 'k.', 'MarkerSize', 2, 'HandleVisibility', 'off');
        plot(track.lon_R_resampled, track.lat_R_resampled, 'k.', 'MarkerSize', 2, 'HandleVisibility', 'off');

        % Add a single dummy line so the legend gets one entry for the vectors
        plot(NaN, NaN, 'g-', 'LineWidth', 1, 'DisplayName', 'Perpendicular Node Vectors');
        
        xlabel('Longitude'); ylabel('Latitude');
        title('2D Boundary Spline Debug w/ Extrapolation Vectors');
        legend('Location', 'bestoutside');
        grid on;
        % ---------------------------------------
        
        %Visualize the Road altitude on the terrain grid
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
    
    
    % Define the road polygon without NaN for inpolygon USING BUFFER BOUNDARIES
    roadLon = [flip(lon_LB(:)); lon_RB(:)];
    roadLat = [flip(lat_LB(:)); lat_RB(:)];
    
    % Mask the road directly on the terrain grid
    disp('Creating road mask using inpolygon...');
    inRoad = inpolygon(terrain.commonLonGrid, terrain.commonLatGrid, roadLon, roadLat);

    % --- Start of EXACT GEOMETRIC distance-based blending logic ---
    disp('Calculating exact geometric subpixel distance map for smooth blending...');
    
    % 1. Use bwdist purely as a fast, coarse filter to isolate grid pixels generally near the track
    % We only need to calculate exact geometry for pixels within roughly 1.5x the blendOffsetDist
    % Convert blendOffsetDist to an approximate pixel count for the threshold
    meanPixelSize = mean([mean(diff(terrain.commonLon)), mean(diff(terrain.commonLat))]);
    approxPixelThreshold = ceil((config.blendOffsetDist * 1.5) / meanPixelSize);
    
    [~, ~] = bwdist(inRoad); % Run to get the bwdist array
    % Actually we can just get the distances directly
    pixelDistMap = bwdist(inRoad);
    coarseBufferMask = (pixelDistMap > 0) & (pixelDistMap <= approxPixelThreshold);
    
    % Initialize the true geometric distance map with infinites (max distance)
    distDegrees = inf(size(inRoad));
    distDegrees(inRoad) = 0; % Inside the road is exactly 0
    
    % 2. Extract the exact grid coordinates for the isolated target tiles
    targetLon = terrain.commonLonGrid(coarseBufferMask);
    targetLat = terrain.commonLatGrid(coarseBufferMask);
    targetPoints = [targetLon, targetLat];
    
    % 3. Create a point cloud of the exact, infinite-resolution track boundaries
    % We use the raw, perfectly smooth 1-meter tracking vectors
    boundaryPoints = [roadLon, roadLat];
    
    % 4. Calculate exact subpixel Euclidean distance from each tile directly to the true track boundary
    % pdist2 with 'Smallest', 1 returns the minimum distance to the closest boundary point
    if ~isempty(targetPoints)
        exactDistances = pdist2(boundaryPoints, targetPoints, 'euclidean', 'Smallest', 1);
        
        % Map the exact distances back into the true distance grid
        distDegrees(coarseBufferMask) = exactDistances;
    end
    
    % Normalize into a weight from 0 to 1
    % weight = 0 means 100% road, weight = 1 means 100% terrain
    distanceMap = distDegrees / config.blendOffsetDist;
    
    % Clamp values to ensure weight is between 0 and 1
    distanceMap(distanceMap > 1) = 1;
    distanceMap(distanceMap < 0) = 0;
    
    % --- APPLY SMOOTHERSTEP EASE-IN / EASE-OUT ---
    % Ken Perlin's Smootherstep function: S(x) = 6x^5 - 15x^4 + 10x^3
    % The linear distance creates a sudden change in slope at 0 and 1, which causes creases/ripples
    % where the smooth transition zone hits the flat track and the irregular terrain.
    % Smootherstep mathematically guarantees a 1st & 2nd derivative of exactly 0 at both boundaries, 
    % ensuring the transition starts perfectly flush with the track, and ends perfectly flush with the terrain.
    distanceMap = 6 * (distanceMap.^5) - 15 * (distanceMap.^4) + 10 * (distanceMap.^3);
    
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
                                 
    % --- CRITICAL FIX: Flatten the core road surface *before* smoothing ---
    % If the inRoad section is still raw terrain during the 2D filter, the buffer 
    % pixels will smooth against deep holes/spikes underneath the track plateau!
    combined.AltGrid(inRoad) = roadAltOnTerrainGrid(inRoad);
    
    % --- FINAL TARGETED FILTER: Global Buffer Spatial Anomaly Squashing ---
    % Calculate spatial curvature (2nd derivative) of the entire grid
    curvatureGrid = abs(4 * del2(combined.AltGrid));
    
    % Identify tiles that are strictly inside the buffer transition AND have high curvature (cliffs/spikes)
    % A default threshold of 0.5 meters of curvature delta is used
    if isprop(config, 'boundaryCurvatureThreshold')
        thresh = config.boundaryCurvatureThreshold;
    else
        thresh = 0.5;
    end
    sharpAnomalyMask = inBuffer & (curvatureGrid > thresh);
    
    % Generate a strongly blurred grid just for these edge cases
    strongSmoothGrid = smoothdata2(combined.AltGrid, 'gaussian', max(15, config.smoothingWindow));
    
    % Surgically apply the strong blur *only* to the high-curvature anomalies
    combined.AltGrid(sharpAnomalyMask) = strongSmoothGrid(sharpAnomalyMask);
    
    % 3. Override with the exact road surface again to guarantee 100% rigid racing geometry
    %    (Just in case the filter mathematically overlapped the edge of the inRoad mask)
    combined.AltGrid(inRoad) = roadAltOnTerrainGrid(inRoad);
    
    disp(['   -> Targeted Buffer Filter smoothed ', num2str(sum(sharpAnomalyMask(:))), ' anomalous tiles.']);
    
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

function [lon_out, lat_out, alt_out] = fixSelfIntersectionsGlobal(lon_in, lat_in, alt_in)
% Helper function to clean up loops/self-intersections globally across the entire boundary
    lon_out = lon_in;
    lat_out = lat_in;
    alt_out = alt_in;
    numPts = length(lon_in);
    
    % Note: A full N^2 check is slow, but track boundary arrays are relatively small.
    % We skip immediate neighbors (they share a vertex and mathematically cannot cross in a 2D segment sense)
    % and we only check j > i+1 to avoid duplicate pairs.
    for i = 1:numPts-2
        x1 = lon_out(i); y1 = lat_out(i); z1 = alt_out(i);
        x2 = lon_out(i+1); y2 = lat_out(i+1); z2 = alt_out(i+1);
        
        for j = i+2 : numPts-1
            x3 = lon_out(j); y3 = lat_out(j); z3 = alt_out(j);
            x4 = lon_out(j+1); y4 = lat_out(j+1); z4 = alt_out(j+1);
            
            den = (x1-x2)*(y3-y4) - (y1-y2)*(x3-x4);
            if abs(den) > 1e-12
                t_int = ((x1-x3)*(y3-y4) - (y1-y3)*(x3-x4)) / den;
                u_int = ((x1-x3)*(y1-y2) - (y1-y3)*(x1-x2)) / den;
                
                if t_int >= 0 && t_int <= 1 && u_int >= 0 && u_int <= 1
                    % Intersection found between segment i and segment j.
                    px = x1 + t_int * (x2 - x1);
                    py = y1 + t_int * (y2 - y1);
                    
                    pz1 = z1 + t_int * (z2 - z1);
                    pz2 = z3 + u_int * (z4 - z3);
                    pz = (pz1 + pz2) / 2;
                    
                    % We replace all points between i and j with the intersection coordinate.
                    % This geometrically deletes the loop completely.
                    lon_out(i+1:j) = px;
                    lat_out(i+1:j) = py;
                    alt_out(i+1:j) = pz;
                    
                    % Update segment 1's end point to ensure consecutive overlap is caught correctly
                    x2 = px; y2 = py; z2 = pz;
                end
            end
        end
    end
end
