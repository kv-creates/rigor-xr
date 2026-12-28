# RIGOR XR
**The Evidence-First Experiential Science Studio**

[![Validation and builds](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

RIGOR XR is a local-first, multi-room scientific investigation environment for Windows desktop and Android OpenXR headsets. A responsive expedition dashboard opens the experience; learners can then enter a navigable 3D research campus, operate specialist apparatus, compare a locked prediction with measured or modelled evidence, and export a reproducible record of the investigation.

**Discover → Question → Set conditions → Predict → Run → Explain → Preserve evidence.**

## The expedition dashboard and research campus

The app opens on an editorial-style mission directory with live counts, topic search, discipline filtering and evidence-first mission cards. The 3D campus remains a first-class exploration space with physical entrances, room-specific lighting, set dressing and navigable interiors. Ten investigation rooms are available; nine interrogate source-backed datasets or established scientific models, while MONSOON CITY is a clearly labelled schematic teaching model.

Inside each lab:
- **Instrument console** — access the experiment workspace and operate its parameter controls.
- **Calibration bay** — choose a named, source-bounded scenario from the scenario deck or adjust the controls manually.
- **Evidence archive** — inspect the source, evidence class, latest result, assumptions, and model/data limitations.
- **Replication vault** — use blind protocol export/import to pass conditions to another learner, who must make a fresh prediction.
- **Evidence passport** — export the exact run conditions, locked prediction, result metrics, source label, model version and assumptions as paired JSON and readable text files.

The experiment HUD remains a compact instrument panel. It is not intended to replace the 3D lab with full-screen charts. The room, apparatus, and interaction stations remain the primary environment; plots and metrics are supporting evidence.

## Ten specialist laboratories and investigations

| Discipline | Laboratory | Scientific experience and evidence |
|---|---|---|
| Physics | **Pendulum dynamics** | Adjustable physical pendulum rig. The bob swings using the calculated finite-amplitude period and selected initial angle. Compare the small-angle approximation with the elliptic-integral solution and the separate 6,000-row PASCO rotary-sensor trace. |
| Engineering | **Beam mechanics** | Simply supported beam and central load. Eighteen beam segments visibly deflect from the Euler–Bernoulli result; a separately labelled real cantilever acceleration trace provides a second experiment for comparison, not false direct validation. |
| Chemistry | **Reaction kinetics** | NIST shock-tube reaction record. Temperature changes the Arrhenius result and reaction indicator; NIST's fit-derived table values remain clearly labelled as calculated from the published fit. |
| Biophysics | **Diffusion chamber** | A transparent chamber displays 41 columns driven by the calculated Fickian concentration profile. Published Alexa 647 diffusion coefficients with uncertainty remain a separate source panel. |
| Climate science | **Atmospheric CO₂ observatory** | Explore NOAA Mauna Loa monthly observations, the processed trend and the distinct global marine-surface record. The mission is observational analysis, not a climate forecast. |
| Geoscience | **Seismic globe** | Explore 14,477 USGS ComCat-derived magnitude-6+ event records on a 3D globe, filter time and magnitude, and inspect catalogue distribution. Not an earthquake prediction tool. |
| Hydraulics | **Open-channel flow laboratory** | Inspect seven Brown University OpenFlume PIV profiles with measured velocities and source-reported standard deviations. The horizontal axis remains explicitly sample order because the source has no physical coordinate column. |
| Astronomy | **Exoplanet archive** | Explore 6,451 confirmed planets in the NASA PSCompPars snapshot, filter discovery method/year/radius/period, and inspect a 3D catalogue atlas. The atlas is schematic, not a solar-system simulator. |
| Electrochemistry | **Battery diagnostics bay** | Inspect 30 measured 24-hour OCV traces across eight cells and six chemistries. Select cell, conditioning and recorded SOC; compare charge/discharge where the same source pair exists. Missing measurements are rejected, never filled with synthetic traces. |
| Environmental science | **MONSOON CITY** | Rework a schematic one-hectare neighbourhood for a storm. Compare rainfall, runoff, infiltration, green-infrastructure conversion, detention and drainage against a baseline; the 3D city and storage tank respond to the model. This is a transparent educational water-balance model, not a real location, calibrated flood forecast or engineering tool. |

## Evidence integrity

- Source observations, calculated scientific models, schematic apparatus and experiment protocols are separate data classes.
- No fabricated sensor readings are presented as laboratory measurements.
- The PASCO pendulum CSV is included unchanged under Apache-2.0.
- The cantilever beam trace is a documented 40:1 row selection of real measured acceleration data under CC BY-SA 4.0. Its different support condition is stated.
- The Alexa 647 coefficients and uncertainty are transcribed from a CC BY 4.0 paper table.
- NIST rate-table markers are labelled as calculated from the reported experimental Arrhenius fit, not independent raw detector readings.
- NOAA products are distinct time series; USGS records are observations; OpenFlume row order is not claimed as physical depth; NASA's dated composite parameters are not treated as a single self-consistent solution.
- Calculated beam deflection and Fickian concentration columns are visual explanations of model outputs, not simulated detector data.
- MONSOON CITY is explicitly labelled as a schematic one-hectare educational model. Its assumptions, water-balance terms, baseline comparison and limits are included in each run result.
- All procedural 3D apparatus are explicitly labelled schematic / not to scale. They are not claimed to be photos, scans or licensed 3D lab reconstructions.

## Desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Walk through the campus and lab |
| Shift | Sprint |
| Space | Step / jump |
| Hold right mouse button and move | Look around |
| E | Interact with the focused door or lab station |
| Tab | Open/close the mission directory |
| F1 | Open the field guide |
| Esc | Release the mouse cursor |

At the campus, aim at a labelled lab doorway and press E. Inside a lab, use E at the instrument console, evidence archive, calibration bay or replication vault. The scenario deck is also available in the experiment panel.

## OpenXR headset controls

- Enter headset mode using the mission-directory interface.
- Aim either controller's laser at the world-space UI panel and press the trigger.
- Aim a controller at a teleportable floor and press the trigger to teleport.
- Use the right controller's primary thumbstick for 30-degree snap turns.
- Controller rays can also activate lab doors and stations.

Teleport and snap turning are used instead of continuous artificial locomotion as a comfort-oriented starting point. Physical headset comfort and tracking must still be tested on the target device.

### Mixed-reality / passthrough

The lab HUD includes an **AR / Passthrough** control. It checks the active OpenXR runtime for passthrough support and compatible environment blend modes before attempting to enable it. When available, the virtual instrument stage is placed in front of the user and the virtual room shell is hidden.

This is a capability-dependent passthrough presentation, not a claim of persistent spatial anchors, room meshing, scene understanding or occlusion reconstruction. The generic Android APK does not bundle a headset-vendor passthrough extension; many devices will correctly report that passthrough is unavailable until their required OpenXR vendor extension and permissions are configured. The app must not pretend passthrough succeeded when the runtime rejects it.

## Download and run

1. Open [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions) and choose the latest successful **Validate and build RIGOR XR** run.
2. Download **RIGOR-XR-Windows-x86_64** or **RIGOR-XR-Android-OpenXR-ARM64-debug** from Artifacts.
3. Windows: extract the ZIP, keep `RIGOR-XR.exe` and `RIGOR-XR.pck` together, and launch the EXE.
4. Android: extract the debug package and install with `adb install -r RIGOR-XR.apk`, then launch through the headset app library.

The Android build is a generic ARM64 OpenXR debug APK, not a vendor-specific store release. CI verifies the exported APK structure and signature, but does not certify a physical headset.

## Automated verification

Run locally with Godot 4.8.0 Standard:

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

CI covers source data, reference calculations, all scenario presets, campus creation, ten door areas, first-person player and camera, lab station construction, domain-specific apparatus, prediction lock, scenario changes, blind protocol import/export, evidence-passport file export and validation, XR pointer/teleport creation, navigation back to campus and screenshots.

The visual evidence workflow produces separate source-data charts and a landscape PDF. The application screenshot job launches the real Godot desktop app and captures the expedition dashboard, research campus, mission directory and all ten lab workspaces.

## Documentation

- [Learner quick-start and controls](docs/USER_GUIDE.md)
- [Campus redesign and interaction design](docs/CAMPUS_EXPERIENCE.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Scientific models and validation](docs/SCIENTIFIC_MODELS.md)
- [Open-data register and provenance](docs/OPEN_DATA_SOURCES.md)
- [Experiment capsule schema](docs/EXPERIMENT_CAPSULES.md)
- [Windows and Android OpenXR build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release gates](docs/QA_RELEASE.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## Licensing

Original RIGOR XR source and documentation are MIT licensed. Third-party datasets retain their own Apache-2.0, CC BY-SA 4.0, CC BY 4.0, CC0 and source-specific terms. See THIRD_PARTY_NOTICES.md before redistribution.
