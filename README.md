<!-- RIGOR XR / product overview -->

<div align="center">
  <img src="assets/branding/rigor_app_icon.svg" alt="RIGOR XR icon" width="112">
  <h1>RIGOR XR</h1>
  <p><strong>FIRST-PERSON SPATIAL SCIENCE GAME</strong></p>
  <p>Explore the lab. Touch the instruments. Change the outcome.</p>
  <p>
    <a href="https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml"><img src="https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg?branch=main" alt="Build and validation status"></a>
    <img src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.8">
    <img src="https://img.shields.io/badge/Platforms-Windows%20%7C%20Android%20OpenXR-1f6feb" alt="Windows and Android OpenXR">
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2ea44f.svg" alt="MIT license"></a>
  </p>
</div>

RIGOR XR is a local-first, first-person spatial science game built for **REALMS 2.0 · EDU-01 — XR-Based Virtual Exploration and Experiential Learning Lab**. Instead of looking at a parameter dashboard, the learner walks around a laboratory, reaches physical instrument controls, changes an experiment condition and runs the underlying science model. The lab then responds with a visible 3D consequence and a compact result readout.

The desktop experience uses a body-height first-person camera, WASD movement, mouse look, animated work gloves, collision-bounded rooms, pickup/throw props and a breakable glass specimen. The Android build targets generic OpenXR controller interaction and teleportation. The project is built with Godot 4.8 and runs its bundled learning loop locally.

## Gameplay at a glance

- **Move inside the lab:** first-person movement and camera are active after entering a world. Room collision prevents walking through the walls.
- **Interact with your hands:** use E or a captured-mouse click on physical switches and apparatus. The first-person work gloves animate when reaching for an object.
- **Change the experiment physically:** each room has a 3D instrument console with plus/minus switches, Run and Reset. There are no visible sliders.
- **See the result:** R or the physical green Run switch passes the current settings to the science adapter. The result updates the readout and model-driven apparatus.
- **Handle props:** pick up a specimen crate or sample bottle; F throws the held object. A hard impact can shatter the sample into rigid-body fragments.

The procedural environment and material work is intended to give the labs a grounded, industrial simulator atmosphere. It is not a photoreal GTA-scale asset pipeline, and no claim of AAA graphics is made.

## Ten playable science rooms

| World | Domain | What the player changes or explores |
|---|---|---|
| **City Under Rain** | Environmental science | Green infrastructure, hard surfaces and detention storage in a schematic stormwater model. |
| **Bridge Builder** | Structural engineering | Span, applied load and material stiffness; watch the segmented beam deflect. |
| **The Moving Swing** | Physics | Rope length, release angle and gravity; observe finite-amplitude pendulum motion. |
| **Particle Playground** | Diffusion / life science | Diffusivity, chamber size and elapsed time; inspect the changing concentration field. |
| **Reaction Kinetics** | Chemistry | Temperature in a source-bounded Arrhenius-style reaction-rate model. |
| **The CO₂ Record** | Climate science | Choose a baseline year and compare NOAA atmospheric observations. |
| **Earthquake Atlas** | Geoscience | Filter a USGS-ComCat-derived historical event catalogue by year and magnitude. |
| **OpenFlume Flow** | Fluid mechanics | Select measured PIV gate conditions and inspect the source velocity profile. |
| **Exoplanet Archive** | Astronomy | Filter a fixed NASA confirmed-planet snapshot by discovery year, method and planet size. |
| **Battery Recovery** | Electrochemistry | Select a measured cell, conditioning state and available SOC trace to inspect OCV relaxation. |

<p align="center">
  <img src="assets/dashboard/world_city.svg" alt="City Under Rain world artwork" width="31%">
  <img src="assets/dashboard/world_bridge.svg" alt="Bridge Builder world artwork" width="31%">
  <img src="assets/dashboard/world_swing.svg" alt="The Moving Swing world artwork" width="31%">
</p>
<p align="center">
  <img src="assets/dashboard/world_particles.svg" alt="Particle Playground world artwork" width="31%">
  <img src="assets/dashboard/world_chemistry.svg" alt="Reaction Kinetics world artwork" width="31%">
  <img src="assets/dashboard/world_climate.svg" alt="The CO2 Record world artwork" width="31%">
</p>
<p align="center">
  <img src="assets/dashboard/world_earthquake.svg" alt="Earthquake Atlas world artwork" width="31%">
  <img src="assets/dashboard/world_fluid.svg" alt="OpenFlume Flow world artwork" width="31%">
  <img src="assets/dashboard/world_exoplanet.svg" alt="Exoplanet Archive world artwork" width="31%">
  <img src="assets/dashboard/world_battery.svg" alt="Battery Recovery world artwork" width="31%">
</p>

*These are original world-card illustrations, not screenshots of gameplay. Fresh desktop gameplay captures are produced by the CI screenshot job and attached to its run as an artifact.*

## Controls

### Windows desktop

| Input | Action |
|---|---|
| **W / A / S / D** | Walk inside the lab |
| **Mouse movement** | Look around while pointer capture is active |
| **Right mouse button** | Toggle pointer capture / release the cursor |
| **Shift** | Sprint |
| **Space** | Jump |
| **E** or **left click** | Use the highlighted apparatus or instrument control |
| **F** | Pick up the highlighted prop; press again to throw the held prop |
| **R** | Run the current science model |
| **Tab** | Open or close the world directory |
| **F1** | Toggle the field guide |
| **Esc** | Release the mouse cursor |

When the cursor is released, click a control in the HUD. Right-click again to return to mouse-look mode.

### Android OpenXR

The generic OpenXR path uses controller laser interaction and teleportation. Aim at a marked floor surface and use the trigger to teleport; aim at an interactable apparatus to activate it. Trigger interaction can pick up and throw grabbable props, and the grip-click action provides an alternate grab/release input. Physical controller and headset behaviour still needs testing on the exact target headset/runtime.

## The gameplay loop

```mermaid
flowchart TD
    A["Enter a science room"] --> B["Walk to the instrument console"]
    B --> C["Change one or more physical controls"]
    C --> D["Run the science model"]
    D --> E["Watch the apparatus respond"]
    E --> F["Inspect the consequence"]
    F --> G["Try another condition"]
    G --> B
```

The compact HUD shows the current world, essential controls, model status and consequence. The optional understanding check appears after a successful run; progress and educator review records are saved locally on the device.

## Build and validation

GitHub Actions validates the Godot project and builds the platform packages.

| Job | What it checks |
|---|---|
| **Godot smoke tests** | Project import, catalogue and scenario tests, science-adapter execution, player/camera placement, hand controls, prop interaction and learning flow. |
| **Windows desktop export** | Windows x86_64 executable, PCK and SHA-256 checksums. |
| **Android OpenXR export** | Generic ARM64 debug APK, package identity, signature and OpenXR payload. |
| **Screenshot capture** | Dashboard, campus and first-person views of the ten worlds using software rendering. |

**Live evidence:** [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) · [Pull requests](https://github.com/kv-creates/rigor-xr/pulls) · [Latest commits](https://github.com/kv-creates/rigor-xr/commits/main)

### Download builds

Open the relevant successful workflow run and download its artifact:

| Artifact | Contents |
|---|---|
| `RIGOR-XR-Windows-x86_64` | Windows executable, PCK and checksums |
| `RIGOR-XR-Android-OpenXR-ARM64-debug` | Generic Android OpenXR debug APK and checksum |
| `RIGOR-XR-Desktop-App-Screenshots` | Captured dashboard, campus and first-person world screenshots |

Artifacts follow the repository's retention policy; they are build outputs, not permanent release assets.

## Run locally

### Requirements

- Godot **4.8.0**.
- Matching Godot export templates for local exports.
- Android export: JDK 17, Android SDK/NDK and an ARM64 Android OpenXR runtime for device execution.

### Open the project

1. Clone the repository.
2. Open the project folder in Godot 4.8.0 and let the editor import finish.
3. Run `scenes/app_root.tscn`.

### Run the automated suite

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

### Export

Use the included `export_presets.cfg` presets or the GitHub Actions workflow for repeatable Windows and Android builds.

## Science and product boundaries

RIGOR XR is a learning game/prototype, not a professional engineering, flood-modelling, climate-forecasting, earthquake-warning, battery-diagnostics or chemical-safety tool.

- **City Under Rain** is a schematic one-hectare catchment model, not a surveyed neighbourhood or calibrated flood forecast.
- **Bridge Builder** uses an idealised elastic-beam model. It is not a structural design or safety assessment.
- **The Moving Swing** models finite-amplitude pendulum motion; friction and rope elasticity are not included.
- **Particle Playground** visualises a calculated diffusion concentration field, not individually tracked molecules.
- **Reaction Kinetics** uses a fitted reaction-rate model; its chamber is schematic and is not a live chemical process.
- **The CO₂ Record** compares NOAA observations. It does not produce a climate projection.
- **Earthquake Atlas** explores a fixed historical event snapshot. It does not predict earthquakes or provide a hazard warning.
- **OpenFlume Flow** uses measured PIV profile samples; source sample order is not converted into a fabricated physical coordinate.
- **Exoplanet Archive** explores a fixed NASA catalogue snapshot. The illustrative 3D planet index is not to scale or an orbital-mechanics simulation.
- **Battery Recovery** displays source-measured OCV relaxation traces. It does not estimate battery safety, state of health or remaining useful life.

The core learning loop is local-first. No account or cloud service is required for the bundled models. The generic Android package is not vendor-customised; headset comfort, thermal performance, frame rate, passthrough and controller ergonomics must be checked on the target hardware.

## Repository map

```text
.
├── assets/
│   ├── branding/          App identity and icon
│   └── dashboard/         Original artwork for ten science rooms
├── data/experimental/     Preserved source datasets used by the science engines
├── docs/                  Product, architecture, build, QA and science notes
├── scenes/                Godot scene entry points
├── scripts/
│   ├── app/               Application composition and navigation
│   ├── campus/            Walkable learning hub and world portals
│   ├── catalog/           Ten world definitions and scenario decks
│   ├── core/              Local progress and shared systems
│   ├── lab/               First-person labs, apparatus and breakable props
│   ├── player/             Desktop first-person movement and hand interaction
│   ├── science/            Local models and source-data adapters
│   ├── ui/                Compact HUD, directory and assessment
│   └── xr/                OpenXR session, teleport and controller interaction
├── tests/                 Automated model, gameplay and screenshot checks
├── .github/workflows/     CI validation and platform exports
├── export_presets.cfg     Windows and Android export configuration
└── project.godot          Godot project configuration
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Student quick start](docs/USER_GUIDE.md)
- [Windows and Android build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release boundaries](docs/QA_RELEASE.md)
- [Scientific models](docs/SCIENTIFIC_MODELS.md)
- [Open data sources and licences](docs/OPEN_DATA_SOURCES.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## License

The application source is released under the [MIT License](LICENSE). External datasets and source materials retain their own licences and attribution requirements; see the relevant data directory, [open-data source notes](docs/OPEN_DATA_SOURCES.md) and [third-party notices](THIRD_PARTY_NOTICES.md).
