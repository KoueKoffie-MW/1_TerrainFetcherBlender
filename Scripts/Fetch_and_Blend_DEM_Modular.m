%% Main Racetrack and Terrain Processing Script
% This script handles the process of generating racetrack and terrain data 
% from KML boundary files. It calls modular functions to perform each step.

clear; close all; clc;
tic;

%% 1. Configuration Settings
% =========================================================================
disp('Step 1: Initializing configuration...');
config = getTFBConfig();

%% 2. Load and Prepare Track
% =========================================================================
disp('Step 2: Loading KML files and preparing the track...');
[track, config] = loadAndPrepareTrack(config);

if config.Plots_Intermediate
    disp('   -> Plotting track boundaries on satellite map...');
    plotTrackBoundaries(track, 'Track Boundaries (KML)');
end

%% 3. Load Terrain Data
% =========================================================================
disp('Step 3: Loading DEM (SRTM) terrain data...');
[terrain, Elev] = prepareTerrainData(track, config);

%% 4. Blend Track and Terrain
% =========================================================================
disp('Step 4: Blending track and terrain surfaces...');
[combined, track] = createBlendedSurface(track, terrain, config);

% Define a common origin for relative coordinates
combined.origin_z = combined.fitResult(combined.origin_Lon, combined.origin_Lat);
combined.origin = [combined.origin_Lat, combined.origin_Lon, combined.origin_z];

%% 5. Convert to Local Coordinates
% =========================================================================
disp('Step 5: Converting to local ENU coordinate system...');
local = convertToLocalCoordinates(combined, track, config, terrain);

%% 6. Export All Files
% =========================================================================
disp('Step 6: Exporting all data to files...');

% Ensure the output folder exists
if ~exist(config.outputFolder, 'dir')
    mkdir(config.outputFolder);
end

exportAllOutputs(local, combined, track, config);

outputFileName_all = fullfile(config.outputFolder, [config.outputName, '_all.mat']);
save(outputFileName_all, "Elev", "config", "track", "combined", "local", "terrain");
clear outputFileName_all

%% 7. Final Plots and Simulation
% =========================================================================
if config.Plots_End
    disp('Step 7: Generating final 3D plots...');
    plotFinalResults(combined, track, local);
end

% Open and run Simulink model
disp('Opening Simulink model...');
try
    open(config.simulinkModel);
    % out = sim(config.simulinkModel); % Uncomment to run automatically
catch
    warning('Could not find or open the Simulink model.');
end

disp('Processing complete.');
toc