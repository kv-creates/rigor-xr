<div align="center">

# RIGOR XR

### Immersive chemistry practicals in spatial context

**SEE THE INSTRUMENT. UNDERSTAND THE STEP. PRACTISE THE PROCEDURE.**

A guided first-person Chemistry Wing built with **Godot 4.8**. Learners work directly with spatial laboratory equipment, follow a Field Guide that highlights the next action, observe chemistry outcomes and review their technique.

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Windows](https://img.shields.io/badge/Windows-x86__64-0078D4)](docs/BUILD_WINDOWS_ANDROID.md)
[![Android OpenXR](https://img.shields.io/badge/Android-OpenXR_ARM64-6B57FF)](docs/BUILD_WINDOWS_ANDROID.md)
[![CI](https://img.shields.io/github/actions/workflow/status/kv-creates/rigor-xr/validate.yml?branch=main&label=validation)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![MIT](https://img.shields.io/badge/Code-MIT-2D9B79)](LICENSE)

[Player guide](docs/USER_GUIDE.md) · [Scientific models](docs/SCIENTIFIC_MODELS.md) · [Architecture](docs/ARCHITECTURE.md) · [Demo walkthrough](docs/DEMO_SCRIPT.md) · [Build guide](docs/BUILD_WINDOWS_ANDROID.md) · [Actions & builds](https://github.com/kv-creates/rigor-xr/actions)

</div>

---

## The experience

RIGOR XR is designed around a practical learning problem: a realistic virtual laboratory is not enough if a first-time learner cannot tell **where to go, which instrument is active, what action comes next or why it matters**.

The project brings instructions into the laboratory rather than separating them into long menus. The active apparatus receives a visible highlight, while a persistent Field Guide presents one action, a short explanation and a technique cue. The guide advances only when the mission state confirms the action. Incorrect actions produce a correction or recovery path instead of silently progressing.

![RIGOR XR Chemistry Wing](docs/screenshots/gameplay/00-mystery-bottle-lab.png)

### What is included

| Capability | Learner experience |
|---|---|
| **Object-centred guidance** | A highlighted target and Field Guide connect the next instruction to the actual instrument in the room. |
| **Interactive apparatus** | Pick up, position and release selected glassware; use physical controls for the practical actions. |
| **Live chemistry feedback** | Titrant delivery, pH, volume, endpoint state, liquid phases and technique mistakes respond to the learner's sequence. |
| **Recovery and repeat practice** | Seeded technique faults and Station B reset paths let learners diagnose, correct and repeat. |
| **Educator evidence** | Local reports summarise actions, errors, readings and calculated results without requiring a learner account. |

## Two practical stations

### Station A — The Mystery Bottle

Determine the concentration of an unknown hydrochloric acid sample using **0.100 mol/L sodium hydroxide** and a **25.0 mL** acid aliquot.

The learner prepares the burette, clears the tip, reads the meniscus at eye level, prepares the sample, adds phenolphthalein and titrates to the first persistent pale-pink endpoint. Repeated titres are checked for concordance before the concentration is entered.

The simulation includes technique-dependent effects such as residual burette water, a trapped air bubble, an unremoved filling funnel, a contaminated flask, meniscus parallax, an incorrect aliquot and endpoint overshoot. After the primary result, PATCH provides an offline diagnosis of a separately seeded transfer-case fault.

For the monoprotic reaction

\[
\mathrm{HCl + NaOH \longrightarrow NaCl + H_2O}
\]

the concentration is calculated from the 1:1 equivalence relationship

\[
C_{\mathrm{HCl}} =
\frac{C_{\mathrm{NaOH}}\,V_{\mathrm{eq}}}{V_{\mathrm{HCl}}}.
\]

The titration flask can be picked up and returned beneath the burette. A placement indicator appears while it is held; releasing it close to the anchor snaps it upright into alignment. A flask left away from the anchor remains subject to normal physics, and titrant delivery is blocked until the flask is correctly positioned.

### Station B — Liquid–Liquid Separation

Separate **55 mL of water** and **45 mL of vegetable oil** using a separating funnel.

The learner predicts the layer order, secures the stopper, inverts the funnel, vents it away from people, returns it upright and waits for the phases to settle. The lower aqueous phase is drained first; the stopcock is closed at the interface before the upper oil phase is transferred separately.

The Field Guide follows the full ten-action sequence. The practical includes mistakes such as unsafe vent direction, premature drainage, missing receiver placement and interface overrun, with an explicit station reset for recovery.

## Gameplay gallery

Each image is generated from the running Godot application. The gallery follows the two practicals from preparation through completion.

| Laboratory overview | Burette preparation |
|---|---|
| ![Chemistry laboratory](docs/screenshots/gameplay/00-mystery-bottle-lab.png) | ![Burette preparation](docs/screenshots/gameplay/01-burette-preparation.png) |
| **Measured acid aliquot** | **Pink endpoint** |
| ![Prepared aliquot](docs/screenshots/gameplay/02-prepared-aliquot.png) | ![Pink endpoint](docs/screenshots/gameplay/03-pink-endpoint.png) |
| **Accepted titration result** | **Station B apparatus** |
| ![Power restored](docs/screenshots/gameplay/04-power-restored.png) | ![Separating funnel station](docs/screenshots/gameplay/05-separating-funnel-station.png) |
| **Interface at the stopcock** | **Separated liquid phases** |
| ![Interface at tap](docs/screenshots/gameplay/06-station-b-interface-at-tap.png) | ![Separated phases](docs/screenshots/gameplay/07-separated-liquid-phases.png) |

## Controls

| Action | Windows desktop | Android OpenXR |
|---|---|---|
| Move / look | W / A / S / D + mouse | Head tracking |
| Use highlighted instrument | E or left click | Controller trigger |
| Pick up / drop instrument | F | Controller grip |
| Throw held object | G | Release grip to drop |
| Rotate held instrument | Hold N + move mouse | Controller hand pose |
| Step titration stopcock | Mouse wheel while aimed at the handle | Hold right grip and roll wrist while aimed at the handle |
| Pause / comfort settings | Esc | Right-controller menu |

The in-app movement legend remains visible during the practical. **E** performs the highlighted laboratory action; **F** physically picks up or drops an instrument.

## Run on Windows — no headset required

The desktop build is the recommended way to explore and test the project on a regular Windows PC. An XR headset is not required for desktop mode.

### Requirements

- Godot **4.8.0 Standard** editor.
- Matching Godot 4.8.0 export templates only if you plan to export a build.
- Windows x86_64 for the packaged desktop application.

### Launch from source

1. Clone the repository.
2. Open the repository's `project.godot` file in Godot 4.8.0.
3. Allow the initial resource import to finish.
4. Press **F6** only when you want to run an individual scene; press **F5** to launch the configured project main scene.

Command-line launch:

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr

# Import project resources once.
godot --headless --xr-mode off --editor --path . --quit

# Launch the configured main scene in desktop mode.
godot --xr-mode off --path .
~~~

### Export a Windows build

~~~bash
mkdir -p dist/windows
godot --headless --xr-mode off --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"
~~~

Keep **RIGOR-XR.exe** and its generated **RIGOR-XR.pck** together in the same folder.

### Android OpenXR build

The Android target is an ARM64 OpenXR evaluation build. The automated workflow configures JDK 17, Android SDK platform 36, build tools 36.1.0, NDK 29.0.14206865 and the Godot 4.8.0 Android export templates. The workflow verifies the APK signature, package identifier, ARM64 Godot library and OpenXR action-map payload.

Download the Windows and Android build artifacts from [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml). The Android artifact is a debug/evaluation APK, not a Play Store release.

## Automated validation

The `Validate RIGOR XR Chemistry Lab Practicals` workflow is configured to:

- Import the Godot project and run chemistry/scene contract tests.
- Check first-person movement, collision and prop physics.
- Run negative and successful titration playthroughs.
- Run the Station B separation and recovery playthrough.
- Run the flask-placement regression, including misalignment gating, snap alignment and chemistry-state preservation.
- Capture the gameplay gallery from the running application.
- Export a Windows x86_64 build and an Android ARM64 OpenXR APK.
- Verify build outputs and generate SHA-256 checksums.

Run the same automated checks locally:

~~~bash
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . res://tests/run_player_physics.tscn
godot --headless --xr-mode off --path . --script res://tests/run_mistake_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_separation_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_flask_placement.gd
~~~

A passing automated export verifies the build pipeline. It does not replace educator review or acceptance testing on the intended physical headset. Desktop mode can be evaluated without XR hardware.

## Teacher evidence and privacy

Station A can export a local CSV and HTML teacher report under Godot's `user://` directory. The report records practical actions, case/trial identifiers, meniscus viewing angles, reading offsets, mistakes, titres, entered and calculated concentration and final relative error.

The core practicals and PATCH diagnosis run locally. RIGOR XR does not require learner accounts, a cloud roster or a remote inference service for the documented learning flow.

## Project structure

~~~text
scenes/
  main.tscn                         Chemistry Wing entry scene
scripts/
  game/                             Mission definitions and signals
  lab/
    titration/                      Mystery Bottle state, apparatus and reports
    separation/                     Separating-funnel mission and station builder
  player/                           Desktop movement and physical interaction
  xr/                               OpenXR session, pointers and teleport controls
  ui/                               Shared visual theme and system menu
  science/                          Titration chemistry calculations
  senses/                           Captions and optional sensory cues
assets/
  models/                           Furnished laboratory and apparatus
  textures/                         Materials and diagrams
  audio/                            Sound cues and music
  licenses/                         Asset provenance and licensing records
tests/                              Science, physics and end-to-end regression tests
docs/                               User, build, architecture and scientific references
~~~

## Project documentation

| Document | Purpose |
|---|---|
| [Player guide](docs/USER_GUIDE.md) | First-time navigation, controls and both practical sequences |
| [Scientific models](docs/SCIENTIFIC_MODELS.md) | Chemistry and physical assumptions |
| [Titration specification](docs/TITRATION_SPEC.md) | Mission states, calculations and assessment details |
| [Chemistry Wing](docs/CHEMISTRY_WING.md) | Room and station layout |
| [Architecture](docs/ARCHITECTURE.md) | Runtime structure and responsibilities |
| [Build pipeline](docs/BUILD_PIPELINE.md) | Automated exports and validation |
| [Build guide](docs/BUILD_WINDOWS_ANDROID.md) | Windows and Android setup |
| [Known limits](docs/KNOWN_LIMITS.md) | Current limitations and acceptance notes |
| [Third-party notices](THIRD_PARTY_NOTICES.md) | Asset and dependency attribution |

### Submission files

- [Final presentation — PDF](RIGOR-XR-Realms-Final.pdf)
- [Final presentation — editable PowerPoint](RIGOR-XR-Realms-Final.pptx)
- [Demo walkthrough](docs/DEMO_SCRIPT.md)

## License

The project code is released under the [MIT License](LICENSE). Individual third-party models, textures, fonts and audio assets may have separate terms; see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the asset licence records before redistributing the full project.
