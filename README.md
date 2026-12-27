# RIGOR XR
**Scientific Discovery & Reproducibility Lab**

[![Validation and platform builds](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

RIGOR XR is a local-first, evidence-centred virtual lab for **Windows desktop and Android OpenXR headsets**. It is designed around one competition differentiator: learners predict first, inspect authentic evidence, run an explicitly documented model or source-data investigation, and pass a blind protocol to another learner for independent replication.

**Predict → Experiment → Inspect evidence → Export blind protocol → Independently replicate.**

## The seven evidence tracks

| Discipline | Mission | What is actually included |
|---|---|---|
| Physics | **Beyond the small-angle rule** | Exact finite-amplitude pendulum period (elliptic integral), RK4 trajectory, and an unchanged 6,000-row PASCO sensor trace from an openly licensed university-lab dataset. |
| Engineering | **Stiffness, load & real vibration** | Euler–Bernoulli simply-supported beam deflection plus a separate 29,440-sample measured cantilever acceleration trace. The two beam configurations are deliberately not claimed to validate one another. |
| Chemistry | **Thermal decomposition kinetics** | NIST record 2008BEN/STR6120-6124:2, direct shock-tube measurement of acetaldehyde decomposition, Arrhenius fit, and 17 NIST table values clearly labelled as calculated from that fit. |
| Biophysics | **Diffusion across a gradient** | Analytical Fickian diffusion profile and three published Alexa 647 diffusion coefficients with their source-reported uncertainties from a CC BY 4.0 confocal study. |
| Climate science | **The Keeling curve & global CO₂** | NOAA monthly Mauna Loa observations and the separate NOAA global marine-surface monthly mean series. Baseline-year analysis is calculated from the source observations; no forecast is generated. |
| Geoscience | **The global seismic record** | A CC BY 4.0 snapshot of 14,477 real global M6+ catalogue events derived from USGS ComCat, filtered by year/magnitude and displayed on a 3D globe. |
| Hydraulics | **OpenFlume PIV flow profiles** | Seven Brown University OpenFlume particle-image-velocimetry (PIV) profiles, 58 measured horizontal-velocity observations per condition, including the original standard deviations. |

### Evidence integrity: measurements are not made-up outputs

- Every included sensor trace, catalogue record and measured coefficient is taken from a named source dataset.
- Source CSVs are preserved or transformed only as explicitly documented in the adjacent dataset README.
- Model curves are deterministic calculations from stated equations. They are not labelled as physical measurements.
- NIST's tabulated reaction-rate values are **calculated from the NIST experimental Arrhenius expression**, not independent detector readings.
- NOAA's monthly MLO and global records are distinct products. Negative sentinel values are missing/quality metadata, not zero concentration.
- USGS catalogue records are observations, not an earthquake prediction system.
- OpenFlume's source profiles do not include a physical coordinate column. The app labels the horizontal axis as source sample order, not depth or distance.
- The 3D apparatus is a schematic teaching visual, labelled as such. It is not a fake photograph or a claimed scan of a laboratory instrument.

## What is built

- Responsive mission atlas with search and discipline filter.
- Seven evidence-aware mission cards with source and licence labels.
- Mission-specific 3D apparatus: pendulum, beam, reaction kinetics rig, diffusion chamber, NOAA observational display, earthquake globe and open-channel flume.
- Experiment controls with validated sliders and dropdown source selectors.
- Mandatory prediction lock before run.
- Readable result summary, key measurements, assumptions and source-boundary notes.
- Separate calculated/reference chart panels, source markers and standard-deviation bars.
- Interactive seismology filters and actual event markers on the 3D globe.
- Blind protocol JSON export/import across all seven mission IDs.
- Local scientific calculations and offline source-data loading; no cloud, login or remote-AI requirement.
- Windows x86_64 export and generic Android ARM64 OpenXR debug APK export pipeline.

## Get the application outputs

Open the [GitHub Actions runs](https://github.com/kv-creates/rigor-xr/actions) and select the latest successful run. Download these two artifacts from the run's **Artifacts** section:

- **RIGOR-XR-Windows-x86_64** — unzip it, keep RIGOR-XR.exe and RIGOR-XR.pck together, then double-click RIGOR-XR.exe.
- **RIGOR-XR-Android-OpenXR-ARM64-debug** — unzip it and install RIGOR-XR.apk on an ARM64 Android/OpenXR headset.

Android installation using ADB:

    adb install -r RIGOR-XR.apk

This is a generic OpenXR debug APK, not a vendor-store release. Its signature, package ID, ARM64 Godot runtime library and included OpenXR action map are checked in CI. Physical launch, tracking, comfort, thermals and frame rate still require a real headset.

## Run from source

1. Install **Godot 4.8.0 Standard** and matching export templates.
2. Clone the repository:

       git clone https://github.com/kv-creates/rigor-xr.git

3. Open Godot Project Manager.
4. Select **Import**, choose the cloned repository folder, and open project.godot.
5. Press **F6/F5** to run the project.
6. Choose one of the seven tracks and open the lab.
7. Enter a prediction and lock it before pressing Run experiment.
8. Export a blind protocol to pass the experiment setup to another learner.

The Windows desktop app runs without an OpenXR runtime. Headset mode is activated from the dashboard when a compatible runtime is present.

## Visual evidence outputs

The GitHub Actions pipeline also publishes **RIGOR-XR-Real-Data-Preview-Pack**. It contains seven PNG charts and a PDF report rendered directly from the committed source CSVs and tables. These are authentic source-data visualisations; they are not fake sensor images, AI art, or screenshots of the running Godot app. The current application builds its interactive 3D apparatus at runtime.

Download the preview pack from the same successful Actions run as the Windows and Android artifacts.

## Visual evidence outputs

The GitHub Actions pipeline publishes **RIGOR-XR-Real-Data-Preview-Pack**: seven PNG charts and a landscape PDF rendered directly from the committed source CSVs and tables. These are source-faithful data previews, not fake sensor images or screenshots of the Godot app.

A separate **RIGOR-XR-Desktop-App-Screenshots** artifact runs the actual Godot desktop app under a virtual display and captures the dashboard plus all seven mission workspaces. These are desktop UI captures, not headset-camera footage.

Download both visual evidence artifacts from the same successful Actions run as the Windows and Android build artifacts.

## Validation

Run the automated suite locally:

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

CI checks seven mission entries, analytical reference values, real source files and row counts, NIST and diffusion source values, NOAA calculations, earthquake filtering, PIV observations and uncertainties, capsule JSON round-trip, headset rig construction and navigation.

## Documentation and source provenance

- [Scientific models, measurements and validation](docs/SCIENTIFIC_MODELS.md)
- [Open data register and provenance](docs/OPEN_DATA_SOURCES.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Step-by-step learner guide](docs/USER_GUIDE.md)
- [Experiment capsule schema](docs/EXPERIMENT_CAPSULES.md)
- [Windows and Android OpenXR build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release gates](docs/QA_RELEASE.md)
- [Science/runtime integration contract](docs/TEAM_INTEGRATION.md)
- [Third-party notices and licences](THIRD_PARTY_NOTICES.md)
- [Pendulum dataset](data/experimental/pendulum/README.md)
- [Cantilever beam dataset](data/experimental/beam/README.md)
- [Chemistry NIST record](data/experimental/chemistry/README.md)
- [Measured diffusion coefficients](data/experimental/diffusion/README.md)
- [NOAA CO₂ records](data/experimental/environment/README.md)
- [USGS earthquake catalogue](data/experimental/geoscience/README.md)
- [OpenFlume PIV measurements](data/experimental/hydraulics/README.md)

## Licences

Original RIGOR application code is MIT licensed. Third-party data retain their own separate Apache-2.0, CC BY-SA 4.0, CC BY 4.0, CC0 1.0 and NIST source terms. See THIRD_PARTY_NOTICES.md before redistributing the combined repository or data extracts.
