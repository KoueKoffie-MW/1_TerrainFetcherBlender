%Plot Elev Tile
function plotElevTile(Elev)
    figure
    surf(Elev.lon,Elev.lat,Elev.z, 'EdgeColor', 'none')
    colorbar;
    view(3);
    xlabel('Longitude');
    ylabel('Latitude');
    zlabel('Elevation');
    title('Elevation Data Tile as Downloaded');
    view(2)
end