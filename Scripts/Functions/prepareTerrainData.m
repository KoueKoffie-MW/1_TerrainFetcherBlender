function [terrain, Elev] = prepareTerrainData(track, config)
%prepareTerrainData Downloads DEM data and creates an upsampled terrain grid.
%
%   INPUTS:
%       track  - Structure with track boundary data.
%       config - Structure with configuration parameters.
%
%   OUTPUTS:
%       terrain - Structure containing the terrain grid (lat, lon, alt).

    arguments
        track struct
        config (1,1) TFBConfig
    end

% Define the latitude and longitude bounds for the area of interest
latMin_track = min([track.lat_L track.lat_R]);
latMax_track = max([track.lat_L track.lat_R]);
lonMin_track = min([track.lon_L track.lon_R]);
lonMax_track = max([track.lon_L track.lon_R]);

% Add a buffer zone around the track
BufferZone = [(latMax_track - latMin_track), (lonMax_track - lonMin_track)] * config.BufferZoneSize;
latLims = [latMin_track - BufferZone(1), latMax_track + BufferZone(1)];
lonLims = [lonMin_track - BufferZone(2), lonMax_track + BufferZone(2)];

% Download elevation data for the specified region
% Note: getSRTM caches data, so moving to the output folder can prevent re-downloads.
currentDir = pwd;
cd(config.outputFolder);
Elev = getSRTM([floor(latLims(1)), ceil(latLims(2)), floor(lonLims(1)), ceil(lonLims(2))]);
cd(currentDir);

% Plot raw elevation tile (with Holes fixed)
if config.Plots_Intermediate == 1
plotElevTile(Elev);
end


% Create the common grid for upsampling
u = symunit;
if config.Resolution_Flag == 1
    gCoord_Lat = config.Desired_res_Lat_ArcSec * u.arcsec;
    Desired_res_Lat = double(mixedUnits(gCoord_Lat, u.degree));
    gCoord_Lon = config.Desired_res_Lon_ArcSec * u.arcsec;
    Desired_res_Lon = double(mixedUnits(gCoord_Lon, u.degree));
    
    numPoints_Lon = length(lonLims(1):Desired_res_Lon:lonLims(2));
    numPoints_Lat = length(latLims(1):Desired_res_Lat:latLims(2));
else
    numPoints_Lon = config.numPoints_Lon;
    numPoints_Lat = config.numPoints_Lat;
end

terrain.commonLon = linspace(lonLims(1), lonLims(2), numPoints_Lon);
terrain.commonLat = linspace(latLims(1), latLims(2), numPoints_Lat);
[terrain.commonLonGrid, terrain.commonLatGrid] = meshgrid(terrain.commonLon, terrain.commonLat);

% Upsample DEM data to the common grid using configured interpolation method
disp(['Upsampling terrain data using ', config.upsampleMethod, ' interpolation...']);
[X, Y] = meshgrid(Elev.lon, Elev.lat);
terrain.CommonAltGrid = interp2(X, Y, double(Elev.z), terrain.commonLonGrid, terrain.commonLatGrid, config.upsampleMethod);

% Apply 2D smoothing to the upsampled grid if configured
if config.smoothingWindow > 1
    fprintf('Applying 2D smoothing overlay (window: %d)...', config.smoothingWindow);
    terrain.CommonAltGrid = smoothdata2(terrain.CommonAltGrid, 'gaussian', config.smoothingWindow);
    disp(' Done.');
end

% Report final resolution
Lat_resolution_ArcSec = double(mixedUnits(mean(diff(terrain.commonLat))*u.degree, u.arcsec));
Lon_resolution_ArcSec = double(mixedUnits(mean(diff(terrain.commonLon))*u.degree, u.arcsec));
fprintf('Final terrain resolution: Lat ~%.2f arcsec, Lon ~%.2f arcsec.\n', Lat_resolution_ArcSec, Lon_resolution_ArcSec);

% Plot the upsampled terrain for visual verification
if config.Plots_Intermediate == 1
    figure('Name', 'Terrain Preview (Upsampled)', 'NumberTitle', 'off', 'Color', 'w');
    hold on; grid on; view(3);
    
    % Convert to local ENU for better visualization (temporary for plot)
    [xGrid, yGrid, zGrid] = latlon2local(terrain.commonLatGrid, terrain.commonLonGrid, terrain.CommonAltGrid, ...
        [mean(terrain.commonLat), mean(terrain.commonLon), mean(terrain.CommonAltGrid, 'all')]);
    
    axis equal
    % Plot Terrain
    t_surf = surf(xGrid, yGrid, zGrid, ...
        'FaceColor', [0.3 0.5 0.3], 'EdgeColor', 'none', 'FaceAlpha', 1, 'DisplayName', 'Terrain');
    material(t_surf, 'dull');
    camlight left;
    camlight right;
    lighting gouraud;
    
    title('Upsampled Terrain Preview');
    xlabel('East (m)'); ylabel('North (m)'); zlabel('Elevation (m)');
    hold off;
end

end
