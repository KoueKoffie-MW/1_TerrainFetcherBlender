classdef TFBConfig
    %TFBConfig Configuration class for Terrain Fetcher & Blender.
    %   This object holds all constant parameters and file definitions used
    %   during track extraction, terrain blending, and output generation.

    properties
        % --- Track and Files ---
        circuit_flag (1,1) double {mustBeMember(circuit_flag, [0, 1])} = 1
        LeftBoundryKML (1,:) char = 'ThunderHill-inner.kml'
        RightBoundryKML (1,:) char = 'ThunderHill-outer.kml'
        outputFolder (1,:) char = 'Output'
        simulinkModel (1,:) char = 'Preview_Modular.slx'
        
        outputName (1,:) char
        
        % --- Graphics and Output Settings ---
        Plots_Intermediate (1,1) double {mustBeMember(Plots_Intermediate, [0, 1])} = 1
        Plots_End (1,1) double {mustBeMember(Plots_End, [0, 1])} = 1
        
        % --- Processing Parameters ---
        overwriteAlt (1,1) double {mustBeMember(overwriteAlt, [0, 1])} = 0
        BufferZoneSize (1,1) double {mustBeGreaterThanOrEqual(BufferZoneSize, 0)} = 0.15
        blendOffsetDist (1,1) double {mustBeGreaterThan(blendOffsetDist, 0)} = 0.000125 * 2
        Desired_res_Track (1,1) double {mustBeGreaterThan(Desired_res_Track, 0)} = 1
        
        % --- Terrain Smoothing ---
        upsampleMethod (1,:) char {mustBeMember(upsampleMethod, {'linear', 'cubic', 'spline', 'makima'})} = 'cubic'
        smoothingWindow (1,1) double {mustBeInteger, mustBeGreaterThanOrEqual(smoothingWindow, 0)} = 8
        boundaryCurvatureThreshold (1,1) double {mustBeGreaterThan(boundaryCurvatureThreshold, 0)} = 0.15
        
        % Calculated properties (from track distance / resolution)
        numPoints_track (1,1) double = 0
        
        % --- Terrain Grid Resolution ---
        Resolution_Flag (1,1) double {mustBeMember(Resolution_Flag, [0, 1])} = 0
        Desired_res_Lat_ArcSec (1,1) double {mustBeGreaterThan(Desired_res_Lat_ArcSec, 0)} = 1/30
        Desired_res_Lon_ArcSec (1,1) double {mustBeGreaterThan(Desired_res_Lon_ArcSec, 0)} = 1/30
        
        % Fallback values (if Resolution_Flag = 0)
        numPoints_Lat (1,1) double {mustBeInteger, mustBeGreaterThan(numPoints_Lat, 0)} = 400
        numPoints_Lon (1,1) double {mustBeInteger, mustBeGreaterThan(numPoints_Lon, 0)} = 400
    end
    
    methods
        function obj = TFBConfig(leftKML, rightKML)
            %TFBConfig Construct an instance of this class
            %   Allows overriding the KMLs, else uses defaults
            if nargin > 0
                obj.LeftBoundryKML = leftKML;
            end
            if nargin > 1
                obj.RightBoundryKML = rightKML;
            end
            
            % Resolve absolute path to the intended Output folder at the root of 1_TerrainFetcherBlender
            obj.outputFolder = fullfile(fileparts(mfilename('fullpath')), '..', '..', 'Output');
            
            % Automatic derivation of the output name (removes '-inner.kml')
            obj.outputName = strrep(obj.LeftBoundryKML, '-inner.kml', '');
        end
    end
end
