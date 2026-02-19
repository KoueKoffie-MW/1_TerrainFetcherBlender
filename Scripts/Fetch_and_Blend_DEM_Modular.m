%% Main Racetrack and Terrain Processing Script
% This script orchestrates the process of generating racetrack and terrain
% data from KML boundary files. It calls a series of modular functions to
% perform each step, from loading data to exporting final files.

clear; close all; clc;
tic;

%% 1. Configuration Settings
% =========================================================================
disp('Step 1: Initializing configuration...');
config.circuit_flag = 1; % 1 for a closed loop, 0 for point-to-point
config.LeftBoundryKML = 'ThunderHill-inner.kml';
config.RightBoundryKML = 'ThunderHill-outer.kml';
config.outputFolder = 'Output';
config.simulinkModel = 'Preview_Modular.slx';

% Plotting Flags
config.Plots_Intermediate = 1; % On(1)/Off(0) for intermediate diagnostic plots
config.Plots_End = 1; % On(1)/Off(0) for final 3D plots

% Processing Flags & Parameters
config.overwriteAlt = 0; % 0: Use KML altitude if available, 1: Force overwrite with DEM data
config.BufferZoneSize = 0.15; % Percentage buffer around track for terrain
config.blendOffsetDist = 0.000125*2; % Blending distance in degrees Lat/Lon
config.Desired_res_Track = 1; % Desired track point resolution in meters

% Terrain Grid Resolution (choose one method)
config.Resolution_Flag = 1; % 1: Use ArcSecond resolution, 0: Use numPoints
config.Desired_res_Lat_ArcSec = 0.2/2;
config.Desired_res_Lon_ArcSec = 0.2/2;
config.numPoints_Lat = 400; % Fallback if Resolution_Flag = 0
config.numPoints_Lon = 200; % Fallback if Resolution_Flag = 0

% Create output folder if it doesn't exist
if ~exist(config.outputFolder, 'dir')
    mkdir(config.outputFolder);
end

% Generate a base name for output files from the KML filename
delimiterPosition = strfind(config.LeftBoundryKML, '-');
if ~isempty(delimiterPosition)
    config.outputName = config.LeftBoundryKML(1:delimiterPosition(1) - 1);
else
    config.outputName = strtok(config.LeftBoundryKML, '.');
end
disp(['Processing track: ', config.outputName]);


%% 2. Load and Prepare Track Data
% =========================================================================
disp('Step 2: Loading and preparing track data...');
[track, config] = loadAndPrepareTrack(config);
if config.Plots_Intermediate
    plotTrackBoundaries(track, 'Initial KML Track Boundaries');
end


%% 3. Download and Prepare Terrain Data
% =========================================================================
disp('Step 3: Downloading and preparing terrain data...');
[terrain, Elev] = prepareTerrainData(track, config);
if config.Plots_Intermediate
    plotTerrain(terrain, 'Upsampled Terrain Grid');
end


%% 4. Combine Track and Terrain Surfaces
% =========================================================================
disp('Step 4: Blending track and terrain surfaces...');
[combined, track] = createBlendedSurface(track, terrain, config);
% Define a common origin for relative coordinates
combined.origin_z = combined.fitResult(combined.origin_Lon, combined.origin_Lat);
combined.origin = [combined.origin_Lat, combined.origin_Lon, combined.origin_z];


%% 5. Convert to Local Coordinates
% =========================================================================
disp('Step 5: Converting to local coordinate system...');
local = convertToLocalCoordinates(combined, track, config, terrain);


%% 6. Export All Output Files
% =========================================================================
disp('Step 6: Exporting all output files...');
exportAllOutputs(local, combined, track, config);

outputFileName_all = fullfile(config.outputFolder, [config.outputName, '_all.mat']);
save(outputFileName_all, "Elev", "config", "track", "combined", "local","terrain");
clear outputFileName_all



%% 7. Final Plots and Simulation
% =========================================================================
if config.Plots_End
    disp('Step 7: Generating final plots...');
    plotFinalResults(combined, track, local);
end

% Open and run Simulink model
disp('Opening and running Simulink model...');
open(config.simulinkModel);
out = sim(config.simulinkModel); % Uncomment to run simulation automatically

disp('Processing complete.');
toc
