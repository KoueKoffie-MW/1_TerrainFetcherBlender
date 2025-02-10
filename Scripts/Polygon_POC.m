% Create a polygon object
originalPolygon = polyshape([flip(lon_R) NaN lon_L], [flip(lat_R) NaN lat_L]);

% Define the offset distance (positive for outward, negative for inward)
offsetDistance = 0.00025; % Example offset in the same units as lon/lat

% Create the buffer (offset polygon)
bufferedPolygon = polybuffer(originalPolygon, offsetDistance);

% Extract the vertices of the buffered polygon
[bufferedLon, bufferedLat] = boundary(bufferedPolygon);

% Plot the original and buffered polygons
figure;
plot(originalPolygon, 'FaceColor', 'cyan', 'FaceAlpha', 0.5);
hold on;
plot(bufferedLon, bufferedLat, 'r-', 'LineWidth', 2);
xlabel('Longitude');
ylabel('Latitude');
title('Original Polygon and Offset Line');
legend('Original Polygon', 'Offset Line');
axis equal;
grid on;

%%%%% Use the buffered Polygon to "Blend the terrain" - Add the isRoad
%%%%% values 2 is road 1 is Buffer, in buffer determine minimum distance to
%%%%% road for eact point in lookup use this to blend. Minimum distance can
%%%%% be determined by subtracting the Complex numbers and finding the
%%%%% magnitude.