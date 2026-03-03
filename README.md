# **Terrain Fetcher & Blender**

**Terrain Fetcher & Blender** is a modular MATLAB tool designed to generate high-fidelity 3D terrain surfaces for vehicle simulations. It automates the process of fetching SRTM elevation data and blending it with high-resolution GPS track data (KML).

> [!NOTE]
> **Companion Project:** This module is Part 1 of the DIL Refactoring Workspace. Once the 3D terrain is generated here, it feeds directly into the [**Dynamic Racing Line Solver**](../2_DynamicRacingLineSolver) to compute theoretical 3D optimal racing lines and dynamic vehicle speed profiles.

The tool exports data compatible with **Simulink**, **Simscape Multibody**, and **RoadRunner (and Unreal)**.

## **🚀 Key Features**

* **Automated Data Retrieval:** Fetches SRTM terrain data based on track location.  
* **Smart Blending:** Smoothly blends high-res track elevation (KML) with lower-res terrain data using distance mapping.  
* **Coordinate Conversion:** Converts Lat/Lon/Alt to Local ENU (x, y, z) for simulation.  
* **Multi-Format Export:**  
* **Simulink/Simscape Integration:** Automatically pushes .mat grid surfaces and tables directly to the Base Workspace, ready for immediate simulation.
  * **GIS:** GeoTIFF (.tif) for absolute and relative elevations.  
  * **RoadRunner:** Generates .rrhd files (supports loop closure and lane generation).  
* **Visualization:** Automated 3D plots for terrain, track boundaries, and blend validation.

## **📦 Prerequisites**

* **MATLAB** (R2023b or newer recommended)  
* **Mapping Toolbox** (Required for GeoTIFF export and coordinate transformations)  
* **Curve Fitting Toolbox** (Required for surface fitting and interpolation)  
* **RoadRunner** (Optional: For viewing .rrhd exports)

## **🛠️ Installation & Setup**

1. **Download:** Clone this repository to your local machine.  
2. **Open:** terrain\_fetcher\_blender.prj

## **🏃 Quick Start**

1. Place your Left and Right boundary KML files in the **DATA** folder.  
2. Open **Fetch\_and\_Blend\_DEM\_Modular.m**.  
3. Edit the **Configuration** object inside **Functions/getTFBConfig.m** if needed, or pass the KML names directly when instantiating `TFBConfig`:

```matlab
% Example inside getTFBConfig.m
config = TFBConfig('MyTrack-Left.kml', 'MyTrack-Right.kml');
config.circuit_flag = 1; % 1 = Closed Circuit, 0 = Point-to-Point
```

4. Run **Fetch_and_Blend_DEM_Modular.m**.  
5. The script automatically orchestrates the build and uses `assignin` to push the processed Grid Surface (GS) and Lookup Table (LUT) data straight to your MATLAB Base Workspace.
6. The simulink model will automatically launch and is ready to run immediately. 
7. Check the generated MATLAB Figures for a visual Sanity check.

## **📂 Project Structure**

* **Fetch\_and\_Blend\_DEM\_Modular.m**: **Main entry point.** Orchestrates the entire workflow.  
* **Functions/**:  
  * **TFBConfig.m**: The core OOP configuration class defining all track parameters and types natively.
  * **getTFBConfig.m**: Helper function to easily yield a `TFBConfig` object.
  * ReadKML.m: Parses KML coordinates using fast, vectorized extraction.  
  * getSRTM.m: Downloads and stitches terrain tiles.  
  * prepareTerrainData.m: Upsamples and grids the terrain.  
  * createBlendedSurface.m: Fuses the high-res track with terrain using modern `scatteredInterpolant`.  
  * convertToLocalCoordinates.m: Handles WGS84 to Local Cartesian conversion.  
  * Create\_RRHD\_TFB.m: Generates RoadRunner HD Map assets.  
  * exportAllOutputs.m: Saves final artifacts to the Output/ folder.

## **📊 Outputs**

The tool creates a timestamped folder inside Output/ containing:

| File Type | Description |
| :---- | :---- |
| **\_GS.mat** | Gridded Surface data (x, y, z) specifically formatted for **Simscape Multibody** Infinite Plane/Grid blocks. |
| **\_all.mat** | Complete workspace save containing all structs (combined, track, local). |
| **\_abs.tif** | GeoTIFF of the terrain (Absolute Elevation). |
| **\_rel.tif** | GeoTIFF of the terrain (Relative to start point). |
| **Folders** | RoadRunner HD Map asset folders. |

## **📝 To-Do / Roadmap**

* [X] Refactor configuration logic to an explicit Object-Oriented `classdef TFBConfig` for safer MPPI iteration.
* [X] Create a dedicated Racing Line Optimization module (See companion project `2_DynamicRacingLineSolver`).
* [ ] Integration with OpenDEM for higher resolution data (Germany).  
* \[ \] Add road markings (Chicanes, Edges) to RoadRunner export.  
* \[X\] Create a native Simscape Multibody "Spline Track" visualization.  
* \[ \] Create a Simulink 3D Animation (SL3D) version of the road.

## **👤 Author**

**Jan Janse van Rensburg** \- Product Specialist, Simscape Multibody (MathWorks).

jjansev@mathworks.com