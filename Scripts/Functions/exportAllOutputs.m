function exportAllOutputs(local, combined, track, config)
%exportAllOutputs Saves all generated data to output files.
% (GeoTIFF, .mat for Simulink, and .rrhd for rFactor).
%
%   INPUTS:
%       local    - Structure with data in local coordinates.
%       combined - Structure with the final combined surface data.
%       track    - Structure with track data.
%       config   - Structure with configuration parameters.

%% 1. EXPORT GEOTIFF
% -------------------------------------------------------------------------
disp('Exporting GeoTIFF files...');
outputFileName_abs = fullfile(config.outputFolder, [config.outputName, '_abs.tif']);
outputFileName_rel = fullfile(config.outputFolder, [config.outputName, '_rel.tif']);

% Define the geographic referencing object
latlim = [min(combined.commonLatGrid(:)), max(combined.commonLatGrid(:))];
lonlim = [min(combined.commonLonGrid(:)), max(combined.commonLonGrid(:))];
R = georefcells(latlim, lonlim, size(combined.AltGrid), 'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');

% GeoTIFF requires data to be flipped vertically
geotiffwrite(outputFileName_abs, flipud(combined.AltGrid), R);
geotiffwrite(outputFileName_rel, flipud(combined.AltGrid - combined.origin_z), R);
disp(['GeoTIFF files saved to ', config.outputFolder]);


%% 2. EXPORT SIMULINK .MAT FILES
% -------------------------------------------------------------------------
disp('Exporting .mat files for Simulink...');
% Output for 2D Lookup Table
LUT_BreakPoint1 = local.x_Grid_Vector;
LUT_BreakPoint2 = local.y_Grid_Vector;
LUT_TableData_abs = local.zGrid_abs';
LUT_TableData_rel = local.zGrid_rel';
outputFileName_LUT = fullfile(config.outputFolder, [config.outputName, '_LUT.mat']);
save(outputFileName_LUT, "LUT_BreakPoint1", "LUT_BreakPoint2", "LUT_TableData_abs", "LUT_TableData_rel");

% Output for Simscape Multibody Grid Surface
GS_x = local.x_Grid_Vector;
GS_y = local.y_Grid_Vector;
GS_z_abs = local.zGrid_abs';
GS_z_rel = local.zGrid_rel';
outputFileName_GS = fullfile(config.outputFolder, [config.outputName, '_GS.mat']);
save(outputFileName_GS, "GS_x", "GS_y", "GS_z_abs", "GS_z_rel");
disp(['Simulink .mat files saved to ', config.outputFolder]);


%% 3. EXPORT RRHD FILES
% -------------------------------------------------------------------------
disp('Exporting RRHD files...');
trackName_abs = fullfile(config.outputFolder, [config.outputName, '_abs']);
trackName_rel = fullfile(config.outputFolder, [config.outputName, '_rel']);

% Use resampled track data for export
lat_L = track.lat_L_resampled; lon_L = track.lon_L_resampled; alt_L = track.alt_L_resampled;
lat_R = track.lat_R_resampled; lon_R = track.lon_R_resampled; alt_R = track.alt_R_resampled;

if config.circuit_flag == 0
    % For point-to-point tracks
    Create_RRHD_TFB(combined.commonLatGrid, combined.commonLonGrid, 0, lat_L, lon_L, alt_L, lat_R, lon_R, alt_R, 0, 0, 1, trackName_abs);
    Create_RRHD_TFB(combined.commonLatGrid, combined.commonLonGrid, combined.origin_z, lat_L, lon_L, alt_L, lat_R, lon_R, alt_R, 0, 0, 1, trackName_rel);
else
    % For closed circuits
    Create_RRHD_TFB_circuit(combined.commonLatGrid, combined.commonLonGrid, 0, lat_L, lon_L, alt_L, lat_R, lon_R, alt_R, 0, 0, 1, trackName_abs);
    Create_RRHD_TFB_circuit(combined.commonLatGrid, combined.commonLonGrid, combined.origin_z, lat_L, lon_L, alt_L, lat_R, lon_R, alt_R, 0, 0, 1, trackName_rel);
end
disp(['RRHD files saved to ', config.outputFolder]);

end
