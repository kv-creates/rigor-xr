# RIGOR XR — architecture

## Product shape

RIGOR XR is a local-first first-person spatial science game. The shipped student experience has one walkable learning hub and ten explorable laboratory rooms:

| World ID | Learning goal | Primary 3D response |
|---|---|---|
| `monsoon_city` | Understand urban rainfall, infiltration, drainage and storage | Schematic neighbourhood catchment and water-balance response |
| `beam` | Understand how span, load and stiffness affect bending | Segmented I-section beam deflection |
| `pendulum` | Understand swing period and finite-amplitude motion | Animated pendulum |
| `diffusion` | Understand how concentration spreads over time | 3D concentration field in a chamber |
| `reaction_landscape` | Explore temperature effects on reaction kinetics | Reaction-rate indicator and source-bounded chamber |
| `climate_co2` | Compare measured atmospheric CO₂ records | NOAA observation column field and baseline comparison |
| `earthquake_catalog` | Explore historical earthquake catalogue patterns | Globe and filtered epicentre markers |
| `openflume_piv` | Interpret measured fluid-flow profiles | Source PIV velocity profile |
| `exoplanet_population` | Explore the confirmed exoplanet population | Filtered NASA catalogue planet atlas |
| `battery_ocv` | Compare measured OCV relaxation | Eight-cell array and selected cell state |

The ten-world catalogue is defined in `scripts/catalog/mission_catalog.gd`. Supporting scenario presets are in `scripts/catalog/scenario_library.gd`.

## Runtime flow

```mermaid
flowchart TD
    A["AppRoot"] --> B["Learning hub / dashboard"]
    B --> C["Ten-world catalogue"]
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
| `scripts/catalog/` | Ten world definitions and source-bounded starting scenarios |
| `scripts/lab/lab_environment.gd` | Room shell, hard movement bounds, physical instrument console and model-driven visual response |
| `scripts/lab/evidence_apparatus.gd` | Domain-specific 3D apparatus |
| `scripts/player/first_person_controller.gd` | First-person movement, mouse look, animated reach hands and pickup/throw physics |
| `scripts/lab/breakable_sample.gd` | Breakable sample and spawned rigid-body fragments |
| `scripts/science/science_adapter.gd` | Local calculations used by the learning worlds plus retained research engines |
| `scripts/ui/` | Dashboard, controls, assessment and educator presentation |
| `scripts/core/learning_progress.gd` | Device-local learning progress |
| `scripts/xr/` | OpenXR session, UI pointer and teleport interaction |
| `tests/` | Automated model, navigation, UI and screenshot checks |

## Gameplay interaction

1. Choose a world from the directory or enter its marked campus portal.
2. Walk through the room using the first-person player.
3. Aim at the physical instrument console and use its plus/minus switches.
4. For Chemistry, first commit RISE / FALL / SAME on the physical prediction pad; then run the model with R or the physical Run switch. Other worlds retain optional prediction.
5. Observe the model-driven apparatus response and consequence readout.
6. Handle the movable specimen props; the sample bottle can break on a hard impact.
7. Complete the optional Field Check and review device-local progress. Chemistry uses three explanation prompts plus a 1700 K transfer case beyond the fit range.

The 3D scene is driven by model outputs. It is a schematic educational representation, not a photogrammetry scan or professional digital twin.

## Local data and privacy

- The core learning loop does not require an account or cloud service.
- Learning progress and educator review are device-local.
- No named class roster, cross-device sync or remote teacher dashboard is implemented.
- CI artifacts are stored by GitHub Actions; runtime learning progress is not uploaded by the app.

## Research archive separation

`data/experimental/` contains source datasets retained for internal science-engine tests and research implementations. A number of additional source-backed engines remain in `science_adapter.gd` and are now exposed as playable rooms in the ten-world learner catalogue. Their source provenance and licence notes remain under `data/experimental/*/README.md` and in [OPEN_DATA_SOURCES.md](OPEN_DATA_SOURCES.md).

## Rendering and XR

- Desktop uses the project's configured desktop renderer and a player-attached first-person camera.
- Android uses the Compatibility renderer as a conservative starting point.
- The Android export preset targets generic ARM64 OpenXR. Controller rays, teleportation, trigger interaction and controller pickup/throw are wired into the game path.
- Passthrough is capability-gated and depends on device/runtime support.
- The generic APK does not include a Quest/Pico vendor-specific passthrough integration.
- No spatial anchors, room reconstruction or real-world occlusion are claimed.

A successful Android export validates packaging and the OpenXR payload only. Physical headset comfort, controller behaviour and frame rate require device testing.
