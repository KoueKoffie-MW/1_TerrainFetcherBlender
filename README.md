Terrain Fetcher &amp; Blender for Vehicle Simulation
Overview
This repository contains a MATLAB-based toolchain designed to automate the generation of high-fidelity 3D terrain and road surfaces for vehicle simulations. The tool accepts racetrack boundaries (KML files), automatically fetches digital elevation data (NASA SRTM), and "blends" the track elevation with the surrounding terrain to create smooth surfaces for Simulink, Simscape Multibody, and RoadRunner.
Features
• Automatic DEM Retrieval: Downloads SRTM elevation tiles for any location specified by the input coordinates.
• KML Integration: Parses .kml files for inner and outer track boundaries to define the road surface.
• Smart Blending:
&nbsp;&nbsp;&nbsp;&nbsp;◦ Draping: If the KML lacks elevation data, the track is draped over the downloaded terrain.
&nbsp;&nbsp;&nbsp;&nbsp;◦ Blending: If the KML contains accurate elevation (e.g., from physical measurements), the tool smoothly blends the track elevation into the surrounding terrain using distance-based weighting.
• Multi-Platform Export:
&nbsp;&nbsp;&nbsp;&nbsp;◦ GeoTIFF: Absolute and relative elevation maps (.tif).
&nbsp;&nbsp;&nbsp;&nbsp;◦ RoadRunner: Generates .rrhd (RoadRunner HD Map) files with lane definitions and markings.
&nbsp;&nbsp;&nbsp;&nbsp;◦ Simulink/Simscape: Exports .mat files containing 2D Lookup Tables and Grid Surface data for vehicle dynamics models.
• Modular Architecture: Organized into specific functions for coordinate conversion, plotting, and data processing.
Repository Structure
/
├── Scripts/
│   ├── Fetch_and_Blend_DEM_Modular.m       # RECOMMENDED: Main entry point (clean, modular logic)
│   ├── Fetch_and_Blend_DEM.mlx             # Original Live Script version
│   ├── Fetch_and_Blend_DEM_NotLiveScript.m # Version optimized for systems with OpenGL/GPU issues
│   ├── Plot_Nurnburg_Results.m             # plotting utilities for specific tracks
│   └── Functions/                          # Core logic modules
│       ├── loadAndPrepareTrack.m           # KML loading and resolution adjustment
│       ├── prepareTerrainData.m            # DEM downloading and upsampling
│       ├── createBlendedSurface.m          # Merges track and terrain data
│       ├── convertToLocalCoordinates.m     # WGS84 to Local ENU conversion
│       ├── exportAllOutputs.m              # file generation (TIF, MAT, RRHD)
│       ├── Create_RRHD.m                   # RoadRunner map generation logic
│       ├── getSRTM.m                       # SRTM tile downloader
│       └── ... (plotting and helper utilities)
├── Libraries/                              # External dependencies
│   └── readhgt/                            # Tools for reading HGT elevation files
├── Output/                                 # Generated files are saved here
└── LLM_helper_mfiles_convert_and_zip.m     # Utility to convert MLX to TXT for archiving
Prerequisites
• MATLAB (R2022a or newer recommended).
• Toolboxes:
&nbsp;&nbsp;&nbsp;&nbsp;◦ Mapping Toolbox (for geotiffwrite, geoplot).
&nbsp;&nbsp;&nbsp;&nbsp;◦ Curve Fitting Toolbox (for fit, prepareSurfaceData).
&nbsp;&nbsp;&nbsp;&nbsp;◦ Simulink / Simscape Multibody (for running the generated models).
&nbsp;&nbsp;&nbsp;&nbsp;◦ Automated Driving Toolbox (required for roadrunnerHDMap and related classes).
Usage
1. Configuration
Open Scripts/Fetch_and_Blend_DEM_Modular.m. Adjust the "Configuration Settings" section at the top of the file:
config.circuit_flag = 1;        % 1 for closed loop, 0 for point-to-point
config.LeftBoundryKML = 'Track-inner.kml';
config.RightBoundryKML = 'Track-outer.kml';
config.Desired_res_Track = 1;   % Resolution in meters
config.overwriteAlt = 0;        % 0: Use KML altitude, 1: Force overwrite with DEM
2. Running the Script
Run the modular script to process the data:
run('Scripts/Fetch_and_Blend_DEM_Modular.m')
• Step 1-3: The script will load the KMLs and download the necessary SRTM tiles.
• Step 4: It blends the surfaces based on your config.blendOffsetDist settings.
• Step 6: Files are exported to the Output/ folder.
• Step 7: Finally, it attempts to open and simulate the Preview_Modular.slx Simulink model.
3. Generated Outputs
After a successful run, check the Output/ folder for:
• [TrackName]_abs.tif &amp; _rel.tif: Terrain height maps.
• [TrackName]_LUT.mat: Data for 2D Lookup Table blocks.
• [TrackName]_GS.mat: Data for Simscape Multibody Grid Surface blocks.
• [TrackName]_abs.rrhd: RoadRunner HD Map file (importable into RoadRunner).
Troubleshooting
• Graphics/OpenGL Crashes: If MATLAB crashes during plotting (common with large surface plots), utilize Fetch_and_Blend_DEM_NotLiveScript.m. This script includes logic to switch OpenGL to software rendering to prevent GPU-related crashes.
• Nordschleife: For very large tracks like Nordschleife, it is recommended to turn off intermediate plots (config.Plots_Intermediate = 0) to avoid memory issues.
• Missing Elevation: If your KML does not have elevation data, the script will automatically detect this and default to "draping" the road on the SRTM terrain.
Utilities
• Script Archiving: The file LLM_helper_mfiles_convert_and_zip.m is included to convert all .mlx files to .txt and zip the repository. This is useful for sharing code with LLMs or version control systems that prefer text formats.
Acknowledgments
• Data Source: SRTM Data provided by NASA/USGS.
• Library: Uses readhgt and logic similar to srtm_search for tile management.