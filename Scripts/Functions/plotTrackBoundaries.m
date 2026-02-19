% plotTrackBoundaries.m
function plotTrackBoundaries(track, plotTitle)
    figure('Name', plotTitle);
    geoplot(track.lat_L, track.lon_L, 'r.-', 'DisplayName', 'Left Boundary');
    hold on;
    geoplot(track.lat_R, track.lon_R, 'b.-', 'DisplayName', 'Right Boundary');
    geobasemap satellite;
    legend;
    title(plotTitle);
    hold off;
end