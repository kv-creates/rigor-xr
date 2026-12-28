# RIGOR XR — Spatial Learning Studio

**Learn by stepping inside.**

RIGOR XR is a local-first spatial learning prototype for the REALMS 2.0 EDU-01 challenge: virtual exploration, experiential learning, interactive 3D models and assessment. It is designed around a simple learner journey rather than a catalogue of technical demonstrations.

## The learning loop

1. **Step inside** — enter a spatial world and inspect a life-sized or scaled 3D model.
2. **Try something** — change a condition, design choice or physical setting.
3. **See the world respond** — the 3D scene changes as the underlying model runs.
4. **Show mastery** — complete a short concept check tied to the experience.
5. **Keep progress** — mastery is saved locally and reflected in the learner's path.

## Four guided learning worlds

| World | The challenge | What learners do |
|---|---|---|
| **City Under Rain** | Can you keep a neighbourhood above water? | Rework hard surfaces, green spaces, water storage and drainage, then observe how the modelled storm response changes. |
| **Bridge Builder** | Can your bridge carry the load? | Change span, material stiffness and load; watch the beam physically deflect. |
| **The Moving Swing** | What changes the rhythm of a swing? | Change rope length, starting angle and gravity; watch a live pendulum animation. |
| **Particle Playground** | How do tiny particles spread? | Change movement rate and elapsed time; watch the 3D concentration field evolve. |

The previous specialist research catalogue is no longer part of the student-facing experience. Existing calculation and data implementations remain in the repository as internal research assets; they are not presented as separate student lessons.

## Educator view

The dashboard includes a device-local educator view that summarises world completion, preserves the learner's prediction, chosen settings, model outcome, all three understanding-check responses and attempt counts, shows the learning goal for each world, and makes the scope and limitations of each model explicit. This is a prototype progress review for a shared device: it does not yet provide named learner profiles, class rosters, multi-device sync or a teacher cloud dashboard.

## What makes the experience different

The product is organised around **observable learner actions** rather than passive viewing:

- the 3D scene is the primary learning surface;
- the learner changes the conditions before running the experience;
- each world has a three-question, context-specific understanding check;
- completed mastery checks are stored on-device and update the learner's path;
- desktop and OpenXR share the same learning flow;
- no account or cloud service is required for the prototype's core loop.

Virtual labs and field trips are already established product categories. RIGOR's prototype focuses on making the **explore → manipulate → explain → demonstrate** loop the centre of each experience.

## Platforms and controls

- **Windows desktop:** WASD to move, mouse to look, E to interact, Tab to open learning worlds.
- **OpenXR:** tracked headset camera, controller pointer interaction and teleport controls. Passthrough is capability-gated and depends on the headset runtime.
- **Learning progress:** stored locally as a versioned JSON record.
- **Science runs:** computed locally from bundled model implementations.

## Build

The project uses Godot 4.8.

1. Open the project in Godot 4.8.
2. Import project resources.
3. Run the main scene at scenes/app_root.tscn.
4. Run automated checks with:
   godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

The GitHub Actions workflow validates the project, runs automated tests, exports a Windows desktop build and a generic Android OpenXR ARM64 debug APK, and captures application screenshots.

## Rendering

The desktop Forward+ renderer enables screen-space ambient occlusion and indirect lighting for more grounded contact and material depth. The Android Compatibility renderer keeps a conservative path for broader device support. Rendering quality and frame rate still need profiling on the target headset; desktop visual quality is not a substitute for headset performance testing.

## Model boundaries

The scenes are educational models, not professional engineering, hydrology or medical tools. City Under Rain is a transparent schematic catchment exercise, not a surveyed real neighbourhood or calibrated flood forecast. Model assumptions remain available in the evidence archive and exported evidence passport.

## Current validation boundary

Automated CI verifies project import, headless application flow, model checks, scenario execution, Windows export, Android APK signing/package checks and screenshots. A physical headset session, controller comfort, passthrough and headset-specific performance are not claimed as tested until validated on the actual device.

## Repository structure

- scenes/ — application and learning-world scenes
- scripts/app/ — application composition, navigation and lighting
- scripts/campus/ — immersive learning hub
- scripts/catalog/ — curated worlds and guided scenarios
- scripts/lab/ — 3D apparatus and responsive world behaviour
- scripts/ui/ — learner dashboard, world cards and assessment interface
- scripts/core/learning_progress.gd — local mastery progress
- scripts/science/ and data/ — internal calculation engines and research assets
- tests/ — automated model, interaction and application-flow checks

## License and third-party data

See the bundled data README files and source-specific notices for attribution and license details. Third-party datasets retain their own licenses and are not relicensed by this repository.
