function Create_RRHD_TFB(latitude_grid, longitude_grid, x_i, y_i, z_i, x_o, y_o, z_o, Nfrom_end, reduce_res, resampleFactor, is_circuit, trackName)
    arguments
        latitude_grid double
        longitude_grid double
        x_i double
        y_i double
        z_i double
        x_o double
        y_o double
        z_o double
        Nfrom_end (1,1) double
        reduce_res (1,1) logical
        resampleFactor (1,1) double
        is_circuit (1,1) double
        trackName (1,:) char
    end

    % Initialize adjustments
    y_adj = 0;
    x_adj = 0;

    x_opt = (x_i + x_o) / 2;
    y_opt = (y_i + y_o) / 2;
    z_opt = (z_i + z_o) / 2;

    % Apply boundary clipping and offsets to the master segments
    lftBndry = [x_i(1:end-Nfrom_end)' - x_adj, y_i(1:end-Nfrom_end)' - y_adj, z_i(1:end-Nfrom_end)'];
    ctrBndry = [x_opt(1:end-Nfrom_end)' - x_adj, y_opt(1:end-Nfrom_end)' - y_adj, z_opt(1:end-Nfrom_end)'];
    rgtBndry = [x_o(1:end-Nfrom_end)' - x_adj, y_o(1:end-Nfrom_end)' - y_adj, z_o(1:end-Nfrom_end)'];

    % Resample master arrays before splitting if necessary
    if reduce_res
        indices_orig = 1:size(lftBndry, 1);
        indices_resampled = 1:resampleFactor:size(lftBndry, 1);
        lftBndry = interp1(indices_orig, lftBndry, indices_resampled);
        ctrBndry = interp1(indices_orig, ctrBndry, indices_resampled);
        rgtBndry = interp1(indices_orig, rgtBndry, indices_resampled);
    end

    % Create an empty RoadRunner HD Map
    rrMap = roadrunnerHDMap();
    
    % Define lane markings
    solidWhiteAsset = roadrunner.hdmap.RelativeAssetPath(AssetPath = "Assets/Markings/SolidSingleWhite.rrlms");
    
    rrMap.LaneMarkings(1, 1) = roadrunner.hdmap.LaneMarking();
    [rrMap.LaneMarkings.ID] = deal("SolidWhite");
    [rrMap.LaneMarkings.AssetPath] = deal(solidWhiteAsset);
    
    markingSpan = [0 1];
    markingRefSW = roadrunner.hdmap.MarkingReference(MarkingID = roadrunner.hdmap.Reference(ID = "SolidWhite"));
    markingAttribSW = roadrunner.hdmap.ParametricAttribution(MarkingReference = markingRefSW, Span = markingSpan);

    if is_circuit == 1
        % Determine the number of points per segment based on resampled data
        totalPoints = size(lftBndry, 1);
        segmentLength = floor(totalPoints / 3);
        
        % Split the boundaries into three segments
        segments = {
            1:segmentLength, ...
            segmentLength:2*segmentLength, ...
            2*segmentLength:totalPoints
        };

        % Pre-initialize map objects for each segment
        for k = 1:3
            % Get the indices for the current segment
            indices = segments{k};
            
            % Extract the segment boundaries directly from the resampled global arrays
            lftSeg = lftBndry(indices, :);
            ctrSeg = ctrBndry(indices, :);
            rgtSeg = rgtBndry(indices, :);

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
            
            % Apply lane edge markings
            rrMap.LaneBoundaries(2*k-1).ParametricAttributes = markingAttribSW;
            rrMap.LaneBoundaries(2*k).ParametricAttributes = markingAttribSW;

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
            addSuccessor(rrMap.Lanes(k), NextName);
            % Set the predecessor for the next lane
            addPredecessor(rrMap.Lanes(nextSegment), kName);
        end
    else
        % Point to Point logic
        rrMap.Lanes(1, 1) = roadrunner.hdmap.Lane();
        rrMap.LaneBoundaries(2, 1) = roadrunner.hdmap.LaneBoundary();

        [rrMap.Lanes.ID] = deal("Lane1");
        [rrMap.Lanes.TravelDirection] = deal("Bidirectional");
        [rrMap.Lanes.LaneType] = deal("Driving");
        [rrMap.Lanes.Geometry] = deal(ctrBndry);
        [rrMap.LaneBoundaries.ID] = deal("Left", "Right");
        [rrMap.LaneBoundaries.Geometry] = deal(lftBndry, rgtBndry);
        
        [rrMap.LaneBoundaries.ParametricAttributes] = deal(markingAttribSW, markingAttribSW);

        leftBoundary(rrMap.Lanes(1), "Left", Alignment = "Forward");
        rightBoundary(rrMap.Lanes(1), "Right", Alignment = "Forward");
    end

    % Set geographic reference (fixed confusing math)
    rrMap.GeoReference = [(max(latitude_grid(:)) + min(latitude_grid(:))) / 2, ...
                          (max(longitude_grid(:)) + min(longitude_grid(:))) / 2]';

    % Define output file name
    name = sprintf('%s', trackName);
    filename = strcat(name, '.rrhd');
    
    % Write the map to a file
    write(rrMap, filename);
end
