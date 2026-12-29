<div align="center">
  <h1>RIGOR: AFTERHOURS</h1>
  <p><strong>RESTORE THE INSTITUTE. PROVE THE SCIENCE.</strong></p>
  <p>A first-person science mystery where every powered wing is earned through experiment.</p>
  <p>
    <img src="docs/screenshots/00-expedition-dashboard.png" alt="RIGOR XR expedition dashboard" width="92%">
  </p>
  <p>
    <a href="#experience"><strong>Explore the experience</strong></a> ·
    <a href="#build-from-source"><strong>Build from source</strong></a> ·
    <a href="docs/ARCHITECTURE.md"><strong>Architecture</strong></a>
  </p>
  <p>
    <img src="https://img.shields.io/badge/Engine-Godot_4.8-478CBF?style=flat-square&logo=godotengine&logoColor=white" alt="Godot 4.8">
    <img src="https://img.shields.io/badge/Language-GDScript-355570?style=flat-square" alt="GDScript">
    <img src="https://img.shields.io/badge/Desktop-Windows-0078D4?style=flat-square&logo=windows&logoColor=white" alt="Windows">
    <img src="https://img.shields.io/badge/XR-OpenXR-6B57FF?style=flat-square" alt="OpenXR">
    <img src="https://img.shields.io/badge/License-MIT-2E8B57?style=flat-square" alt="MIT License">
  </p>
</div>

---

## The idea

**RIGOR: Afterhours is a first-person science mystery built around doing, not just reading.** A science institute has gone dark. Explore its walkable halls, enter the laboratories and restore each wing by proving that you understand the science inside it. Operate physical instruments, run offline scientific models and watch the apparatus respond to your choices. The atmosphere is original and school-appropriate: environmental clues and unusual machinery, not chase monsters or copied game characters.

The Chemistry wing is the first detailed Afterhours rebuild. Its furnished laboratory now loads in the live Reaction Kinetics mission: a source-bounded acetaldehyde shock-tube model, physical prediction switches, sample-handling beaker, offline PATCH repair guidance, four-step explanation/transfer check and a persistent power relay. The remaining worlds and a real headset play-test continue to be validated separately.

**Latest validation:** the Chemistry implementation passes the five-job GitHub Actions workflow (Godot smoke, furnished-room build/capture, Windows export, Android OpenXR ARM64 debug export and desktop screenshot capture). The current generated room contains 32 original model types and 95 placed props. See [QA and Release Notes](docs/QA_RELEASE.md) and the [latest CI run](https://github.com/kv-creates/rigor-xr/actions/runs/52608989664). This is not a physical-headset test; see the remaining device checklist before claiming headset readiness.

The experience is designed for Windows desktop and a generic Android OpenXR headset build. Its core learning loop runs locally and does not require an account or a cloud service.

## Experience

<p align="center">
  <img src="docs/screenshots/01-research-campus.png" alt="The walkable RIGOR XR research campus" width="72%">
</p>

### A hands-on experiment loop

1. **Choose a world** from the directory or enter a marked campus portal.
2. **Explore the room** in first person using keyboard and mouse, or OpenXR controllers.
3. **Operate the instrument** using the physical plus/minus and run controls.
4. **Run the model** using the current instrument settings.
5. **Observe the response** in the 3D apparatus and read the consequence panel.
6. **Repeat and compare** another condition; optionally complete the Field Check and save local learning progress.

There are no parameter sliders in the gameplay HUD and no typed prediction gate before a model can run. The controls are part of the laboratory environment.

## Ten interactive science worlds

| World | Discipline | What you investigate |
|---|---|---|
| **City Under Rain** | Environmental science | Explore infiltration, hard surfaces, green infrastructure and detention storage in a schematic stormwater catchment. |
| **Bridge Builder** | Structural engineering | Change span, load and stiffness, then observe the beam's deflection response. |
| **The Moving Swing** | Classical mechanics | Explore how rope length, release angle and gravity affect a finite-amplitude pendulum. |
| **Particle Playground** | Diffusion and life science | Change diffusivity and elapsed time to inspect the spreading concentration field. |
| **Reaction Kinetics** | Chemistry | Investigate temperature-dependent reaction rates using a source-bounded Arrhenius-style model. |
| **The CO₂ Record** | Climate science | Compare bundled NOAA atmospheric CO₂ observations against a chosen baseline year. |
| **Earthquake Atlas** | Geoscience | Explore a fixed USGS-ComCat-derived earthquake catalogue by time and magnitude. |
| **OpenFlume Flow** | Fluid mechanics | Inspect measured particle-image-velocimetry profiles under recorded gate conditions. |
| **Exoplanet Archive** | Astronomy | Explore a fixed NASA confirmed-exoplanet catalogue snapshot using population filters. |
| **Battery Recovery** | Electrochemistry | Compare measured open-circuit-voltage relaxation traces across available cell conditions. |

## Gameplay gallery

The following captures are taken from the playable desktop build. Each image shows the player inside the corresponding science room, with the instrument console and model-driven apparatus in view.

<p align="center">
  <img src="docs/screenshots/mission-monsoon_city.png" alt="City Under Rain — environmental science laboratory" width="32%">
  <img src="docs/screenshots/mission-beam.png" alt="Bridge Builder — structural engineering laboratory" width="32%">
  <img src="docs/screenshots/mission-pendulum.png" alt="The Moving Swing — physics laboratory" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-diffusion.png" alt="Particle Playground — diffusion laboratory" width="32%">
  <img src="docs/screenshots/mission-reaction_landscape.png" alt="Reaction Kinetics — chemistry laboratory" width="32%">
  <img src="docs/screenshots/mission-climate_co2.png" alt="The CO2 Record — climate science laboratory" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-earthquake_catalog.png" alt="Earthquake Atlas — geoscience laboratory" width="32%">
  <img src="docs/screenshots/mission-openflume_piv.png" alt="OpenFlume Flow — fluid mechanics laboratory" width="32%">
  <img src="docs/screenshots/mission-exoplanet_population.png" alt="Exoplanet Archive — astronomy laboratory" width="32%">
</p>
<p align="center">
  <img src="docs/screenshots/mission-battery_ocv.png" alt="Battery Recovery — electrochemistry laboratory" width="32%">
</p>

## Controls

### Windows desktop

| Input | Action |
|---|---|
| **W / A / S / D** or arrow keys | Move through the learning hub and laboratory |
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

When the cursor is released, use it to operate the HUD. Right-click again to return to mouse-look.

### Android OpenXR

The generic ARM64 OpenXR build uses controller rays for selection and floor targeting for teleportation. The trigger activates controls and interactables; controller grab/release can pick up and throw physics props. Exact headset tracking, comfort, frame rate and controller behaviour must be checked on the target device and runtime.

## System architecture

RIGOR XR is organised around a small scene-driven runtime. World selection passes a mission definition into the lab environment; the lab owns the physical controls and asks the science adapter to calculate a result. That result updates both the apparatus and the experiment HUD.

```mermaid
flowchart TB
    A["App Root / Scene Router"] --> B["Learning Hub + World Directory"]
    B --> C["Mission Catalog + Scenario Library"]
    C --> D["Load Selected Science World"]
    D --> E["Lab Environment"]
    E --> F["First-Person Controller"]
    E --> G["OpenXR Controller Input"]
    F --> H["Physical Instrument Console"]
    G --> H
    H --> I["Science Adapter"]
    I --> J["Bundled Source Data + Local Models"]
    J --> K["Model Result"]
    K --> L["3D Evidence Apparatus"]
    K --> M["Experiment HUD + Consequence"]
    M --> N["Optional Field Check"]
    N --> O["Device-Local Learning Progress"]
```

### Runtime layers

| Layer | Main modules | Responsibility |
|---|---|---|
| **Application** | `scripts/app/`, `scenes/` | Startup, scene composition and world navigation. |
| **Learning hub** | `scripts/campus/`, `scripts/catalog/` | Walkable campus, portals, world definitions and starting conditions. |
| **Interaction** | `scripts/player/`, `scripts/xr/` | Desktop first-person movement, mouse look, reach interaction, OpenXR controller input and teleportation. |
| **Lab simulation** | `scripts/lab/` | Room environments, physical instrument console, props, collision and breakable samples. |
| **Science layer** | `scripts/science/`, `data/experimental/` | Local calculations, measured source records and condition selection. |
| **Presentation** | `scripts/ui/` | World directory, experiment HUD, consequence readout and optional learning check. |
| **Persistence** | `scripts/core/` | Device-local learning progress and review state. |

For the detailed component responsibilities and data flow, see [System Architecture](docs/ARCHITECTURE.md).

## Build from source

### Requirements

- **Godot 4.8.0 Standard**.
- Matching Godot export templates for the platforms you intend to build.
- **Windows:** Windows Desktop export preset.
- **Android OpenXR:** JDK 17, Android SDK/NDK, Godot Android export templates and an ARM64 Android OpenXR target device.

### 1. Clone and open

```bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr
```

Open the repository folder in Godot 4.8.0. Allow the editor to finish importing assets and registering global script classes, then run `scenes/app_root.tscn`.

### 2. Run the project checks

With Godot available on your terminal as `godot`:

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

### 3. Export for Windows

Install the matching Godot export templates, then run:

```bash
mkdir -p dist/windows
godot --headless --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"
```

Keep `RIGOR-XR.exe` and `RIGOR-XR.pck` together in the exported folder.

### 4. Export for Android OpenXR

Configure the Java and Android SDK paths in Godot Editor Settings, install the matching Android export templates, and use the **Android OpenXR Generic** preset:

```bash
mkdir -p dist/android
godot --headless --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
```

The preset targets **ARM64** and produces a debug-signed APK. Install it with Android Debug Bridge when the headset is connected:

```bash
adb install -r dist/android/RIGOR-XR.apk
```

The APK is a generic OpenXR development build, not a store-signed or device-certified release. Follow the [Windows and Android build guide](docs/BUILD_WINDOWS_ANDROID.md) for export setup and a headset acceptance checklist.

## Data, privacy and scientific boundaries

- The core learning loop is local-first. No learner account or cloud service is required.
- Bundled datasets and model calculations are used locally; the catalogue worlds are not live data feeds.
- Learning progress is stored on the device. No class roster, cross-device sync or remote educator portal is implemented.
- The 3D apparatus is a schematic learning visualisation, not a photogrammetry scan or professional digital twin.
- Outputs are for learning and exploration—not structural certification, flood prediction, earthquake warning, climate forecasting, chemical process control, battery diagnosis or safety decisions.

Source provenance, snapshot dates, transformations and licence notes are documented in [Open Data Sources](docs/OPEN_DATA_SOURCES.md). Model assumptions and limitations are documented in [Scientific Models](docs/SCIENTIFIC_MODELS.md).

## Repository structure

```text
.
├── assets/
│   ├── branding/              App icon and identity assets
│   └── dashboard/             Original artwork for the ten science worlds
├── data/experimental/         Bundled datasets and source/attribution notes
├── docs/
│   ├── screenshots/           Dashboard, campus and ten distinct world captures
│   ├── ARCHITECTURE.md        Runtime layers and component responsibilities
│   ├── BUILD_WINDOWS_ANDROID.md
│   ├── OPEN_DATA_SOURCES.md   Data provenance and source terms
│   ├── SCIENTIFIC_MODELS.md   Equations, assumptions and model boundaries
│   └── USER_GUIDE.md          Player guide and interaction reference
├── scenes/                    Godot scene entry points
├── scripts/
│   ├── app/                   Application composition and navigation
│   ├── campus/                Walkable learning hub and portals
│   ├── catalog/               Ten world definitions and scenario presets
│   ├── core/                  Local progress and shared systems
│   ├── lab/                   Lab runtime, apparatus and physics props
│   ├── player/                Desktop first-person controller
│   ├── science/               Scientific models and source-data adapters
│   ├── ui/                    Dashboard, HUD and learning checks
│   └── xr/                    OpenXR session and controller interaction
├── tests/                     Automated model and gameplay checks
├── export_presets.cfg         Windows and Android export presets
├── openxr_action_map.tres     OpenXR action bindings
└── project.godot              Godot project configuration
```

## Project documentation

- [Player Quick Start](docs/USER_GUIDE.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Windows and Android Build Guide](docs/BUILD_WINDOWS_ANDROID.md)
- [Scientific Models and Assumptions](docs/SCIENTIFIC_MODELS.md)
- [Open Data Sources and Attribution](docs/OPEN_DATA_SOURCES.md)
- [QA and Release Notes](docs/QA_RELEASE.md)
- [Third-Party Notices](THIRD_PARTY_NOTICES.md)
- [Per-file Asset Licence Register](assets/LICENSES.csv)
- [Afterhours Delivery Plan](docs/PLAN.md)
- [Afterhours Progress Log](docs/PROGRESS.md)

## License

The application source is distributed under the [MIT License](LICENSE). Bundled datasets and third-party materials retain their own source terms and attribution requirements; see [Open Data Sources](docs/OPEN_DATA_SOURCES.md) and [Third-Party Notices](THIRD_PARTY_NOTICES.md).
