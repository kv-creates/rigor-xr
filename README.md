# RIGOR XR
**Scientific Discovery & Reproducibility Lab**

[![Validation and platform builds](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

RIGOR XR is a local-first, evidence-centred virtual lab for **Windows desktop and Android OpenXR headsets**. Learners predict, interact with scientific models or authentic source observations, inspect provenance and uncertainty, then pass a blind protocol to another learner for independent replication.

**Predict → Experiment → Inspect evidence → Export blind protocol → Independently replicate.**

## Nine evidence tracks

| Discipline | Mission | Scientific basis and what is actually included |
|---|---|---|
| Physics | **Beyond the small-angle rule** | Exact finite-amplitude pendulum period via the complete elliptic integral, RK4 trajectory, and the unchanged 6,000-row PASCO rotary-sensor trace. |
| Engineering | **Stiffness, load & real vibration** | Euler–Bernoulli simply-supported beam deflection plus a separate 29,440-sample measured cantilever acceleration trace. These are different experiments and are not treated as direct validation of each other. |
| Chemistry | **Thermal decomposition kinetics** | NIST acetaldehyde shock-tube experiment, published Arrhenius fit, and 17 NIST table values explicitly labelled as calculated from that fit. |
| Biophysics | **Diffusion across a gradient** | Analytical 1D Fickian concentration profile plus three published Alexa 647 diffusion coefficients with source-reported standard deviations. |
| Climate science | **The Keeling curve & global CO₂** | NOAA monthly Mauna Loa observations, its separate deseasonalized trend, and the global marine-surface monthly mean. No forecast is generated. |
| Geoscience | **The global seismic record** | 14,477 real global M6+ events from a USGS ComCat-derived CC BY 4.0 catalogue snapshot, filtered and mapped on a 3D globe. |
| Hydraulics | **OpenFlume PIV flow profiles** | Seven Brown University OpenFlume particle-image-velocimetry profiles, each with 58 measured horizontal velocities and source-reported standard deviations. |
| Astronomy | **The confirmed exoplanet population** | 6,451 confirmed-planet records from the NASA Exoplanet Archive PSCompPars snapshot. Explore discovery method, year, radius and orbital period, with a 3D catalogue index built from actual planet rows. |
| Electrochemistry | **Battery chemistry & 24-hour OCV relaxation** | All 30 measured voltage-relaxation traces from eight real cells and six chemistries, sampled every minute for 24 hours. Same-cell charge/discharge comparisons are shown where both measured traces exist. |

## Evidence integrity

- Measurements, catalogue records, calculated models and schematic geometry are separate data classes.
- No fabricated sensor trace is presented as a measured experiment.
- Pendulum, cantilever and 16 battery OCV CSVs are preserved with their source values and provenance. The cantilever file is a documented 40:1 row selection, not a synthetic reconstruction.
- NIST's reaction-rate table is explicitly labelled as calculated from the experimental Arrhenius fit, not as independent detector readings.
- NASA's planet snapshot is dated **3 November 2026**, not live. PSCompPars is a composite population table; parameters for one planet may originate from different literature references and need not form one self-consistent system solution.
- NOAA's Mauna Loa station record and global marine-surface record are distinct products.
- Earthquake catalogue counts are observations, not predictions.
- OpenFlume has no physical coordinate column. The plotted horizontal axis is source row order, not channel depth.
- Battery SOC combinations absent from the original source files are rejected. The application does not fill gaps with generated or interpolated voltage traces.
- The procedural 3D lab apparatus is a schematic visual aid, labelled as such. The exoplanet 3D atlas uses log-spaced visual placement and non-physical planet sizes; it is not an orbital-mechanics simulation.

## What is built

- Searchable nine-mission atlas with discipline filtering and source/evidence labels.
- Two-column responsive desktop UI and the same experiment controls rendered on a world-space headset panel.
- Mission-specific 3D apparatus for each domain, including an earthquake globe, planetary catalogue atlas, and eight-cell electrochemistry array.
- Source-aware parameter controls, including human-readable dropdowns for catalogue methods, battery cell, conditioning and recorded SOC levels.
- Mandatory prediction lock before experiment execution.
- Key metrics, explicit units, assumptions, provenance and limitations.
- Separate primary and reference charts, scatter markers, additional source series and standard-deviation error bars.
- Blind protocol JSON export/import. Capsules contain the mission and parameters, not the original prediction or result.
- Offline scientific/data workflow; no login, remote AI, telemetry backend or network connection is required to run a mission.
- Godot 4.8 project, Windows x86_64 and generic Android ARM64 OpenXR export presets, automated CI builds and screenshot capture.

## Download and run the application

1. Open the [GitHub Actions page](https://github.com/kv-creates/rigor-xr/actions).
2. Open the latest successful **Validate and build RIGOR XR** workflow run.
3. Download `RIGOR-XR-Windows-x86_64` or `RIGOR-XR-Android-OpenXR-ARM64-debug` from the Artifacts section.
4. Extract the ZIP. On Windows, keep `RIGOR-XR.exe` and `RIGOR-XR.pck` in the same directory, then double-click the EXE.
5. On an Android headset, enable developer mode/USB debugging and install the APK with `adb install -r RIGOR-XR.apk`. Launch the app, select **Enter headset mode**, then point a controller laser at the UI and press the trigger.

The Android build is a generic ARM64 OpenXR debug APK, not a headset-vendor store release. CI verifies the APK signature, package ID, ARM64 native runtime library and OpenXR action map. It cannot certify physical tracking, comfort, thermals or frame rate. Those must be checked on the actual target headset.

## See what the application produces

The successful CI workflow uploads separate artifacts:

- **Desktop app screenshots:** dashboard plus each of the nine mission workspaces. These are actual rendered Godot application captures, not illustrative mockups.
- **Real-data preview pack:** source-faithful PNG charts for the measurement/catalogue datasets plus a multi-page PDF contact report. These are data visualisations, not application screenshots.
- **Windows build:** executable, PCK and SHA-256 manifest.
- **Android build:** debug APK and SHA-256 file.

No screenshot or chart is passed off as physical-headset footage. The headset must be tested on a real device.

## Run from source

1. Install **Godot 4.8.0 Standard** and matching export templates.
2. Clone this repository:

       git clone https://github.com/kv-creates/rigor-xr.git

3. Import `project.godot` in Godot and press **F5**.

Local validation:

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

The smoke suite checks the nine mission paths, reference calculations, source row integrity, filters, source comparison semantics, capsule round-trip and application navigation. The CI screenshot job also opens and captures each mission after running its default experiment.

## Documentation

- [Learner quick-start](docs/USER_GUIDE.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Scientific models and validation](docs/SCIENTIFIC_MODELS.md)
- [Open-data register and provenance](docs/OPEN_DATA_SOURCES.md)
- [Pendulum dataset](data/experimental/pendulum/README.md)
- [Cantilever beam dataset](data/experimental/beam/README.md)
- [Chemistry NIST record](data/experimental/chemistry/README.md)
- [Diffusion measurements](data/experimental/diffusion/README.md)
- [NOAA CO₂ records](data/experimental/environment/README.md)
- [USGS earthquake catalogue](data/experimental/geoscience/README.md)
- [OpenFlume PIV measurements](data/experimental/hydraulics/README.md)
- [NASA Exoplanet Archive snapshot](data/experimental/astronomy/README.md)
- [Battery OCV measurements](data/experimental/electrochemistry/README.md)
- [Experiment capsule schema](docs/EXPERIMENT_CAPSULES.md)
- [Windows and Android OpenXR build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release gates](docs/QA_RELEASE.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## Licences

Original RIGOR application code and documentation are MIT licensed. Third-party datasets retain their own Apache-2.0, CC BY-SA 4.0, CC BY 4.0, CC0 1.0, NASA public-data and NIST source terms. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) before redistributing a combined copy.
