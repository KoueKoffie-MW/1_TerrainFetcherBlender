load('Result_Nurnburg.mat')

figure
geoplot(lat_L,lon_L)
hold on 
geoplot(lat_R,lon_R)

figure
surf(Elev.lon,Elev.lat,Elev.z, 'EdgeColor', 'none')
colorbar;
view(3);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Elevation Data Tile as Downloaded');
view(2)
Elev.origin = [Elev.lat(1),Elev.lon(1),double(Elev.z(1))];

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

figure
surf(commonLonGrid, commonLatGrid, AOI, 'EdgeColor', 'none');
view(2);
xlabel('Longitude');
ylabel('Latitude');
zlabel('Elevation');
title('Areas of Interest (Yellow-Road, Green-Blending area)');

figure;
surf(commonLonGrid, commonLatGrid, distanceMap, 'EdgeColor', 'none');
xlabel('Longitude');
ylabel('Latitude');
zlabel('Blending Value based on Distance to Road Edge');
title('Blending values Map');
colorbar;
view(2); 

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

