<div align="center">
  <h1>RIGOR: AFTERHOURS</h1>
  <p><strong>RESTORE THE INSTITUTE. PROVE THE SCIENCE.</strong></p>
  <p>A first-person science mystery where every powered wing is earned through experiment.</p>
  <p><img src="docs/screenshots/00-expedition-dashboard.png" alt="RIGOR: Afterhours learning dashboard" width="94%"></p>
  <p>
    <a href="#experience"><strong>Experience</strong></a> ·
    <a href="#chemistry-wing"><strong>Chemistry wing</strong></a> ·
    <a href="#screenshots"><strong>Screenshots</strong></a> ·
    <a href="#build-from-source"><strong>Build</strong></a> ·
    <a href="docs/ARCHITECTURE.md"><strong>Architecture</strong></a>
  </p>
  <p>
    <img src="https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg?branch=main" alt="Main branch CI status">
    <img src="https://img.shields.io/badge/Godot-4.8-478CBF?style=flat-square&logo=godotengine&logoColor=white" alt="Godot 4.8">
    <img src="https://img.shields.io/badge/Windows-x86__64-0078D4?style=flat-square&logo=windows&logoColor=white" alt="Windows x86 64">
    <img src="https://img.shields.io/badge/Android-OpenXR_ARM64-6B57FF?style=flat-square" alt="Android OpenXR ARM64">
    <img src="https://img.shields.io/badge/Mode-Local--first-2D9B79?style=flat-square" alt="Local first">
    <img src="https://img.shields.io/badge/License-MIT-2E8B57?style=flat-square" alt="MIT License">
  </p>
</div>

---

## Experience

**RIGOR: Afterhours is a first-person spatial science game built around doing, not just reading.** A science institute has gone dark. Explore its walkable campus, enter specialist laboratories, operate physical instruments and restore each wing by demonstrating that you understand the science inside it.

The project contains ten first-person science worlds, a walkable learning hub, desktop interaction, a generic Android OpenXR path and device-local learning progress. Scientific calculations and bundled source datasets run locally; a learner account or cloud service is not required.

### The experiment loop

1. Choose a world from the directory or enter its campus portal.
2. Explore the laboratory in first person.
3. Change conditions using the physical controls on the apparatus.
4. In the Chemistry wing, commit a prediction using the physical **RISE / FALL / SAME** pad before running the model.
5. Run the local scientific model and inspect the apparatus response.
6. Compare another condition and complete the optional Field Check.

Controls are part of the laboratory environment rather than a bank of HUD parameter sliders. Most worlds can be run directly; Chemistry deliberately requires a physical prediction commitment first.

## Chemistry wing

The Afterhours Chemistry wing is the first fully furnished mission rebuild. It is integrated into the live reaction-kinetics world rather than being a standalone room mock-up.

- **Reference-backed experiment:** a sealed, side-on acetaldehyde shock tube and an educational Arrhenius model based on the NIST 2008 Bentz / Striebel record. The supported fit range is 1250–1650 K.
- **Physical prediction gate:** three bench switches capture RISE, FALL or SAME before the model can run.
- **Separate sample-handling activity:** a grabbable beaker has a visible fill level, bubbles, tilt-responsive free surface, pour stream, draining and procedural audio. It is explicitly not the shock-tube reaction vessel.
- **PATCH repair station:** the original robot opens offline, rule-based misconception guidance. It is not a cloud chatbot.
- **Field Check:** three explanation questions and a 1700 K transfer case outside the fitted data range.
- **Persistent restoration:** a successful mastery check stores progress locally and restores the Chemistry wing relay on later visits.

The current Blender-authored room manifest verifies **32 unique model builders, 95 placed props and 193 exported mesh objects** in a 12 × 10 × 4 m room. These are asset-manifest counts, not a claim that 193 unique objects are independently interactive.


<p align="center">
  <strong>Furnished Chemistry Wing · runtime camera set</strong><br>
  <em>Three fixed views captured from the running Godot scene at 1600 × 1000.</em>
</p>
<p align="center">
  <img src="docs/screenshots/chemistry-lab-cam-a-entry-wide.png" alt="Chemistry Wing — entry-wide room view" width="32%">
  <img src="docs/screenshots/chemistry-lab-cam-b-hero-bench.png" alt="Chemistry Wing — close hero-bench apparatus view" width="32%">
  <img src="docs/screenshots/chemistry-lab-cam-c-opposite-corner.png" alt="Chemistry Wing — opposite-corner work-zone view" width="32%">
</p>

See [Chemistry Wing Implementation](docs/CHEMISTRY_WING.md) for the source model, interaction boundaries and automated evidence.

## Ten science worlds

| World | Discipline | Investigation |
|---|---|---|
| **City Under Rain** | Environmental science | Explore infiltration, hard surfaces, green infrastructure and detention storage in a schematic stormwater catchment. |
| **Bridge Builder** | Structural engineering | Change span, load and stiffness, then observe beam deflection. |
| **The Moving Swing** | Classical mechanics | Explore how rope length, release angle and gravity affect a finite-amplitude pendulum. |
| **Particle Playground** | Diffusion and life science | Change diffusivity and elapsed time to inspect a spreading concentration field. |
| **Chemistry Wing** | Chemistry | Investigate temperature-dependent reaction rates using a source-bounded Arrhenius model. |
| **The CO₂ Record** | Climate science | Compare bundled NOAA atmospheric CO₂ observations against a chosen baseline year. |
| **Earthquake Atlas** | Geoscience | Explore a fixed USGS-ComCat-derived earthquake catalogue by time and magnitude. |
| **OpenFlume Flow** | Fluid mechanics | Inspect measured particle-image-velocimetry profiles under recorded gate conditions. |
| **Exoplanet Archive** | Astronomy | Explore a fixed NASA confirmed-exoplanet catalogue snapshot. |
| **Battery Recovery** | Electrochemistry | Compare measured open-circuit-voltage relaxation traces across cell conditions. |

## Screenshots

The dashboard, campus and ten-world gallery below are captured from the running Godot application in CI. The Chemistry camera set above is also runtime evidence. These are application captures, not concept art or edited mock-ups.

<p align="center">
  <img src="docs/screenshots/01-research-campus.png" alt="Walkable RIGOR research campus" width="80%">
</p>

<p align="center">
  <img src="docs/screenshots/mission-monsoon_city.png" alt="City Under Rain — environmental science" width="32%">
  <img src="docs/screenshots/mission-beam.png" alt="Bridge Builder — structural engineering" width="32%">
  <img src="docs/screenshots/mission-pendulum.png" alt="The Moving Swing — classical mechanics" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-diffusion.png" alt="Particle Playground — diffusion" width="32%">
  <img src="docs/screenshots/mission-reaction_landscape.png" alt="Chemistry Wing — furnished first-person laboratory" width="32%">
  <img src="docs/screenshots/mission-climate_co2.png" alt="The CO2 Record — climate science" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-earthquake_catalog.png" alt="Earthquake Atlas — geoscience" width="32%">
  <img src="docs/screenshots/mission-openflume_piv.png" alt="OpenFlume Flow — fluid mechanics" width="32%">
  <img src="docs/screenshots/mission-exoplanet_population.png" alt="Exoplanet Archive — astronomy" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-battery_ocv.png" alt="Battery Recovery — electrochemistry" width="32%">
</p>

**Latest capture pack:** open the [main-branch GitHub Actions runs](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Amain), select the latest successful run and download **RIGOR-XR-Desktop-App-Screenshots** or **RIGOR-XR-Reaction-Kinetics-Furnished-Lab-Captures** for the original full-resolution files. Successful main-branch runs refresh the committed gallery in `docs/screenshots/` after all validation and export jobs pass.

## Controls

### Windows desktop

| Input | Action |
|---|---|
| **W / A / S / D** or arrow keys | Move |
| **Mouse movement** | Look around while pointer capture is active |
| **Right mouse button** | Toggle mouse-look / release the cursor |
| **Shift** | Sprint |
| **Space** | Jump |
| **E** or **left click** | Activate a highlighted control or interactable |
| **F** | Pick up a highlighted prop; press again to throw it |
| **R** | Run the current science model |
| **Tab** | Open or close the world directory |
| **F1** | Toggle the field guide |
| **Esc** | Release the cursor |

Right-click to enter mouse-look mode. Right-click again or press Esc to release the cursor so you can operate the HUD.

### Android OpenXR

The generic ARM64 OpenXR debug build includes controller-ray selection, floor-targeted teleportation and controller grab/release interactions. Exact headset tracking, controller comfort, text legibility, frame rate and thermal behaviour remain device-specific acceptance checks.

## System architecture

World selection passes a mission definition into the lab environment. The lab owns the physical instrument controls and sends the current conditions to the local science adapter. The returned result updates both the 3D apparatus and the experiment HUD. Optional learning checks write device-local progress.

~~~mermaid
flowchart TB
    A["App root / scene router"] --> B["Learning hub + world directory"]
    B --> C["Mission catalog + scenario library"]
    C --> D["Load selected science world"]
    D --> E["Lab environment"]
    E --> F["First-person / OpenXR interaction"]
    F --> G["Physical instrument controls"]
    G --> H["Local science adapter"]
    H --> I["Bundled source data + model"]
    I --> J["Model result"]
    J --> K["3D evidence apparatus"]
    J --> L["Experiment HUD"]
    L --> M["Optional Field Check"]
    M --> N["Device-local learning progress"]
~~~

| Layer | Main modules | Responsibility |
|---|---|---|
| **Application** | scripts/app/, scenes/ | Startup, composition and navigation. |
| **Campus and catalog** | scripts/campus/, scripts/catalog/ | Walkable hub, portals, world definitions and scenarios. |
| **Interaction** | scripts/player/, scripts/xr/ | Desktop first-person movement, OpenXR controls, interaction and teleportation. |
| **Lab runtime** | scripts/lab/ | Room setup, physical controls, props, collisions and model-driven visuals. |
| **Science** | scripts/science/, data/experimental/ | Local calculations and bundled source records. |
| **Presentation** | scripts/ui/ | Dashboard, HUD, assessment and educator review. |
| **Persistence** | scripts/core/ | Device-local progress and review state. |

See [System Architecture](docs/ARCHITECTURE.md) for module responsibilities and data flow.

## Build from source

### Requirements

- Godot **4.8.0 Standard** and matching export templates.
- Blender **4.x** to generate both Chemistry room assets.
- Windows export: Windows x86_64 preset.
- Android export: JDK 17, Android SDK/NDK and the generic ARM64 OpenXR preset.

### 1. Clone and generate the Chemistry room assets

reaction_room_shell.glb is the lightweight room-scene base. reaction_kinetics_lab.glb is the furnished model loaded by the live Chemistry mission. Both are generated from the committed Blender source scripts and are intentionally not stored as generated binaries in the repository.

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr

mkdir -p assets/models/reaction_kinetics

blender --background --factory-startup --python-use-system-env --python-exit-code 1 \
  --python tools/blender/build_reaction_kinetics_shell.py -- \
  --output assets/models/reaction_kinetics/reaction_room_shell.glb

blender --background --factory-startup --python-use-system-env --python-exit-code 1 \
  --python tools/blender/build_reaction_kinetics_lab.py -- \
  --output assets/models/reaction_kinetics/reaction_kinetics_lab.glb \
  --manifest assets/models/reaction_kinetics/reaction_kinetics_lab_manifest.json
~~~

Open the repository folder in Godot 4.8.0, allow imports and global class registration to finish, then run scenes/app_root.tscn.

### 2. Run the project checks

~~~bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
~~~

### 3. Export for Windows

~~~bash
mkdir -p dist/windows
godot --headless --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"
~~~

Keep the generated .exe and .pck together.

### 4. Export for Android OpenXR

Configure the Java and Android SDK paths in Godot Editor Settings, install matching export templates, then run:

~~~bash
mkdir -p dist/android
godot --headless --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
adb install -r dist/android/RIGOR-XR.apk
~~~

The Android package is a generic ARM64 debug build, not a store-signed or device-certified release. Follow the [Windows and Android build guide](docs/BUILD_WINDOWS_ANDROID.md) for full setup and the headset acceptance checklist.

## Data, privacy and scientific boundaries

- The core learning loop is local-first. No learner account or cloud service is required.
- Bundled datasets are fixed source snapshots, not live feeds. Each dataset's provenance and transformations are documented.
- Learning progress is stored on the device. No class roster, cross-device sync or remote educator portal is implemented.
- The 3D apparatus is a schematic learning visualisation, not a photogrammetry scan or professional digital twin.
- Outputs are for learning and exploration—not structural certification, flood prediction, earthquake warning, climate forecasting, chemical process control, battery diagnosis or safety decisions.

Read [Open Data Sources](docs/OPEN_DATA_SOURCES.md) and [Scientific Models](docs/SCIENTIFIC_MODELS.md) before interpreting outputs as measurements or forecasts.

## Repository structure

~~~text
.
├── assets/
│   ├── branding/              App identity
│   └── dashboard/             Dashboard and world artwork
├── data/experimental/         Bundled source datasets and notes
├── docs/
│   ├── screenshots/           Dashboard, campus, ten worlds and Chemistry camera set
│   ├── ARCHITECTURE.md
│   ├── ART_BIBLE.md
│   ├── BUILD_PIPELINE.md
│   ├── BUILD_WINDOWS_ANDROID.md
│   ├── CHEMISTRY_WING.md
│   ├── OPEN_DATA_SOURCES.md
│   ├── QA_RELEASE.md
│   ├── SCIENTIFIC_MODELS.md
│   └── USER_GUIDE.md
├── scenes/                    Godot scene entry points
├── scripts/                   App, campus, lab, science, UI and XR systems
├── tests/                     Automated model, interaction and capture checks
├── tools/blender/             Editable Chemistry room generators
├── export_presets.cfg         Windows and Android export presets
├── openxr_action_map.tres     OpenXR action bindings
└── project.godot              Godot project configuration
~~~

## Project documentation

- [Player Quick Start](docs/USER_GUIDE.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Visual Design and Art Bible](docs/ART_BIBLE.md)
- [Build and Evidence Pipeline](docs/BUILD_PIPELINE.md)
- [Chemistry Wing Implementation](docs/CHEMISTRY_WING.md)
- [Windows and Android Build Guide](docs/BUILD_WINDOWS_ANDROID.md)
- [Scientific Models and Assumptions](docs/SCIENTIFIC_MODELS.md)
- [Open Data Sources and Attribution](docs/OPEN_DATA_SOURCES.md)
- [QA and Release Boundaries](docs/QA_RELEASE.md)
- [Third-Party Notices](THIRD_PARTY_NOTICES.md)
- [Per-file Asset Licence Register](assets/LICENSES.csv)

## License

The application source is distributed under the [MIT License](LICENSE). Bundled datasets and third-party materials retain their own source terms and attribution requirements; see [Open Data Sources](docs/OPEN_DATA_SOURCES.md) and [Third-Party Notices](THIRD_PARTY_NOTICES.md).
