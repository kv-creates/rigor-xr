# RIGOR XR — architecture

## Product shape

RIGOR XR is a local-first spatial learning prototype. The shipped student experience has one learning hub and four curated worlds:

| World ID | Learning goal | Primary 3D response |
|---|---|---|
| `monsoon_city` | Understand urban rainfall, infiltration, drainage and storage | Schematic neighbourhood catchment and water-balance response |
| `beam` | Understand how span, load and stiffness affect bending | Segmented I-section beam deflection |
| `pendulum` | Understand swing period and finite-amplitude motion | Animated pendulum |
| `diffusion` | Understand how concentration spreads over time | 3D concentration field in a chamber |

The four-world catalogue is defined in `scripts/catalog/mission_catalog.gd`. Supporting scenario presets are in `scripts/catalog/scenario_library.gd`.

## Runtime flow

```mermaid
flowchart TD
    A["AppRoot"] --> B["Learning hub / dashboard"]
    B --> C["Four-world catalogue"]
    C --> D["Learning world stage"]
    D --> E["World-specific apparatus"]
    D --> F["Experiment HUD"]
    F --> G["Local science adapter"]
    G --> E
    F --> H["Three-question understanding check"]
    H --> I["Local learning progress"]
    B --> J["Device-local educator review"]
```

## Main code areas

| Path | Responsibility |
|---|---|
| `scenes/app_root.tscn` | Application entry scene |
| `scripts/app/app_root.gd` | App composition, world navigation and runtime setup |
| `scripts/campus/` | Walkable learning hub and navigation |
| `scripts/catalog/` | Curated world definitions and starting scenarios |
| `scripts/lab/lab_environment.gd` | World stage, apparatus setup and visual response |
| `scripts/lab/evidence_apparatus.gd` | Domain-specific 3D apparatus |
| `scripts/lab/desktop_orbit_camera.gd` | Desktop orbit / inspection camera |
| `scripts/science/science_adapter.gd` | Local calculations used by the learning worlds plus retained research engines |
| `scripts/ui/` | Dashboard, controls, assessment and educator presentation |
| `scripts/core/learning_progress.gd` | Device-local learning progress |
| `scripts/xr/` | OpenXR session, UI pointer and teleport interaction |
| `tests/` | Automated model, navigation, UI and screenshot checks |

## Learning interaction

1. Choose one of the four worlds.
2. Explore the apparatus from the desktop or XR view.
3. Change the conditions using the world controls.
4. Run the local calculation.
5. Observe the computed response in the 3D scene.
6. Complete the three contextual understanding questions.
7. Review saved progress in the local educator view.

The 3D scene is driven by model outputs. It is a schematic educational representation, not a photogrammetry scan or professional digital twin.

## Local data and privacy

- The core learning loop does not require an account or cloud service.
- Learning progress and educator review are device-local.
- No named class roster, cross-device sync or remote teacher dashboard is implemented.
- CI artifacts are stored by GitHub Actions; runtime learning progress is not uploaded by the app.

## Research archive separation

`data/experimental/` contains source datasets retained for internal science-engine tests and research implementations. A number of historical research engines remain in `science_adapter.gd`, but they are not selectable in the current four-world learner catalogue. Their source provenance and licence notes remain under `data/experimental/*/README.md` and in [OPEN_DATA_SOURCES.md](OPEN_DATA_SOURCES.md).

## Rendering and XR

- Desktop uses Godot Forward+.
- Android uses the Compatibility renderer as a conservative starting point.
- The Android export preset targets generic ARM64 OpenXR.
- Passthrough is capability-gated and depends on device/runtime support.
- The generic APK does not include a Quest/Pico vendor-specific passthrough integration.
- No spatial anchors, room reconstruction or real-world occlusion are claimed.

A successful Android export validates packaging and the OpenXR payload only. Physical headset comfort, controller behaviour and frame rate require device testing.
