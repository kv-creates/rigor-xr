# Third-party notices

## Godot Engine

RIGOR XR is built with the Godot Engine, available under the MIT License. Official project: https://godotengine.org/. The engine is not vendored; install the official editor and export templates separately.

## Damped Pendulum Dataset

The included data/experimental/pendulum/len1_cond1_1.csv is from Enze Xu et al., Damped Pendulum Dataset: https://github.com/EnzeXu/Damped_Pendulum_Dataset. The upstream project is licensed under Apache License 2.0. Its complete licence text is included under data/experimental/pendulum/LICENSE-APACHE-2.0.txt.

## Cantilever-beam vibration data

The included data/experimental/beam/cantilever_acceleration_downsampled.csv is a uniform 40:1 row-selected derivative from Austin Downey / ARTS Laboratory contributors, Vibration data for cantilever beam: https://github.com/ARTS-Laboratory/dataset-free-vibration-of-cantilever-beam. Upstream licence: Creative Commons Attribution-ShareAlike 4.0 International. The full licence is included under data/experimental/beam/LICENSE-CC-BY-SA-4.0.txt. The reduced CSV remains under CC BY-SA 4.0.

## Diffusion-coefficient reference values

The file data/experimental/diffusion/measured_alexa647_coefficients.csv transcribes three measured diffusion coefficients and their uncertainties from Table 1 of Bathe-Peters et al. (2020), “Linescan microscopy data to extract diffusion coefficient of a fluorescent species using a commercial confocal microscope,” Data in Brief 29, 105063, DOI 10.1016/j.dib.2019.105063. The open-access article is CC BY 4.0. Attribution and data semantics are documented beside the CSV.

## NOAA atmospheric CO₂ observations

The NOAA Global Monitoring Laboratory files under data/experimental/environment/ are U.S. Government observational works identified by NOAA as CC0 1.0/public-domain data. Cite NOAA GML and contributing agencies using the adjacent README. Source: https://gml.noaa.gov/ccgg/trends/. The included CSVs are preserved source snapshots; do not attribute the NOAA data to RIGOR.

## USGS ComCat-derived earthquake catalogue

The file data/experimental/geoscience/usgs_world_m6_plus_since_1900.csv comes from Live Atlas, “USGS Earthquake Catalogs In CSV”: https://github.com/liveatlasearth/earthquake-catalogs. The catalogue project is licensed under Creative Commons Attribution 4.0 International. The full upstream licence is included as LICENSE-CC-BY-4.0.txt. The authoritative event database is USGS ComCat/FDSN: https://earthquake.usgs.gov/fdsnws/event/1/.

## OpenFlume PIV measurements

The file data/experimental/hydraulics/openflume_piv_speed_profiles.csv concatenates measured PIV profiles from Brown University Harris Lab OpenFlume: https://github.com/harrislab-brown/OpenFlume. The upstream project data are Creative Commons Attribution-ShareAlike 4.0 International. The full licence is included as LICENSE-CC-BY-SA-4.0.txt. The derived concatenated data remain under CC BY-SA 4.0.

## NIST Chemical Kinetics Database

The chemistry mission uses NIST Chemical Kinetics Database record 2008BEN/STR6120-6124:2: https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2. It includes the source-reported Arrhenius parameters and only 17 table values explicitly labelled by NIST as calculated from the experimental expression. RIGOR does not mirror the NIST database. Consult NIST usage terms before redistributing larger extracts.

## OpenXR action map

The file openxr_action_map.tres is copied unchanged from GodotVR/godot-xr-tools tag 4.5.2, commit 6366586be10484c7affd21685a279d7d71b74437: https://github.com/GodotVR/godot-xr-tools. The upstream code is MIT licensed. The custom controller pointer and viewport bridge are original RIGOR code.

## Original RIGOR assets and licence separation

The apparatus is built from native Godot primitives at runtime; no stock/photographic image pack or proprietary 3D asset pack is bundled. Original RIGOR source code and documentation are MIT licensed. That root MIT licence does not replace third-party Apache-2.0, CC BY-SA 4.0, CC BY 4.0, CC0 1.0 or NIST source terms listed above. Preserve each source's attribution and ShareAlike obligations when redistributing the combined data.


## NASA Exoplanet Archive population snapshot

The file data/experimental/astronomy/nasa_pscomppars_2026-11-03.csv contains a selected extract from the NASA Exoplanet Archive Planetary Systems Composite Parameters (PSCompPars) table. Source portal: https://exoplanetarchive.ipac.caltech.edu/. Snapshot date, exact query, retained fields, source row count and scientific cautions are documented in the adjacent README. RIGOR does not redistribute NASA website code or assets. Because PSCompPars compiles parameters across published sources, consult the individual source references when using a planet's parameters scientifically. No unsupported blanket CC0 declaration is made for the compiled literature values.

## Battery open-circuit-voltage relaxation dataset

The 16 files under data/experimental/electrochemistry/ are the original CSV data files from Voicila et al., *24-hour raw OCV relaxation dataset for rechargeable batteries with different chemistries*, IEEE DataPort v1, DOI 10.21227/651q-8v82. Authors: Iulian-Teodor Voicila, Bogdan-Adrian Enache, Irina Vilciu, and George-Calin Seritan, National University of Science and Technology POLITEHNICA Bucharest. The dataset is CC BY 4.0; full licence text is included as LICENSE-CC-BY-4.0.txt. Source values are included unchanged. Preserve attribution to the authors, DOI and licence when redistributing.

## Original Reaction Kinetics room shell

The initial architectural shell model in `assets/models/reaction_kinetics/reaction_room_shell.glb` is original RIGOR XR geometry generated from `tools/blender/build_reaction_kinetics_shell.py`. It does not incorporate third-party models, textures, or audio. The shell source and model are covered by the repository's MIT licence. The separately authored tile material uses a procedural colour treatment and is not sourced from a texture library. Third-party laboratory props, glassware, instruments, and audio have not yet been added; each will be listed here individually only after its source and licence are verified.

