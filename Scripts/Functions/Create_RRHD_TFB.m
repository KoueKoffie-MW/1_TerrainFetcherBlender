function Create_RRHD_TFB(direction, latitude_grid, longitude_grid,combinedAltGrid_mod,lat_i, lon_i, ele_i, lat_o, lon_o, ele_o, Nfrom_end, reduce_res, resampleFactor,trackName)
    % Initialize adjustments
    y_adj = 0;
    x_adj = 0;

    % origin = [lat_i(1), lon_i(1), ele_i(1)];
    origin = [(max(lat_i)+min(lat_i))/2,(max(lon_i)+min(lon_i))/2,((combinedAltGrid_mod(length(combinedAltGrid_mod)/2,length(combinedAltGrid_mod)/2)))*0];
    % Convert latitude, longitude, and elevation to local x, y, z coordinates
    [x_i, y_i, z_i] = latlon2local(lat_i, lon_i, ele_i,origin);
    [x_o, y_o, z_o] = latlon2local(lat_o, lon_o, ele_o,origin);
    % z_i = z_i -min(min(combinedAltGrid_mod));
    % z_o = z_o -min(min(combinedAltGrid_mod));
    x_opt = (x_i+x_o)/2;
    y_opt = (y_i+y_o)/2;
    z_opt = (z_i+z_o)/2;

    % Adjust based on direction
    if direction == "anti-clockwise"
        lftBndry = [x_i(1:end-Nfrom_end)' - x_adj, y_i(1:end-Nfrom_end)' - y_adj, z_i(1:end-Nfrom_end)'];
        ctrBndry = [x_opt(1:end-Nfrom_end)' - x_adj, y_opt(1:end-Nfrom_end)' - y_adj, z_opt(1:end-Nfrom_end)'];
        rgtBndry = [x_o(1:end-Nfrom_end)' - x_adj, y_o(1:end-Nfrom_end)' - y_adj, z_o(1:end-Nfrom_end)'];
    else
        rgtBndry = [x_i(1:end-Nfrom_end)' - x_adj, y_i(1:end-Nfrom_end)' - y_adj, z_i(1:end-Nfrom_end)'];
        ctrBndry = [x_opt(1:end-Nfrom_end)' - x_adj, y_opt(1:end-Nfrom_end)' - y_adj, z_opt(1:end-Nfrom_end)'];
        lftBndry = [x_o(1:end-Nfrom_end)' - x_adj, y_o(1:end-Nfrom_end)' - y_adj, z_o(1:end-Nfrom_end)'];
    end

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
    doubleYellowAsset = roadrunner.hdmap.RelativeAssetPath(AssetPath = "Assets/Markings/SolidDoubleYellow.rrlms");

    rrMap.LaneMarkings(1, 1) = roadrunner.hdmap.LaneMarking();
    [rrMap.LaneMarkings.ID] = deal("SolidWhite");
    [rrMap.LaneMarkings.AssetPath] = deal(solidWhiteAsset);

    % Assign markings to lane boundaries
    markingSpan = [0 1];
    markingRefSW = roadrunner.hdmap.MarkingReference(MarkingID = roadrunner.hdmap.Reference(ID = "SolidWhite"));
    markingAttribSW = roadrunner.hdmap.ParametricAttribution(MarkingReference = markingRefSW, Span = markingSpan);
    [rrMap.LaneBoundaries.ParametricAttributes] = deal(markingAttribSW, markingAttribSW);

    % Set geographic bounds and reference
    geoBounds = [min([ctrBndry; rgtBndry; lftBndry]); max([ctrBndry; rgtBndry; lftBndry])];
    % rrMap.GeographicBoundary = geoBounds;

    rrMap.GeoReference = [(max(max(latitude_grid) + min(min(latitude_grid)))) / 2, ...
                          (max(max(longitude_grid) + min(min(longitude_grid)))) / 2]';

    % Define output file name
    name = sprintf('%s', trackName);
    filename = strcat(name, '.rrhd');
    

    % Write the map to a file
    write(rrMap, filename);
    
end

