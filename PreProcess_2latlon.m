tic
load("THWestTrackBounds3dInterpFixed.mat")
KMZread = kmz2struct('Thunderhills_1and4.kmz');
Lat_L = KMZread.Lat(1,1);
Lon_L = KMZread.Lon(1,1);
Lat_R = KMZread.Lat(1,6);
Lon_R = KMZread.Lon(1,6);


edgeL.posZ_m = edgeL.posZ_m - edgeL.posZ_m(1);
edgeR.posZ_m = edgeR.posZ_m - edgeR.posZ_m(1);

edgeL.posE_m = edgeL.posE_m - edgeL.posE_m(1);
edgeR.posE_m = edgeR.posE_m - edgeR.posE_m(1);

edgeL.posN_m = edgeL.posN_m - edgeL.posN_m(1);
edgeR.posN_m = edgeR.posN_m - edgeR.posN_m(1);

[lat_L,lon_L,alt_L] = local2latlon(edgeL.posE_m,edgeL.posN_m,edgeL.posZ_m,[Lat_L Lon_L 98]);
[lat_R,lon_R,alt_R] = local2latlon(edgeR.posE_m,edgeR.posN_m,edgeR.posZ_m,[Lat_R Lon_R 98]);

figure
geoplot(lat_L,lon_L)
hold on 
geoplot(lat_R,lon_R)

kmlwriteline('ThunderHill-inner.kml',lat_L,lon_L,alt_L,'Name','ThunderHill_inner','Color','blue','Width',2,'AltitudeMode','relativeToSeaLevel');
kmlwriteline('ThunderHill-outer.kml',lat_R,lon_R,alt_R,'Name','ThunderHill_outer','Color','red','Width',2,'AltitudeMode','relativeToSeaLevel');

% Define the latitude and longitude bounds for the area of interest
latMin = min([lat_L' lat_R']);
latMax = max([lat_L' lat_R']);
lonMin = min([lon_L' lon_R']);
lonMax = max([lon_L' lon_R']);
BufferZone = [max(latMax)-min(latMin) max(lonMax)-min(lonMin)]*0.15;
latMin = latMin - BufferZone(1);
latMax = latMax + BufferZone(1);
lonMin = lonMin - BufferZone(2);
lonMax = lonMax + BufferZone(2);

Elev=readhgt([floor(min(latMin)),ceil(max(latMax)),floor(min(lonMin)),ceil(max(lonMax))]);
% Replace all values smaller than 0 with NaN
Elev.z(Elev.z <= 0) = NaN;

figure
surf(Elev.lon,Elev.lat,Elev.z, 'EdgeColor', 'none')
colorbar;
view(3);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Elevation Data Tile as Downloaded');

Elev.origin = [Elev.lat(1),Elev.lon(1),double(Elev.z(1))];



% Find indices of the data within the specified latitude and longitude bounds
latIndices = Elev.lat >= min(latMin) & Elev.lat <= max(latMax);
lonIndices = Elev.lon >= min(lonMin) & Elev.lon <= max(lonMax);

% Create a meshgrid of indices to apply to the 2D Elev.z matrix
[latGrid, lonGrid] = meshgrid(latIndices, lonIndices);

% Extract the subset of data
subsetLat = Elev.lat(latIndices);
subsetLon = Elev.lon(lonIndices);
subsetZ = Elev.z(latGrid(1,:), lonGrid(:,1));
subsetZ = double(subsetZ);

% Plot the subset
figure;
surf(subsetLon, subsetLat, subsetZ, 'EdgeColor', 'none');
hold on 
plot3(lon_L,lat_L,alt_L)
plot3(lon_R,lat_R,alt_R)
colorbar;
view(3);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Subset of Elevation Data');
%Create surface between the inner and outer boundry
% Ensure both lines have the same number of points
numPoints = max(length(lon_L), length(lon_R));
lon_L = interp1(linspace(0, 1, length(lon_L)), lon_L, linspace(0, 1, numPoints));
lat_L = interp1(linspace(0, 1, length(lat_L)), lat_L, linspace(0, 1, numPoints));
alt_L = interp1(linspace(0, 1, length(alt_L)), alt_L, linspace(0, 1, numPoints));

lon_R = interp1(linspace(0, 1, length(lon_R)), lon_R, linspace(0, 1, numPoints));
lat_R = interp1(linspace(0, 1, length(lat_R)), lat_R, linspace(0, 1, numPoints));
alt_R = interp1(linspace(0, 1, length(alt_R)), alt_R, linspace(0, 1, numPoints));

% Create a grid between the two lines
[lonGrid, t] = meshgrid(linspace(0, 1, numPoints), [0, 1]);
latGrid = (1 - t) .* lat_L + t .* lat_R;
lonGrid = (1 - t) .* lon_L + t .* lon_R;
altGrid = (1 - t) .* alt_L + t .* alt_R;

% Plot the Road surface
figure
surf(lonGrid, latGrid, altGrid, 'EdgeColor', 'none', 'FaceAlpha', 0.7);
hold on 
plot3(lon_L,lat_L,alt_L)
plot3(lon_R,lat_R,alt_R)
colorbar;
view(3);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Road Surface');


% Define resolution
numPoints = 500; % Adjust as needed for resolution

% Create a common grid

% Define the latitude and longitude bounds for the area of interest
latMin = min([lat_L' lat_R']);
latMax = max([lat_L' lat_R']);
lonMin = min([lon_L' lon_R']);
lonMax = max([lon_L' lon_R']);
BufferZone = [max(latMax)-min(latMin) max(lonMax)-min(lonMin)]*0.15/2;
latMin = latMin - BufferZone(1);
latMax = latMax + BufferZone(1);
lonMin = lonMin - BufferZone(2);
lonMax = lonMax + BufferZone(2);



commonLon = linspace(min(lonMin), max(lonMax), numPoints);
commonLat = linspace(min(latMin), max(latMax), numPoints);
[commonLonGrid, commonLatGrid] = meshgrid(commonLon, commonLat);

% Create a polygon from the road boundaries and check points inside
roadBoundaryX = [flip(lon_L(1:end-1)) NaN (lon_R(2:end))]';
roadBoundaryY = [flip(lat_L(1:end-1)) NaN (lat_R(2:end))]';
originalPolygon = polyshape(roadBoundaryX, roadBoundaryY);
inRoad = inpolygon(commonLonGrid, commonLatGrid, roadBoundaryX, roadBoundaryY);
isRoadDefined = inRoad;

% Interpolate the road and terrain surfaces to the common grid
roadAltGrid_out = griddata(lonGrid, latGrid, altGrid, commonLonGrid, commonLatGrid, 'nearest');
roadAltGrid_in = griddata(lonGrid, latGrid, altGrid, commonLonGrid, commonLatGrid, 'linear');
roadAltGrid = roadAltGrid_out;
roadAltGrid(isRoadDefined) = roadAltGrid_in(isRoadDefined); % Replace with road surface where defined
% Find the indices of NaN values in roadAltGrid
nanIndices = isnan(roadAltGrid);
% Replace NaN values in roadAltGrid with corresponding values from roadAltGrid_out
roadAltGrid(nanIndices) = roadAltGrid_out(nanIndices);
terrainAltGrid = griddata(Elev.lon, Elev.lat, double(Elev.z), commonLonGrid, commonLatGrid, 'natural');

% Define the offset distance (positive for outward, negative for inward)
offsetDistance = 0.00025; % Example offset in the same units as lon/lat

% Create the buffer (offset polygon)
bufferedPolygon = polybuffer(originalPolygon, offsetDistance);
% Extract the vertices of the buffered polygon
[bufferedLon, bufferedLat] = boundary(bufferedPolygon);

inBuffer = inpolygon(commonLonGrid, commonLatGrid, bufferedLon, bufferedLat);

AOI = (inBuffer+inRoad);
figure
surf(commonLonGrid, commonLatGrid, AOI, 'EdgeColor', 'none');
view(2);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Areas of Interest (Yellow-Road, Green-Blending area)');

roadBoundryImag = roadBoundaryX +1i*roadBoundaryY;
commonImagGrid = commonLonGrid +1i*commonLatGrid;

%% Determine the minimum distance in the common grid to the road boundries
distanceMap = zeros(numPoints);
for r = 1:numPoints
    for c = 1:numPoints
distanceMap(r,c) = (min(min(abs(commonImagGrid(r,c) - roadBoundryImag))))/offsetDistance;
    end
end
figure;
surf(commonLonGrid, commonLatGrid, distanceMap, 'EdgeColor', 'none');
xlabel('Longitude');
ylabel('Latitude');
zlabel('Blending Value based on Distance to Road Edge');
title('Blending values Map');
colorbar;
view(2); 
distanceMap(distanceMap > 1) = 1; % Limit the distance map to the AOI

combinedAltGrid_mod = ones(numPoints);
for r = 1:numPoints
    for c = 1:numPoints
        if AOI(r,c) == 0
            combinedAltGrid_mod(r,c) = terrainAltGrid(r,c);
        elseif AOI(r,c) == 1
            combinedAltGrid_mod(r,c) =  ((1-distanceMap(r,c))*(roadAltGrid(r,c))+(distanceMap(r,c))*(terrainAltGrid(r,c)));
        elseif AOI(r,c) == 2
            combinedAltGrid_mod(r,c) = roadAltGrid(r,c);
        end
    end
end


figure;
surf(commonLonGrid, commonLatGrid, combinedAltGrid_mod, 'EdgeColor', 'none');
hold on 
plot3(lon_L,lat_L,alt_L)
plot3(lon_R,lat_R,alt_R)
xlabel('Longitude');
ylabel('Latitude');
zlabel('Altitude');
title('Combined Surface with Road Preference');
colorbar;
view(3);       
        
% After the computation of combinedAltGrid_mod
% Define the geographic limits
latlim = [min(commonLatGrid(:)), max(commonLatGrid(:))];
lonlim = [min(commonLonGrid(:)), max(commonLonGrid(:))];

% Define the resolution (assuming uniform grid spacing)
cellSizeLat = abs(commonLatGrid(1,1) - commonLatGrid(2,1));
cellSizeLon = abs(commonLonGrid(1,1) - commonLonGrid(1,2));

% Create a spatial referencing object
R = georefcells(latlim, lonlim, size(combinedAltGrid_mod), ...
    'ColumnsStartFrom', 'north', 'RowsStartFrom', 'west');

% Write the surface to a GeoTIFF file
% % Settings for GeoTiff export
% key.GTModelTypeGeoKey  = 1;
% key.GTRasterTypeGeoKey = 2;
% key.GeographicTypeGeoKey = 4326;

outputFileName = 'combined_surface.tif';
geotiffwrite(outputFileName, combinedAltGrid_mod, R);
% geotiffwrite(outputFileName,combinedAltGrid_mod,R,'GeoKeyDirectoryTag',key) % Write the GeoTif file


% Display confirmation
disp(['GeoTIFF file written to ', outputFileName]);



toc