function [latitudes, longitudes, altitudes] = ReadKML(filename)
    % Read the entire content of the KML file as a string
    fileContent = fileread(filename);
    
    % Initialize arrays for coordinates
    latitudes = [];
    longitudes = [];
    altitudes = [];
    
    % Find the start and end positions of the <coordinates> tags
    startTag = '<coordinates>';
    endTag = '</coordinates>';
    
    startIndex = strfind(fileContent, startTag);
    endIndex = strfind(fileContent, endTag);
    
    for i = 1:length(startIndex)
        % Extract the coordinates string between the tags
        coordinatesText = fileContent(startIndex(i) + length(startTag):endIndex(i) - 1);
        
        % Vectorize the coordinate extraction using sscanf
        data = sscanf(coordinatesText, '%f,%f,%f');
        
        % Reshape the data into 3 columns (lon, lat, alt)
        data = reshape(data, 3, []);
        
        longitudes = [longitudes, data(1, :)]; %#ok<AGROW>
        latitudes = [latitudes, data(2, :)];
        altitudes = [altitudes, data(3, :)];
    end
end

% Example usage:
% [lat, lon, alt] = ReadKML('Spa - Outer.kml');
% disp(lat);
% disp(lon);
% disp(alt);