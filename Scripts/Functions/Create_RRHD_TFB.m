function Create_RRHD_TFB(latitude_grid, longitude_grid, x_i, y_i, z_i, x_o, y_o, z_o, Nfrom_end, reduce_res, resampleFactor,trackName)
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
        trackName (1,:) char
    end

    % Initialize adjustments
    y_adj = 0;
    x_adj = 0;

    x_opt = (x_i+x_o)/2;
    y_opt = (y_i+y_o)/2;
    z_opt = (z_i+z_o)/2;

    % Adjust to align centers
        lftBndry = [x_i(1:end-Nfrom_end)' - x_adj, y_i(1:end-Nfrom_end)' - y_adj, z_i(1:end-Nfrom_end)'];
        ctrBndry = [x_opt(1:end-Nfrom_end)' - x_adj, y_opt(1:end-Nfrom_end)' - y_adj, z_opt(1:end-Nfrom_end)'];
        rgtBndry = [x_o(1:end-Nfrom_end)' - x_adj, y_o(1:end-Nfrom_end)' - y_adj, z_o(1:end-Nfrom_end)'];
    
    % Resample if necessary
    if reduce_res
        indices_orig = 1:size(lftBndry, 1);
        indices_resampled = 1:resampleFactor:size(lftBndry, 1);
        lftBndry = interp1(indices_orig, lftBndry, indices_resampled);
        ctrBndry = interp1(indices_orig, ctrBndry, indices_resampled);
        rgtBndry = interp1(indices_orig, rgtBndry, indices_resampled);
    end

    % plot3(ctrBndry(:,1),ctrBndry(:,2),ctrBndry(:,3));
    % Create an empty RoadRunner HD Map
    rrMap = roadrunnerHDMap();

    % Pre-initialize map objects
    rrMap.Lanes(1, 1) = roadrunner.hdmap.Lane();
    rrMap.LaneBoundaries(2, 1) = roadrunner.hdmap.LaneBoundary();

    % Assign properties to lanes and boundaries
    [rrMap.Lanes.ID] = deal("Lane1");
    [rrMap.Lanes.TravelDirection] = deal("Forward");
    [rrMap.Lanes.LaneType] = deal("Driving");
    [rrMap.Lanes.Geometry] = deal(ctrBndry);
    [rrMap.LaneBoundaries.ID] = deal("Left", "Right");
    [rrMap.LaneBoundaries.Geometry] = deal(lftBndry, rgtBndry);

    % Associate lane boundaries to lane using their ID
    leftBoundary(rrMap.Lanes(1), "Left", Alignment = "Forward");
    rightBoundary(rrMap.Lanes(1), "Right", Alignment = "Forward");

    % Define lane markings
    solidWhiteAsset = roadrunner.hdmap.RelativeAssetPath(AssetPath = "Assets/Markings/SolidSingleWhite.rrlms");

    rrMap.LaneMarkings(1, 1) = roadrunner.hdmap.LaneMarking();
    [rrMap.LaneMarkings.ID] = deal("SolidWhite");
    [rrMap.LaneMarkings.AssetPath] = deal(solidWhiteAsset);

    % Assign markings to lane boundaries
    markingSpan = [0 1];
    markingRefSW = roadrunner.hdmap.MarkingReference(MarkingID = roadrunner.hdmap.Reference(ID = "SolidWhite"));
    markingAttribSW = roadrunner.hdmap.ParametricAttribution(MarkingReference = markingRefSW, Span = markingSpan);
    [rrMap.LaneBoundaries.ParametricAttributes] = deal(markingAttribSW, markingAttribSW);

    % Set geographic reference
    rrMap.GeoReference = [(max(max(latitude_grid) + min(min(latitude_grid)))) / 2, ...
                          (max(max(longitude_grid) + min(min(longitude_grid)))) / 2]';

    % Define output file name
    name = sprintf('%s', trackName);
    filename = strcat(name, '.rrhd');
    
    % Write the map to a file
    write(rrMap, filename);
    
end

