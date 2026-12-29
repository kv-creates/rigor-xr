<!--
RIGOR XR · project overview
Screenshots are published from the successful main-branch CI run.
-->

<div align="center">
  <img src="assets/branding/rigor_app_icon.svg" alt="RIGOR XR icon" width="112" />
  <h1>RIGOR XR</h1>
  <p><strong>SPATIAL LEARNING STUDIO</strong></p>
  <p>Step inside a concept. Change the conditions. Watch the world respond.</p>
  <p>
    <a href="https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml"><img src="https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg?branch=main" alt="Build and validation status"></a>
    <img src="https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.8">
    <img src="https://img.shields.io/badge/Platforms-Windows%20%7C%20Android%20OpenXR-1f6feb" alt="Windows and Android OpenXR">
    <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-2ea44f.svg" alt="MIT license"></a>
  </p>
</div>

<p align="center">
  <img src="docs/screenshots/00-expedition-dashboard.png" alt="RIGOR XR learning dashboard" width="100%">
</p>

RIGOR XR is a local-first XR learning prototype built for **REALMS 2.0 · EDU-01 — XR-Based Virtual Exploration and Experiential Learning Lab**. It replaces passive content consumption with short, guided challenges in which learners explore a 3D model, change meaningful variables, observe a computed response and demonstrate understanding.

The current build is deliberately focused: **four approachable learning worlds**, a consistent student journey, a device-local educator review and Windows / generic Android OpenXR builds.

## At a glance

| | |
|---|---|
| **Learning format** | Guided 3D exploration + parameter manipulation + 3-question understanding check |
| **Worlds** | Environment, engineering, physics and life science |
| **Runtime** | Godot 4.8 · GDScript |
| **Platforms** | Windows desktop and generic Android ARM64 OpenXR debug build |
| **Data model** | Local computation and device-local learning progress |
| **Network dependency** | No account or cloud service is required for the core learning loop |

## Explore the worlds

Each world turns a single learning goal into a visible, testable experience.

<table>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/mission-monsoon_city.png" alt="City Under Rain 3D neighbourhood" width="100%">
      <h3>01 · City Under Rain</h3>
      <p>Design a neighbourhood for a heavy storm. Adjust rainfall, hard surfaces, green space, soil infiltration, drainage and water storage; inspect the modelled water balance and the 3D catchment.</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/mission-beam.png" alt="Bridge Builder segmented beam and load apparatus" width="100%">
      <h3>02 · Bridge Builder</h3>
      <p>Change span, load and material stiffness. Watch a segmented I-section beam respond to the idealised bending model and compare the result with the measurement dial.</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/screenshots/mission-pendulum.png" alt="The Moving Swing pendulum apparatus" width="100%">
      <h3>03 · The Moving Swing</h3>
      <p>Change rope length, starting angle and gravity. Observe how the swing's motion and period respond to the finite-amplitude pendulum model.</p>
    </td>
    <td width="50%">
      <img src="docs/screenshots/mission-diffusion.png" alt="Particle Playground diffusion chamber" width="100%">
      <h3>04 · Particle Playground</h3>
      <p>Explore how particles spread through a space. Change movement rate and elapsed time, then inspect the resulting 3D concentration field.</p>
    </td>
  </tr>
</table>

<details>
  <summary><strong>See the learning hub and world directory</strong></summary>
  <br>
  <p><img src="docs/screenshots/01-research-campus.png" alt="Walkable RIGOR XR learning campus" width="100%"></p>
  <p><img src="docs/screenshots/02-mission-directory.png" alt="Four-world learning directory" width="100%"></p>
</details>

## Look and feel

The dashboard uses original illustrated world panels and compact floating controls. Inside a world, a darker industrial stage uses procedural concrete/steel materials, practical amber lighting, service gantries and apparatus-specific fabricated detail. The art direction targets a moody, early-console-era urban atmosphere with readable silhouettes and restrained effects; it is not a photoreal or GTA-scale asset pipeline.

## The learning loop

```mermaid
flowchart LR
    A["Explore the 3D world"] --> B["Change a condition"]
    B --> C["Run the local model"]
    C --> D["Observe the 3D response"]
    D --> E["Answer 3 concept questions"]
    E --> F["Save progress locally"]
    F --> A
```

- **Manipulate, don't just watch.** Learners tune controls and choose a tap-to-lock prediction, then watch the apparatus respond.
- **Check understanding.** Each world has three contextual questions, feedback and retry; mastery is recorded after all three are correct.
- **Review learning evidence.** The educator view summarises completion, scores, learner predictions/settings where applicable, responses and attempt counts on the device.
- **Keep the core local.** The learning flow and bundled calculations do not require a remote service.

## Build and validation pipeline

The repository uses GitHub Actions to validate the Godot project, produce distributable builds and capture repeatable desktop evidence.

```mermaid
flowchart TD
    A["Push / Pull request"] --> B["Godot 4.8 project import"]
    B --> C["Automated application & model tests"]
    C --> D["Windows x86_64 export"]
    C --> E["Android ARM64 OpenXR debug APK"]
    C --> F["Software-rendered screenshot capture"]
    D --> G["Checksums + CI artifacts"]
    E --> G
    F --> H["Screenshot gallery published to docs/screenshots"]
```

**Live evidence:** [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) · [Latest main-branch commits](https://github.com/kv-creates/rigor-xr/commits/main)

### Download the latest builds

Open the [latest successful validation run](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Amain) and download the relevant artifact:

| Artifact | Contents |
|---|---|
| `RIGOR-XR-Windows-x86_64` | Windows executable, PCK and SHA-256 checksums |
| `RIGOR-XR-Android-OpenXR-ARM64-debug` | Generic Android OpenXR ARM64 debug APK and checksum |
| `RIGOR-XR-Desktop-App-Screenshots` | Screenshots captured by the CI desktop session |

GitHub Actions artifacts follow the repository's artifact-retention policy; they are build outputs, not permanent release assets.

## Run locally

### Requirements

- Godot **4.8.0** and the matching export templates for local exports.
- Windows desktop: Windows x86_64.
- Android OpenXR: JDK 17, Android SDK/NDK and an ARM64 Android OpenXR runtime for device execution.

### Open in Godot

1. Clone the repository.
2. Open the project folder in Godot 4.8.0 and allow the editor import to finish.
3. Run the main scene: `scenes/app_root.tscn`.

### Run automated checks

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

### Windows desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Shift | Sprint |
| Space | Step / jump |
| Hold right mouse + move | Look around |
| E | Interact |
| Tab | Open / close the learning-world directory |
| Esc | Release the mouse cursor |

### Android OpenXR

The CI package is a **generic ARM64 debug APK**. Install it only on a compatible Android OpenXR device/runtime. For example, with USB debugging enabled:

```bash
adb install -r RIGOR-XR.apk
```

The generic build does not bundle vendor-specific passthrough extensions. Passthrough availability, controller ergonomics, thermal behaviour and headset frame rate must be checked on the exact target device.

## Product boundaries

RIGOR XR is a learning prototype, not a production LMS or a professional engineering / flood-modelling tool.

- **City Under Rain** is a schematic one-hectare educational catchment model, not a surveyed neighbourhood or calibrated flood forecast.
- **Bridge Builder** uses an idealised elastic-beam model; it is not a structural design or safety assessment.
- **The Moving Swing** is an idealised pendulum model; friction and rope elasticity are not represented.
- **Particle Playground** visualises a calculated diffusion field; it is not a live microscopic recording.
- **Educator review** is device-local. Named learner accounts, class rosters, multi-device synchronisation and cloud reporting are not implemented.
- **XR validation** in CI confirms Android packaging and OpenXR payload structure. It does not prove a physical headset session, controller comfort, passthrough or device-specific performance.

## Repository map

```text
.
├── assets/branding/       App identity and icon
├── data/experimental/     Preserved research datasets for internal science engines/tests
├── docs/                  Product, architecture, build, QA and science documentation
├── scenes/                Godot scene entry points
├── scripts/
│   ├── app/               App composition and navigation
│   ├── campus/            Learning hub and world navigation
│   ├── catalog/           Four curated learning-world definitions
│   ├── core/              Local progress and shared systems
│   ├── lab/               3D learning stage and apparatus
│   ├── science/           Local model calculations and retained research engines
│   ├── ui/                Dashboard, world controls and assessments
│   └── xr/                OpenXR session and controller interaction
├── tests/                 Automated application, model and screenshot checks
├── .github/workflows/     CI validation, exports and screenshot publishing
├── export_presets.cfg     Windows and Android export configuration
└── project.godot          Godot project configuration
```

### About the research archive

The `data/experimental/` directory and parts of the science adapter preserve sourced datasets and regression checks from an earlier research catalogue. They are **not** nine additional student-facing worlds in the current product. The current learner catalogue is the four worlds shown above. The archive is kept so its provenance, licences and internal validation are not silently discarded; see [Open Data Sources](docs/OPEN_DATA_SOURCES.md) and [Scientific Models](docs/SCIENTIFIC_MODELS.md).

## Documentation

- [Product architecture](docs/ARCHITECTURE.md)
- [Student quick start](docs/USER_GUIDE.md)
- [Windows and Android build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release boundaries](docs/QA_RELEASE.md)
- [Current learning-world models](docs/SCIENTIFIC_MODELS.md)
- [Research archive provenance and licences](docs/OPEN_DATA_SOURCES.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## License

The application source is released under the [MIT License](LICENSE). Third-party datasets and materials retain their own licences and attribution requirements; see the relevant source README, licence file and [third-party notices](THIRD_PARTY_NOTICES.md).
