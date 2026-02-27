function local = convertToLocalCoordinates(combined, track, config, terrain)
%convertToLocalCoordinates Converts geographic data to a local ENU system.
% It also resamples the data onto a regular Cartesian grid for Simulink.
%
%   INPUTS:
%       combined - Structure with the final combined surface data.
%       track    - Structure with track data.
%       config   - Structure with configuration parameters.
%
%   OUTPUTS:
%       local    - Structure with data in local coordinates (x, y, z).

    arguments
        combined struct
        track struct
        config (1,1) TFBConfig
        terrain struct
    end
    
% Define origins for absolute and relative height conversions
origin_rel = combined.origin;
origin_abs = [combined.origin(1:2), 0]; % Absolute height relative to WGS84 ellipsoid (z=0)

% Convert terrain grid to local coordinates
[local.xEast, local.yNorth, local.zUp_rel] = latlon2local(combined.commonLatGrid, combined.commonLonGrid, combined.AltGrid, origin_rel);
[~, ~, local.zUp_abs] = latlon2local(combined.commonLatGrid, combined.commonLonGrid, combined.AltGrid, origin_abs);

% Convert Original terrain grid to local coordinates
[local.xEastO, local.yNorthO, local.zUp_relO] = latlon2local(terrain.commonLatGrid, terrain.commonLonGrid, terrain.CommonAltGrid, origin_rel);
[~, ~, local.zUp_absO] = latlon2local(terrain.commonLatGrid, terrain.commonLonGrid, terrain.CommonAltGrid, origin_abs);


% Convert track boundaries to local coordinates
[local.xEast_L, local.yNorth_L, local.zUp_rel_L] = latlon2local(track.lat_L_resampled, track.lon_L_resampled, track.alt_L_resampled, origin_rel);
[~, ~, local.zUp_abs_L] = latlon2local(track.lat_L_resampled, track.lon_L_resampled, track.alt_L_resampled, origin_abs);
[local.xEast_R, local.yNorth_R, local.zUp_rel_R] = latlon2local(track.lat_R_resampled, track.lon_R_resampled, track.alt_R_resampled, origin_rel);
[~, ~, local.zUp_abs_R] = latlon2local(track.lat_R_resampled, track.lon_R_resampled, track.alt_R_resampled, origin_abs);

% The projection from Lat/Lon to Local ENU distorts the grid, so we must
% resample it onto a regular Cartesian grid for Simulink.
[xData, yData, zData_rel] = prepareSurfaceData(local.xEast, local.yNorth, local.zUp_rel);
[~, ~, zData_abs] = prepareSurfaceData(local.xEast, local.yNorth, local.zUp_abs);

% Create scattered interpolants matching the original linearinterp with linear extrapolation
fit_rel = scatteredInterpolant(xData, yData, zData_rel, 'linear', 'linear');
fit_abs = scatteredInterpolant(xData, yData, zData_abs, 'linear', 'linear');

% Create the new regular grid
local.x_Grid_Vector = linspace(min(xData), max(xData), size(local.xEast, 2));
local.y_Grid_Vector = linspace(min(yData), max(yData), size(local.yNorth, 1));
[local.xGrid, local.yGrid] = meshgrid(local.x_Grid_Vector, local.y_Grid_Vector);

% Sample the interpolants at the new grid points
local.zGrid_rel = fit_rel(local.xGrid, local.yGrid);
local.zGrid_abs = fit_abs(local.xGrid, local.yGrid);

% Report final resolution in meters
x_resolution = max(diff(local.x_Grid_Vector));
y_resolution = max(diff(local.y_Grid_Vector));
fprintf('Final local grid resolution: x = %.2f m, y = %.2f m.\n', x_resolution, y_resolution);

% Repeat for Original terrain
% The projection from Lat/Lon to Local ENU distorts the grid, so we must
% resample it onto a regular Cartesian grid for Simulink.
[xData, yData, zData_rel] = prepareSurfaceData(local.xEastO, local.yNorthO, local.zUp_relO);
[~, ~, zData_abs] = prepareSurfaceData(local.xEastO, local.yNorthO, local.zUp_absO);

% Create scattered interpolants matching the original linearinterp with linear extrapolation
fit_relO = scatteredInterpolant(xData, yData, zData_rel, 'linear', 'linear');
fit_absO = scatteredInterpolant(xData, yData, zData_abs, 'linear', 'linear');

% Create the new regular grid
local.x_Grid_VectorO = linspace(min(xData), max(xData), size(local.xEast, 2));
local.y_Grid_VectorO = linspace(min(yData), max(yData), size(local.yNorth, 1));
[local.xGridO, local.yGridO] = meshgrid(local.x_Grid_Vector, local.y_Grid_Vector);

% Sample the interpolants at the new grid points
local.zGrid_relO = fit_relO(local.xGridO, local.yGridO);
local.zGrid_absO = fit_absO(local.xGridO, local.yGridO);


local.splineL_abs = [local.xEast_L(1:end-1)' local.yNorth_L(1:end-1)' local.zUp_abs_L(1:end-1)'];
local.splineR_abs = [local.xEast_R(1:end-1)' local.yNorth_R(1:end-1)' local.zUp_abs_R(1:end-1)'];
local.splineL_rel = [local.xEast_L(1:end-1)' local.yNorth_L(1:end-1)' local.zUp_rel_L(1:end-1)'];
local.splineR_rel = [local.xEast_R(1:end-1)' local.yNorth_R(1:end-1)' local.zUp_rel_R(1:end-1)'];

end
