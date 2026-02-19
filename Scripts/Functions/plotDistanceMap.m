% plotDistanceMap.m
function plotDistanceMap(terrain, distanceMap)
    figure('Name', 'Distance Map for Blending');
    surf(terrain.commonLonGrid, terrain.commonLatGrid, distanceMap, 'EdgeColor', 'none');
    view(2); % Top-down view
    colorbar;
    title('Blending Weight (0 = Road, 1 = Terrain)');
    xlabel('Longitude');
    ylabel('Latitude');
    axis equal;
end
