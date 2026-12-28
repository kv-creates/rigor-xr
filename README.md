# RIGOR XR
**The Scientific Discovery & Reproducibility Campus**

[![Validation and builds](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

RIGOR XR is a local-first, multi-room scientific exploration environment for Windows desktop and Android OpenXR headsets. It is designed around a different workflow from a chart dashboard: enter a research campus, physically reach a specialist lab, operate its stations and apparatus, compare a prediction with source evidence, then hand a blind protocol to another learner for independent replication.

**Explore → Operate → Predict → Experiment → Inspect evidence → Replicate.**

## The research campus

The default scene is a 3D campus atrium and specialist-lab corridor, not a mission-selection screen. Nine discipline rooms have physical entrances, room-specific identity, lighting, set dressing, and a navigable interior.

Inside each lab:
- **Instrument console** — access the experiment workspace and operate its parameter controls.
- **Calibration bay** — choose a named, source-bounded scenario from the scenario deck or adjust the controls manually.
- **Evidence archive** — inspect the source, evidence class, latest result, assumptions, and model/data limitations.
- **Replication vault** — use blind protocol export/import to pass the experiment to another learner.

The experiment HUD remains a compact instrument panel. It is not intended to replace the 3D lab with full-screen charts. The room, apparatus, and interaction stations remain the primary environment; plots and metrics are supporting evidence.

## Nine specialist laboratories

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

## Evidence integrity

- Source observations, calculated scientific models, schematic apparatus and experiment protocols are separate data classes.
- No fabricated sensor readings are presented as laboratory measurements.
- The PASCO pendulum CSV is included unchanged under Apache-2.0.
- The cantilever beam trace is a documented 40:1 row selection of real measured acceleration data under CC BY-SA 4.0. Its different support condition is stated.
- The Alexa 647 coefficients and uncertainty are transcribed from a CC BY 4.0 paper table.
- NIST rate-table markers are labelled as calculated from the reported experimental Arrhenius fit, not independent raw detector readings.
- NOAA products are distinct time series; USGS records are observations; OpenFlume row order is not claimed as physical depth; NASA's dated composite parameters are not treated as a single self-consistent solution.
- Calculated beam deflection and Fickian concentration columns are visual explanations of model outputs, not simulated detector data.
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

CI covers source data, reference calculations, all scenario presets, campus creation, nine door areas, first-person player and camera, lab station construction, apparatus, prediction lock, scenario changes, capsule import/export, XR pointer/teleport creation, navigation back to campus and screenshots.

The visual evidence workflow produces separate source-data charts and a landscape PDF. The application screenshot job launches the real Godot desktop app and captures the campus, mission directory and each lab.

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

## EDU-01 product redesign (proposal branch)

The current application is a scientific evidence prototype. The proposed next product direction is an evidence-to-action learning platform: spatial investigation, consequential intervention, transparent scientific modelling, reasoning assessment and blind transfer.

Design and research documents on the `redesign/edu01-experiential-platform` branch:
- [Market, competitor and hackathon-winner research](docs/PRODUCT_RESEARCH_EDU01.md)
- [Product blueprint and MONSOON CITY flagship mission](docs/PRODUCT_BLUEPRINT_EDU01.md)
- [Implementation and verification roadmap](docs/IMPLEMENTATION_ROADMAP_EDU01.md)
- [MONSOON CITY mission pack specification](content/packs/monsoon_city/mission.json)
- [Assessment rubric](content/packs/monsoon_city/rubric.json)
- [Candidate data-source manifest](content/packs/monsoon_city/sources.json)

**Important status boundary:** these documents and JSON files are design specifications on a separate branch. They do not mean the MONSOON CITY runtime, runoff simulation, teacher dashboard, handheld AR, or physical headset acceptance tests have been implemented. Candidate datasets must be verified for exact licence, coverage and redistribution before bundling.
