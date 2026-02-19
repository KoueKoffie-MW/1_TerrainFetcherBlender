% plotTerrain.m
function plotTerrain(terrain, plotTitle)
    figure('Name', plotTitle);
    surf(terrain.commonLonGrid, terrain.commonLatGrid, terrain.CommonAltGrid, 'EdgeColor', 'none');
    colorbar;
    view(3);
    xlabel('Longitude');
    ylabel('Latitude');
    zlabel('Elevation (m)');
    title(plotTitle);
    % axis equal;
end