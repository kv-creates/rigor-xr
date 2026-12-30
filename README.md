<div align="center">

# RIGOR XR

### IMMERSIVE CHEMISTRY PRACTICALS · THE MYSTERY BOTTLE + STATION B

**FROM TECHNIQUE TO EVIDENCE.**

A first-person chemistry training experience built with **Godot 4.8** for Windows desktop and Android OpenXR. Perform volumetric analysis in a furnished laboratory, diagnose technique faults, and separate immiscible liquids using a physical-world interaction sequence.

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Windows x86_64](https://img.shields.io/badge/Windows-x86__64-0078D4)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![Android OpenXR](https://img.shields.io/badge/Android-OpenXR_ARM64-6B57FF)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![CI](https://img.shields.io/github/actions/workflow/status/kv-creates/rigor-xr/validate.yml?branch=main&label=release%20validation)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![MIT](https://img.shields.io/badge/Code-MIT-2D9B79)](LICENSE)

[**Latest validation**](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) · [Player guide](docs/USER_GUIDE.md) · [Technical specification](docs/TITRATION_SPEC.md) · [Demo script](docs/DEMO_SCRIPT.md)

</div>

---

## Overview

RIGOR XR turns laboratory technique into a navigable, first-person experience. Learners do not operate a graph, slider panel or “Run Model” control. They inspect the bench, identify the apparatus, carry out each operation on a physical 3D object, observe the result and correct mistakes.

The project contains two self-contained practical stations in one furnished Chemistry Wing:

| Station | Practical | Learning focus |
|---|---|---|
| **A · The Mystery Bottle** | Determine an unknown HCl concentration with 0.100 mol/L NaOH, obtain concordant titres and diagnose an unseen transfer fault. | Volumetric technique, meniscus observation, endpoint judgement, stoichiometry and evidence-based correction. |
| **B · Liquid–Liquid Separation** | Separate a water/vegetable-oil mixture in a separating funnel, vent safely, collect the denser lower phase and transfer the upper phase separately. | Density ordering, pressure-release sequence, settling, interface observation and controlled drainage. |

Station B is an optional bench practical with its own state machine. It does not replace or interfere with the Mystery Bottle titration.

## Station A — The Mystery Bottle

The Chemistry Wing is offline. A stock bottle contains **0.100 mol/L sodium hydroxide**, while the concentration of the unlabelled hydrochloric-acid sample is unknown. The learner must complete the practical and enter the calculated result on a physical bench keypad.

### Practical flow

1. Put on virtual safety goggles and lab gloves.
2. Condition the burette with NaOH, seat the funnel, fill the burette and remove the funnel.
3. Flush the burette tip until the air bubble is cleared.
4. Read the bottom of the meniscus at eye level. The simplified parallax model responds to the live camera viewing angle.
5. Use the pipette filler and a 25.0 mL volumetric pipette to deliver the unknown HCl; add phenolphthalein.
6. Swirl the flask, control the stopcock and switch to dropwise delivery near the endpoint. The indicator is modelled as pink from approximately pH 8.2.
7. Repeat until two consecutive titres agree within **0.10 mL**.
8. Enter the calculated concentration on the physical keypad. A correct result restores the Chemistry Wing power relay.
9. Start the unseen transfer bottle. The offline repair robot analyses the current case's technique history, identifies its hidden air-bubble fault and provides a correction.
10. Complete the transfer titration, sort acid/base/neutralised waste, clean the glassware and export the teacher report from the physical clipboard.

### Chemistry model

For the monoprotic strong-acid/strong-base reaction:

\[
\mathrm{HCl + NaOH \longrightarrow NaCl + H_2O}
\]

At equivalence, the acid and base have reacted in a 1:1 mole ratio:

\[
C_{\mathrm{HCl}} =
\frac{C_{\mathrm{NaOH}}\,V_{\mathrm{eq}}}{V_{\mathrm{HCl}}}
\]

The simulation calculates pH continuously from the **actual acid moles, hydroxide moles and total liquid volume** in the flask. It does not use a pre-authored progress curve. Technique faults alter the underlying state: residual burette water dilutes the titrant; an unflushed bubble consumes measured displacement; a funnel left in place can add unmetered titrant; a dirty flask contributes base; meniscus parallax changes the reading; a short aliquot changes the acid moles; and endpoint overshoot adds excess hydroxide.

Adding distilled water changes concentration and instantaneous pH, but it does not change the amount of HCl in the flask. The learner must explain why dilution does not change the equivalence titre.

The primary unknown is authored at 0.0840 mol/L HCl. The transfer case uses a different unknown value and a seeded fault so the player must diagnose a fresh situation rather than repeat the previous answer.

## Station B — Liquid–Liquid Separation

Station B uses a physical separating funnel containing **55 mL of dyed water** and **45 mL of vegetable oil**. The liquids are immiscible and form two layers. The current teaching reference densities are approximately **0.998 g/mL for water** and **0.910 g/mL for vegetable oil**; the less-dense oil forms the upper layer.

### Separation sequence

1. Predict the layer order from the relative densities.
2. Secure the stopper and confirm that the stopcock is closed.
3. Invert the funnel while holding the stopper.
4. Vent briefly with the funnel directed **away from people** to release trapped pressure.
5. Return the funnel upright and allow the phases to settle until the boundary is clear.
6. Remove the stopper before drainage so air can enter the funnel.
7. Position a clean receiver under the tap and drain the denser lower aqueous phase.
8. Watch the water/oil interface and close the stopcock as soon as the boundary reaches the tap. Keeping it open too long contaminates the lower-phase receiver with oil.
9. Transfer the upper oil phase through the top of the funnel into its own receiver.

The station includes deliberate technique faults for unsafe vent direction, incorrect density prediction, inversion without a stopper, premature drainage, missing receiver, early closure and interface overrun. A reset control lets learners repeat the station after a mistake.

The density values are simplified room-temperature teaching references. This is an immiscible demonstration, not a solvent-extraction procedure or a model of every commercial oil formulation.

## Live gameplay captures

The following images are **runtime captures from the Godot game**, generated by the repository's headless rendering scripts and checked by CI for valid image size. They are not Blender previews, mock-ups or concept art.

| Mystery Bottle lab | Burette preparation |
|---|---|
| ![Mystery Bottle lab](docs/screenshots/gameplay/00-mystery-bottle-lab.png) | ![Burette preparation](docs/screenshots/gameplay/01-burette-preparation.png) |

| Prepared aliquot | Pink endpoint |
|---|---|
| ![Prepared aliquot](docs/screenshots/gameplay/02-prepared-aliquot.png) | ![Pink endpoint](docs/screenshots/gameplay/03-pink-endpoint.png) |

| Power restored | Station B · separating funnel |
|---|---|
| ![Power restored](docs/screenshots/gameplay/04-power-restored.png) | ![Separating funnel station](docs/screenshots/gameplay/05-separating-funnel-station.png) |

| Station B · separated phases |
|---|
| ![Separated water and oil phases](docs/screenshots/gameplay/06-separated-liquid-phases.png) |

## Controls

Selected lab tools are live rigid bodies rather than camera-parented props. The pipette, pipette filler, funnel, stock bottle, indicator dropper, water bottle and titration flask can be picked up, moved against the room geometry and dropped; the desktop hand uses a damped spring so held objects retain collision response.

| Action | Windows desktop | Android OpenXR |
|---|---|---|
| Move / look | W / A / S / D and mouse | Head tracking |
| Interact with highlighted object | E or left click | Controller trigger |
| Grab / drop a grabbable instrument | F | Controller grip |
| Throw a held instrument | G | Not available; release grip to drop |
| Rotate a held object | Hold N and move mouse | Controller hand pose |
| Step titration stopcock | Mouse wheel while aimed at handle | Hold right grip and roll wrist while aimed at handle |
| Pause / accessibility | Esc | Right-controller menu |

The pause panel is for captions and comfort settings. Laboratory procedures are performed on the 3D apparatus.

## What the simulation teaches—and does not

**The game trains procedure, observation and judgement, not real stopcock or pipette feel.** It teaches the order of operations, eye-level meniscus observation, flow decisions, endpoint judgement, concordance, density ordering, safe venting, interface observation and error diagnosis.

It does **not** reproduce real stopcock torque, valve friction, pipette-filler resistance, grip force, glass contact or laboratory pressure. Controller haptic pulses are optional cues, not measured mechanical resistance. Layer settling and liquid drainage are simplified teaching models, not fluid-dynamics or equipment-calibration simulations.

RIGOR XR is a training simulation. It is not a live chemical laboratory, a safety certification or a replacement for supervised practice with real equipment.

## Teacher evidence and privacy

The physical clipboard exports a local CSV and HTML report under Godot's `user://` directory. The titration report records technique actions, case/trial identifiers, meniscus viewing angles, reading offsets, mistakes, titres, entered and calculated concentration, and final relative error.

- `user://mystery_bottle_teacher_report.csv`
- `user://mystery_bottle_teacher_report.html`

The project does not require a cloud service, learner account, roster or personal data. The offline repair robot diagnoses from local mission/action evidence.

## Automated validation and build downloads

The [GitHub Actions validation workflow](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) pins **Godot 4.8.0** and runs these gates on the exact commit under test:

| Gate | Automated coverage |
|---|---|
| Project import | Godot resource and script import |
| Chemistry and scene tests | HCl/NaOH stoichiometry, live pH, dilution invariance, indicator threshold, measurement faults, interaction contract, audio assets, XR wrist-step helper and Station B density model |
| Mystery Bottle mistake matrix | One physical-object route for every currently recorded titration mistake |
| Mystery Bottle correct route | Two concordant titres, wrong keypad entry and correction, power restoration, transfer diagnosis, accepted transfer, waste sorting and teacher-report export |
| Station B mistake matrix | Negative cases for unsafe venting, incorrect phase order, stopper sequence, drainage and interface overrun |
| Station B correct route | Density prediction, stopper, inversion, safe vent, settling, stopper removal, lower-layer drainage, interface closure and upper-layer transfer |
| Runtime screenshots | Seven PNGs captured from the running game |
| Windows build | Windows x86_64 export and SHA-256 verification |
| Android build | ARM64 OpenXR APK export, package/signature/ABI/OpenXR payload checks and SHA-256 verification |

**Latest validated two-station release:** [post-merge main validation run](https://github.com/kv-creates/rigor-xr/actions/runs/52741229473) passed on merge commit `f8a93c9ab73bebe01e4db39c7b1644bd498652fd`. The run includes Godot 4.8 import, chemistry and scene tests, all recorded titration and separation mistake routes, both correct end-to-end practicals, seven live gameplay captures, Windows x86_64 export, and Android ARM64 OpenXR APK verification and checksum. The screenshot gallery is committed on current `main` at `06bf4bc80b65222fc893a01a2bc1ec474297de26`.

### Verified build and evidence downloads

These artifacts were uploaded by the successful [main validation run](https://github.com/kv-creates/rigor-xr/actions/runs/52741229473):

- [**Windows x86_64 build**](https://api.github.com/repos/kv-creates/rigor-xr/actions/artifacts/18236367800/zip) — executable, PCK and SHA-256 manifest.
- [**Android ARM64 OpenXR debug APK**](https://api.github.com/repos/kv-creates/rigor-xr/actions/artifacts/18236869086/zip) — APK and SHA-256 checksum.
- [**Seven live gameplay captures and test logs**](https://api.github.com/repos/kv-creates/rigor-xr/actions/artifacts/18237705422/zip) — five Mystery Bottle views, two Station B views and run logs.

The Android package is a debug evaluation build, not a production Play Store release. A green CI run verifies automated export and package checks for that commit; it does not certify physical headset comfort, Windows-device performance or manual hardware acceptance.

## Build from source

### Requirements

| Component | Version |
|---|---|
| Engine | Godot 4.8.0 Standard |
| Export templates | Matching Godot 4.8.0 templates |
| Windows target | x86_64 |
| Java for Android | JDK 17 |
| Android SDK platform | 36 |
| Android build tools | 36.1.0 |
| Android NDK | 29.0.14206865 |
| XR target | Android ARM64 OpenXR runtime |

The furnished Chemistry Wing GLB, models and textures are committed. Blender is not required for a normal import, run or export.

### Clone, import and run

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr

godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . --script res://tests/run_mistake_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_separation_playthrough.gd
~~~

Open `project.godot` in Godot and run `scenes/main.tscn`.

### Export

Use the matching Godot export templates and the export presets committed in the repository.

~~~bash
mkdir -p dist/windows
godot --headless --xr-mode off --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"

mkdir -p dist/android
godot --headless --xr-mode off --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
~~~

Distribute `RIGOR-XR.exe` and `RIGOR-XR.pck` together. The Android APK is a debug build intended for development and evaluation; it is not a signed production Play Store release.

## Manual acceptance checklist

These checks require actual target hardware. CI export success is not a substitute.

- [ ] Windows: launch the exported executable/PCK pair and complete the Mystery Bottle practical.
- [ ] Windows: test the mouse-wheel stopcock, physical keypad, accessibility panel and teacher CSV/HTML export.
- [ ] Windows: complete Station B, including safe venting and closure at the phase interface.
- [ ] Android headset: install the ARM64 APK and verify immersive OpenXR entry and both controller pointers.
- [ ] Headset: test right-grip wrist-roll stopcock input, trigger/grip mapping, teleport and seated mode.
- [ ] Headset: complete Station B and assess reach, readability, comfort, frame pacing, thermal behaviour and battery use.
- [ ] Educator review: check virtual PPE prompts, endpoint explanation, venting language, waste guidance and teacher-report usefulness.

No physical Windows PC or headset validation is claimed by the CI results.

## Repository map

~~~text
scenes/
  main.tscn                             Single first-person lab entry
  lab/                                  Furnished Chemistry Wing scene
  senses/                               Optional Nemotron sensory mount
scripts/
  game/                                 Game root, mission definition, shared signals
  science/
    titration_chemistry.gd              HCl/NaOH stoichiometry and pH helpers
  lab/
    lab_environment.gd                  Runtime mounts and mission routing
    titration/                          Mystery Bottle state, props, HUD, robot, report
    separation/                         Density model, funnel props and Station B state
  player/                               Desktop first-person movement and interaction
  ui/                                   Accessibility-only pause panel
  audio/                                Audio manager and procedural fallbacks
  senses/                               Captions and optional substitute cues
  xr/                                   OpenXR session, pointer, teleport and controls
assets/
  models/chemistry_lab/                 Furnished lab and source assets
  audio/                                Reviewed CC0 cues and procedural audio support
  textures/                             Lab materials and textures
  licenses/                             Third-party and contributor provenance
tests/
  run_tests.gd                          Science and scene-contract tests
  run_mistake_playthrough.gd            Titration negative routes
  run_full_playthrough.gd               Correct two-case titration route
  run_separation_playthrough.gd         Station B negative and success routes
  capture_full_gameplay.gd              Five Mystery Bottle runtime captures
  capture_separation_station.gd         Two Station B runtime captures
docs/
  TITRATION_SPEC.md                     Runtime nodes and interaction contracts
  USER_GUIDE.md                         Player instructions
  DEMO_SCRIPT.md                        Presentation walkthrough
  handoff/                              GPT, Antigravity and Nemotron notes
.github/workflows/
  validate.yml                          CI tests, live capture and platform exports
~~~

## Licensing

Original project code is MIT-licensed. See [LICENSE](LICENSE), [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the provenance registers in `assets/licenses/` for third-party asset details. Station B geometry is original project code; its liquid visuals use built-in Godot meshes and materials.
