function config = getTFBConfig()
%GETTFBCONFIG Creates the central configuration structure for TFB.
%   This function stores all settings so they can easily be reused in
%   other sub-modules or functions.

% --- Track and Files ---
config.circuit_flag = 1;            % 1 for a closed circuit, 0 for point-to-point
config.LeftBoundryKML = 'ThunderHill-inner.kml';
config.RightBoundryKML = 'ThunderHill-outer.kml';
config.outputFolder = 'Output';
config.simulinkModel = 'Preview_Modular.slx';

% Automatic derivation of the output name (removes '-inner.kml')
config.outputName = strrep(config.LeftBoundryKML, '-inner.kml', '');

% --- Graphics and Output Settings ---
config.Plots_Intermediate = 1;      % 1 (On) / 0 (Off) for diagnostic plots
config.Plots_End = 1;               % 1 (On) / 0 (Off) for final 3D plots

% --- Processing Parameters ---
config.overwriteAlt = 0;            % 0: Use KML altitude, 1: Force DEM data
config.BufferZoneSize = 0.15;       % Percentage buffer around the track for terrain
config.blendOffsetDist = 0.000125*2;% Blending distance in degrees (Lat/Lon)
config.Desired_res_Track = 1;       % Desired track point resolution in meters

% --- Terrain Grid Resolution ---
config.Resolution_Flag = 0;         % 1: Use ArcSec resolution, 0: Use numPoints
config.Desired_res_Lat_ArcSec = 1/30;  % Latitude resolution (1 = ~30m)
config.Desired_res_Lon_ArcSec = 1/30;  % Longitude resolution (1 = ~30m)

% Fallback values (if Resolution_Flag = 0)
config.numPoints_Lat = 400;
config.numPoints_Lon = 400;
end