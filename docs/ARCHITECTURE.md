# Architecture

## Product boundary

RIGOR has four separate data classes:

1. **Source observations:** bundled CSVs and published reference tables, kept with source, date and licence.
2. **Calculated models:** deterministic equations in the local ScienceAdapter.
3. **Visual apparatus:** schematic 3D geometry used to orient the learner; not scientific evidence.
4. **Experiment capsule:** schema-versioned JSON protocol for blind replication; never serialises original prediction or outcome.

## Application layers

- AppRoot owns desktop/headset mode, persistent XROrigin/XRCamera/controllers, and world-space SubViewport panel.
- Dashboard owns searching and discipline filtering across the mission catalogue.
- MissionDefinition carries metadata, evidence labels, source labels and parameter schemas.
- LabEnvironment creates the common apparatus stage and delegates domain-specific scene construction to EvidenceApparatus.
- ExperimentHUD handles validated parameter controls, hypothesis lock, run, capsule import/export, result metrics and assumptions.
- ExperimentChart draws calculated and reference series in separate panels, including source scatter points and source-reported standard-deviation bars.
- ScienceAdapter owns calculations, filtering, data ingestion and output metadata; the renderer does not determine scientific values. Astronomy reads the dated NASA PSCompPars CSV snapshot; electrochemistry reads original source battery columns and rejects unavailable combinations.
- CapsuleManager validates blind protocols, reads/writes local JSON, and compares common numeric metrics for independent replication.

## Domain adapters

| Mission ID | Domain | Primary result |
|---|---|---|
| pendulum | Physics | AGM finite-amplitude period and RK4 motion; separate PASCO sensor data |
| beam | Engineering | Euler–Bernoulli static deflection; separate cantilever acceleration evidence |
| reaction_landscape | Chemistry | NIST acetaldehyde shock-tube Arrhenius expression and fit-derived table |
| diffusion | Biophysics | Fickian concentration profile; separate Alexa 647 coefficient measurements |
| climate_co2 | Climate science | NOAA monthly MLO and global marine-surface observation analysis |
| earthquake_catalog | Geoscience | USGS ComCat-derived event filters, annual counts and global epicentres |
| openflume_piv | Hydraulics | Brown University OpenFlume measured PIV profiles and reported standard deviations |
| exoplanet_population | Astronomy | NASA PSCompPars population filters, radius/orbital-period scatter and 3D catalogue index |
| battery_ocv | Electrochemistry | Measured OCV trace selector, opposite-conditioning comparison and source-derived voltage metrics |

## Headset rendering

The dashboard and lab HUD are Control-based views. Desktop mode mounts them in a CanvasLayer; headset mode reparents the active view into a SubViewport shown on a world-space quad. Left/right XRController3D pointer rays map hits to viewport coordinates and inject input events. The apparatus remains a separate 3D scene.

## Offline and privacy

- No server, login or remote AI is required for the experiment workflow.
- Source CSVs and scientific calculations run locally.
- Blind capsules contain mission, numeric parameters, schema version and creation timestamp only.
- No learner account identifier, location, remote telemetry or original prediction/outcome is embedded in a capsule.

## Performance

- Charts downsample high-volume source series for visualisation while retaining the original bundled source CSV for analysis/provenance.
- The seismology globe uses a MultiMesh for event markers. The astronomy atlas uses actual archive records with explicitly schematic log-space placement; the electrochemistry stage displays all eight source cells and highlights the selected one.
- Standalone XR is targeted with low-cost geometry and materials.
- The Android Compatibility renderer is an initial platform preset, not a claim of universal headset compatibility. Validate on actual device.
