function Create_RRHD_TFB_circuit(latitude_grid, longitude_grid, z_incenter, lat_i, lon_i, ele_i, lat_o, lon_o, ele_o, Nfrom_end, reduce_res, resampleFactor, trackName)
    % Initialize adjustments
    y_adj = 0;
    x_adj = 0;

    % Define the origin for local conversion
    origin = [(max(lat_i) + min(lat_i)) / 2, (max(lon_i) + min(lon_i)) / 2, z_incenter];
    
    % Convert latitude, longitude, and elevation to local x, y, z coordinates
    [x_i, y_i, z_i] = latlon2local(lat_i, lon_i, ele_i, origin);
    [x_o, y_o, z_o] = latlon2local(lat_o, lon_o, ele_o, origin);
    x_opt = (x_i + x_o) / 2;
    y_opt = (y_i + y_o) / 2;
    z_opt = (z_i + z_o) / 2;

    % Determine the number of points per segment
    totalPoints = length(x_i) - Nfrom_end;
    segmentLength = floor(totalPoints / 3);
    
    % Split the boundaries into three segments
    segments = {
        1:segmentLength, ...
        segmentLength:2*segmentLength, ...
        2*segmentLength:totalPoints
    };

    % Create an empty RoadRunner HD Map
    rrMap = roadrunnerHDMap();

    % Pre-initialize map objects for each segment
    for k = 1:3
        % Get the indices for the current segment
        indices = segments{k};
        
        % Extract the segment boundaries
        lftSeg = [x_i(indices)' - x_adj, y_i(indices)' - y_adj, z_i(indices)'];
        ctrSeg = [x_opt(indices)' - x_adj, y_opt(indices)' - y_adj, z_opt(indices)'];
        rgtSeg = [x_o(indices)' - x_adj, y_o(indices)' - y_adj, z_o(indices)'];

        % Resample if necessary
        if reduce_res
            indices_orig = 1:size(lftSeg, 1);
            indices_resampled = 1:resampleFactor:size(lftSeg, 1);
            lftSeg = interp1(indices_orig, lftSeg, indices_resampled);
            ctrSeg = interp1(indices_orig, ctrSeg, indices_resampled);
            rgtSeg = interp1(indices_orig, rgtSeg, indices_resampled);
        end

        % Define lanes and lane boundaries for each segment
        rrMap.Lanes(k, 1) = roadrunner.hdmap.Lane();
        rrMap.LaneBoundaries(2*k-1, 1) = roadrunner.hdmap.LaneBoundary();
        rrMap.LaneBoundaries(2*k, 1) = roadrunner.hdmap.LaneBoundary();

        % Assign properties to lanes and boundaries
        rrMap.Lanes(k).ID = sprintf('Lane%d', k);
        rrMap.Lanes(k).TravelDirection = "Bidirectional";
        rrMap.Lanes(k).LaneType = "Driving";
        rrMap.Lanes(k).Geometry = ctrSeg;
        rrMap.LaneBoundaries(2*k-1).ID = sprintf('Left%d', k);
        rrMap.LaneBoundaries(2*k-1).Geometry = lftSeg;
        rrMap.LaneBoundaries(2*k).ID = sprintf('Right%d', k);
        rrMap.LaneBoundaries(2*k).Geometry = rgtSeg;

        % Associate lane boundaries to lane using their ID
        leftBoundary(rrMap.Lanes(k), rrMap.LaneBoundaries(2*k-1).ID, Alignment = "Forward");
        rightBoundary(rrMap.Lanes(k), rrMap.LaneBoundaries(2*k).ID, Alignment = "Forward");
    end

    % Connect the lanes by setting predecessors and successors
    for k = 1:3
        % Determine the next segment index
        nextSegment = mod(k, 3) + 1;
        kName = sprintf('Lane%d', k);
        NextName = sprintf('Lane%d', nextSegment);
        % Set the successor for the current lane
        addSuccessor(rrMap.Lanes(k),NextName);
        % Set the predecessor for the next lane
        addPredecessor(rrMap.Lanes(nextSegment),kName);
        
    end

    % Set geographic bounds and reference
    geoBounds = [min([ctrSeg; rgtSeg; lftSeg]); max([ctrSeg; rgtSeg; lftSeg])];
    rrMap.GeoReference = [(max(max(latitude_grid) + min(min(latitude_grid)))) / 2, ...
                          (max(max(longitude_grid) + min(min(longitude_grid)))) / 2]';

    % Define output file name
    name = sprintf('%s', trackName);
    filename = strcat(name, '.rrhd');
    
    % Write the map to a file
    write(rrMap, filename);
end