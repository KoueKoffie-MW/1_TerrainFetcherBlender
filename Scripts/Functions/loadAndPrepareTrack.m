function [track, config] = loadAndPrepareTrack(config)
%loadAndPrepareTrack Reads KML files for track boundaries and performs
%initial processing like distance calculation and resolution adjustment.
%
%   INPUTS:
%       config - Structure with configuration parameters.
%
%   OUTPUTS:
%       track  - Structure containing track data (lat, lon, alt, distance).
%       config - Updated configuration with track-specific details.

    arguments
        config (1,1) TFBConfig
    end

    % Verify KML files exist before trying to read them
    if exist(config.LeftBoundryKML, 'file') ~= 2
        error('TFB:FileNotFound', 'Left boundary KML file not found on the MATLAB path: %s', config.LeftBoundryKML);
    end
    if exist(config.RightBoundryKML, 'file') ~= 2
        error('TFB:FileNotFound', 'Right boundary KML file not found on the MATLAB path: %s', config.RightBoundryKML);
    end

% Read data from the KML files
[track.lat_L, track.lon_L, track.alt_L] = ReadKML(config.LeftBoundryKML);
[track.lat_R, track.lon_R, track.alt_R] = ReadKML(config.RightBoundryKML);

% For testing: optionally overwrite KML altitude data with zeros
if config.overwriteAlt == 1
    track.alt_L = track.alt_L * 0;
    track.alt_R = track.alt_R * 0;
end

% Determine if altitude data was included in the KML file
if min(track.alt_R) == 0 && max(track.alt_R) == 0 && min(track.alt_L) == 0 && max(track.alt_L) == 0
    track.AltitudeFlag = 0; % No valid altitude data
    disp('No altitude data found in KML. Will use DEM for track elevation.');
else
    track.AltitudeFlag = 1; % Altitude data is present
    disp('Altitude data found in KML. Will blend with terrain.');
end

% Convert track points to a local coordinate system to calculate distances
[xEast_L, yNorth_L, ~] = latlon2local(track.lat_L, track.lon_L, track.alt_L, [track.lat_L(1), track.lon_L(1), track.alt_L(1)]);
[xEast_R, yNorth_R, ~] = latlon2local(track.lat_R, track.lon_R, track.alt_R, [track.lat_R(1), track.lon_R(1), track.alt_R(1)]);

% Calculate cumulative distance along each boundary
track.distance_L = [0 cumsum(sqrt(diff(xEast_L).^2 + diff(yNorth_L).^2))];
track.distance_R = [0 cumsum(sqrt(diff(xEast_R).^2 + diff(yNorth_R).^2))];

% Calculate the required number of points based on desired resolution
avg_track_length = (track.distance_L(end) + track.distance_R(end)) / 2;
config.numPoints_track = ceil(avg_track_length / config.Desired_res_Track);

% For a closed circuit, ensure the number of points is divisible by 3 for RRHD export
if config.circuit_flag == 1 && mod(config.numPoints_track, 3) ~= 0
    config.numPoints_track = config.numPoints_track + (3 - mod(config.numPoints_track, 3));
    fprintf('Track points adjusted to %d to be divisible by 3 for circuit export.\n', config.numPoints_track);
end

final_resolution = avg_track_length / config.numPoints_track;
fprintf('Final track resolution: %.2f meters per point.\n', final_resolution);

end
