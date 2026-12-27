# RIGOR XR

**Scientific Discovery & Reproducibility Lab** — a local-first desktop and OpenXR learning environment built around transparent scientific models, published experimental evidence, and blind replication.

[![Validate Godot project](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

## Product workflow

1. **Predict** — record and lock a learner hypothesis before running.
2. **Experiment** — adjust documented parameters and execute the local scientific model.
3. **Interrogate** — inspect plotted output, units, model assumptions, and limitations.
4. **Hand over** — export a portable **blind protocol capsule** containing the mission and parameters, but not the original learner's prediction or result.
5. **Replicate** — another learner imports the protocol, makes their own prediction, and independently reruns it.

RIGOR is designed so the scientific model is independent from the renderer and headset runtime. It requires no account, cloud service, network connection, or remote AI service.

## Mission atlas

| Mission | Quantitative model | Evidence / boundary |
|---|---|---|
| Physics — pendulum | Exact finite-amplitude period via complete elliptic integral (AGM) and RK4 trajectory | Includes a 6,000-row real sensor dataset from a published university laboratory experiment (Apache-2.0). |
| Engineering — beam | Euler–Bernoulli simply supported beam with central point load | Transparent closed-form solution; educational linear-elastic assumptions, not a structural safety tool. |
| Chemistry — reaction landscape | NIST-recorded Arrhenius rate expression for O₂ + H → OH + O, from a shock-tube study | Real named high-temperature gas-phase reaction; NIST table markers are calculated from the same fitted expression, not independent raw measurements. |
| Biology — diffusion | Analytical Fourier-series solution of 1D Fickian diffusion with no-flux boundaries | Deterministic continuum transport model, not fabricated particle observations or clinical data. |

**No simulated value is presented as an experimental measurement.** The only included experimental trace is the source CSV attributed in data/experimental/pendulum/README.md. Other missions are openly identified as mathematical teaching models; their outputs are calculated from equations, not invented sensor data.

## What is in this repository

- Godot 4.8 project shell, desktop dashboard, mission atlas, and experiment workspace.
- Four deterministic local science models with parameter validation and documented assumptions.
- Actual open-licensed pendulum sensor data and its original Apache-2.0 licence.
- Data-driven result plots; real measured trace and calculated model are drawn in separate panels.
- Blind protocol export/import using versioned JSON capsules.
- Automated checks for model reference values, invalid inputs, dataset integrity, capsule privacy/schema, app boot, and mission navigation.
- Windows desktop and Android OpenXR export and device acceptance guides.

## Run locally

1. Install **Godot 4.8.0 Standard** and matching export templates.
2. Clone this repository with submodules: git clone --recurse-submodules https://github.com/kv-creates/rigor-xr.git\n3. Import project.godot.
4. Press F5.
5. Open a mission, enter a prediction, lock it, and run the experiment.
6. Export a blind protocol. Another learner can open the same mission and import the JSON capsule.

The current desktop shell and science models work offline. The headset UI is rendered on a world-space 3D panel with controller laser pointers for direct UI interaction, using the pinned official Godot XR Tools addon. The 3D apparatus views are intentionally labelled **schematic / not to scale**; they are procedural representations, not photographs or claimed 3D scans. They are not used as scientific evidence.

## Build targets

- **Windows:** use the Godot Windows Desktop export preset after configuring matching export templates.
- **Android headset:** configure OpenJDK 17, Android Studio/SDK, an Android OpenXR export preset, and the target headset runtime/vendor feature set. Renderer choice must be tested on the actual device; see docs/BUILD_WINDOWS_ANDROID.md.

GitHub Actions exports a Windows x86_64 build artifact after the automated smoke suite passes. A desktop CI pass does not certify an Android APK. GitHub Actions also exports a generic Android OpenXR ARM64 debug APK when the Android SDK/JDK and export templates are available. The debug APK uses the standard debug signing configuration. No signed APK or headset compatibility claim is published until the APK is exported and tested on the target headset.

## Validation

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

GitHub Actions runs these checks on pushes and pull requests. The tests validate numerical reference cases, real dataset ingestion, capsule schema/privacy, application startup, all four mission entries, and return navigation.

## Documentation

- Architecture: docs/ARCHITECTURE.md
- Scientific models and validation: docs/SCIENTIFIC_MODELS.md
- Experimental data provenance and licence: data/experimental/pendulum/README.md
- Windows and Android OpenXR build guide: docs/BUILD_WINDOWS_ANDROID.md
- Experiment capsule format: docs/EXPERIMENT_CAPSULES.md
- XR and science integration: docs/TEAM_INTEGRATION.md
- QA and release gates: docs/QA_RELEASE.md
- Open scientific data sources and licensing: docs/OPEN_DATA_SOURCES.md
- Third-party notices: THIRD_PARTY_NOTICES.md

## Open source and licensing

RIGOR XR source code and original documentation: **MIT License**. Third-party data retains its own licence and attribution. The included pendulum dataset is licensed under **Apache License 2.0**, reproduced in data/experimental/pendulum/LICENSE-APACHE-2.0.txt. See THIRD_PARTY_NOTICES.md.

The OpenXR action map is adapted unchanged from the official Godot XR Tools 4.5.2 repository under its MIT licence; the controller pointer and world-space UI bridge are original RIGOR code.


---

**Current implementation status:** scientific models, real pendulum reference data, blind protocol capsules, and desktop CI tests are integrated. Android headset interaction and physical-device export remain release gates.


The biology diffusion defaults use molecular/tissue-scale parameter bounds; the documented open microscopy datasets are references, not silently substituted observations.


**XR input:** Native OpenXR controllers point at a world-space 3D UI panel. A local ray-to-viewport bridge maps trigger presses into normal UI input, so the same dashboard and experiment controls work on desktop and in a headset.


The OpenXR rig and pointer scenes are included in the automated headless scene-construction tests; physical controller tracking and trigger behaviour remain target-headset checks.


No Git submodules are required; the OpenXR action map is included in the repository.

**Build pipeline:** Windows x86_64 export is generated by CI after the automated science/XR UI test suite. The Android OpenXR Generic preset is included for ARM64 debug APK exports; physical headset verification remains a separate gate.


CI release artifacts are built only after the headless validation job passes. The Android job creates a generic ARM64 OpenXR debug APK; it does not substitute for installation and runtime testing on a physical headset.


Chemistry mission update: the former conceptual energy-profile placeholder has been replaced with a cited NIST reaction-kinetics record and its published Arrhenius fit; the mission's limits and source-data provenance are documented.


Android export uses the project's ETC2/ASTC import setting and a generic ARM64 OpenXR preset. Windows export runs on the Linux CI runner using Godot's Windows export template, then verifies the executable exists before upload.


Release validation also checks the Android APK signature, application package ID, ARM64 Godot runtime library, and bundled OpenXR action map; both platform artifacts include SHA-256 checksums.


The blind-protocol picker is embedded inside the shared HUD so it can follow the UI when reparented between the desktop canvas and headset SubViewport.


The capsule file picker is instantiated after mission configuration so the HUD rebuild cannot discard it.


The automated suite verifies the capsule picker by checking its runtime node reference and parent rather than assuming a generated node name.
