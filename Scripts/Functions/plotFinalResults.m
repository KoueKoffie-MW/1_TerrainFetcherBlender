% plotFinalResults.m
function plotFinalResults(combined, track, local)
    % Plot 1: Final blended surface in Geographic Coordinates (Absolute)
    figure('Name', 'Final Surface - Geographic (Absolute)');
    surf(combined.commonLonGrid, combined.commonLatGrid, combined.AltGrid, 'EdgeColor', 'none', 'FaceAlpha', 0.8);
    hold on;
    plot3(track.lon_L_resampled, track.lat_L_resampled, track.alt_L_resampled, 'r', 'LineWidth', 2, 'DisplayName', 'Left Boundary');
    plot3(track.lon_R_resampled, track.lat_R_resampled, track.alt_R_resampled, 'b', 'LineWidth', 2, 'DisplayName', 'Right Boundary');
    xlabel('Longitude'); ylabel('Latitude'); zlabel('Altitude (m)');
    title('Final Blended Surface (Absolute Elevation)');
    legend;
    colorbar;
    camlight right; camlight left; lighting gouraud;
    view(3);
    % axis equal;
    
    % Plot 2: Final surface in Local Coordinates (Relative)
    figure('Name', 'Final Surface - Local (Relative)');
    surf(local.xGrid, local.yGrid, local.zGrid_rel, 'EdgeColor', 'none', 'FaceAlpha', 0.8);
    hold on;
    plot3(local.xEast_L, local.yNorth_L, local.zUp_rel_L, 'r', 'LineWidth', 2, 'DisplayName', 'Left Boundary');
    plot3(local.xEast_R, local.yNorth_R, local.zUp_rel_R, 'b', 'LineWidth', 2, 'DisplayName', 'Right Boundary');
    xlabel('East (m)'); ylabel('North (m)'); zlabel('Up (m)');
    title('Final Surface in Local Coordinates (Relative to Origin)');
    legend;
    colorbar;
    camlight right; camlight left; lighting gouraud;
    view(3);
    axis equal;
end
