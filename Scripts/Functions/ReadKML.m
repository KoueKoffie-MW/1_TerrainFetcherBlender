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
    
    % Loop through each pair of start and end indices
    for i = 1:length(startIndex)
        % Extract the coordinates string between the tags
        coordinatesText = fileContent(startIndex(i) + length(startTag):endIndex(i) - 1);
        
        % Split the coordinates text into individual coordinate strings
        coordinateStrings = strsplit(strtrim(coordinatesText));
        
        % Process each coordinate string
        for j = 1:length(coordinateStrings)
            coord = str2double(strsplit(coordinateStrings{j}, ','));
            if length(coord) == 3
                longitudes(end+1) = coord(1); %#ok<*AGROW>
                latitudes(end+1) = coord(2);
                altitudes(end+1) = coord(3);
            end
        end
    end
end

% Example usage:
% [lat, lon, alt] = ReadKML('Spa - Outer.kml');
% disp(lat);
% disp(lon);
% disp(alt);