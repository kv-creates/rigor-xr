<div align="center">

# RIGOR XR

### Immersive laboratory practicals · Chemistry learning in spatial context

**SEE THE INSTRUMENT. UNDERSTAND THE STEP. PRACTISE THE PROCEDURE.**

RIGOR XR is a first-person chemistry practical built with **Godot 4.8** for Windows desktop and Android OpenXR. Learners move through a furnished laboratory, work directly with spatial instruments, receive guided step-by-step support, observe chemistry outcomes and review evidence of their technique.

[![Godot 4.8](https://img.shields.io/badge/Godot-4.8-478CBF?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Windows x86_64](https://img.shields.io/badge/Windows-x86__64-0078D4)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![Android OpenXR](https://img.shields.io/badge/Android-OpenXR_ARM64-6B57FF)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![CI](https://img.shields.io/github/actions/workflow/status/kv-creates/rigor-xr/validate.yml?branch=main&label=automated%20validation)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)
[![MIT](https://img.shields.io/badge/Code-MIT-2D9B79)](LICENSE)

[**Play guide**](docs/USER_GUIDE.md) · [**Technical specification**](docs/TITRATION_SPEC.md) · [**Demo walkthrough**](docs/DEMO_SCRIPT.md) · [**Build and test workflow**](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

</div>

---

## The learning problem

A virtual laboratory can look convincing and still leave a first-time learner unsure **where to go, which object is interactive, what to do next or why an action matters**. Dense menus and detached instructions break the connection between spatial objects and the procedure being taught. In a real practical, learners also need repeated opportunities to rehearse a sequence, observe consequences and understand how technique errors change a result.

RIGOR XR addresses these experience gaps through a guided, object-centred workflow:

- **Discoverability:** the active instrument glows in the room and is paired with a clear interaction prompt.
- **Procedural guidance:** a persistent Field Guide card presents the next action, the reason for it and a concise technique tip.
- **Contextual feedback:** the liquid state, pH, delivered volume, endpoint and mistakes respond to the learner's sequence.
- **Repeatable practice:** learners can revisit a technique, encounter seeded faults and compare a corrected attempt.
- **Evidence for educators:** a local report summarises actions, mistakes, observations and calculated results.

These features are designed to reduce wayfinding and procedural-navigation friction in immersive learning. They are prototype capabilities, not a claim of measured learning-outcome improvement.

## What learners can do

RIGOR XR includes two connected practical stations in one furnished Chemistry Wing.

| Station | Practical challenge | Learning focus |
|---|---|---|
| **A · The Mystery Bottle** | Determine an unknown HCl concentration using 0.100 mol/L NaOH, obtain concordant titres and diagnose a hidden transfer fault. | Volumetric technique, eye-level meniscus reading, endpoint control, stoichiometry and fault diagnosis. |
| **B · Liquid–Liquid Separation** | Separate immiscible water and vegetable-oil phases, vent the funnel safely and collect each layer without cross-contamination. | Density ordering, safe sequencing, settling, interface recognition and controlled drainage. |

The stations share the laboratory space and guidance interface. Station B has its own procedure state and can be completed independently of the titration.

## Guided interaction

The Field Guide is visible throughout a practical. It identifies the next instrument, describes the action in plain language and provides a technique cue. The matching object receives an animated marker and glow, so the instruction remains tied to the learner's position in the room. The card advances when the mission state confirms an action; an incorrect technique leaves the learner with a clear correction rather than silently advancing.

This guidance is available in both practical stations and complements the object-level interaction prompts. On desktop, use the keyboard or mouse; in OpenXR, point with a controller and use the trigger.

## Station A — The Mystery Bottle

The laboratory has a standard **0.100 mol/L sodium hydroxide** solution and an unknown hydrochloric-acid sample. The learner completes the technique sequence and enters the calculated concentration on a physical bench keypad.

### Practical sequence

1. Put on safety goggles and lab gloves.
2. Condition the burette with NaOH, seat the funnel, fill the burette and remove the funnel.
3. Flush the burette tip to remove the air bubble and record the initial meniscus at eye level.
4. Use the pipette filler and 25.0 mL volumetric pipette to deliver the unknown HCl; add phenolphthalein.
5. Swirl the flask while titrating. Use faster delivery away from the endpoint and switch to dropwise flow near the first persistent pale-pink colour.
6. Record the final meniscus and repeat until two successive titres agree within **0.10 mL**.
7. Calculate the concentration and enter the result on the bench keypad.
8. Start the Transfer Bottle. PATCH, the offline repair assistant, analyses the new case history and identifies its seeded air-bubble fault.
9. Complete the transfer practical, sort the waste streams, clean the glassware and export the teacher report.

### Chemistry and technique feedback

For the monoprotic strong-acid/strong-base reaction:

\[
\mathrm{HCl + NaOH \longrightarrow NaCl + H_2O}
\]

At equivalence, the reaction uses a 1:1 mole ratio:

\[
C_{\mathrm{HCl}} =
\frac{C_{\mathrm{NaOH}}\,V_{\mathrm{eq}}}{V_{\mathrm{HCl}}}
\]

The simulation calculates pH from the current acid moles, hydroxide moles and total liquid volume. Technique errors alter the measured or delivered state: residual burette water dilutes the titrant, an unflushed bubble consumes displacement, a funnel left in place can add unmetered titrant, a dirty flask contributes base, meniscus parallax changes a reading, a short aliquot changes the acid moles and endpoint overshoot adds excess hydroxide.

The dilution question makes a key concept observable: added water changes concentration and instantaneous pH, but does not change the moles of HCl that must be neutralised.

The titration flask can be picked up and returned beneath the burette. Releasing it near the placement anchor snaps it into alignment; releasing it elsewhere leaves it under normal physics. The placement cue and Field Guide help the learner return it before dispensing. Moving the flask preserves its contents.

The primary unknown is authored at 0.0840 mol/L HCl. The transfer case uses a different concentration and a separately seeded technique fault so the learner must diagnose a fresh situation.

## Station B — Liquid–Liquid Separation

Station B uses **55 mL of water** and **45 mL of vegetable oil**. The phases are immiscible. The reference densities are approximately 0.998 g/mL for water and 0.910 g/mL for vegetable oil, so the less-dense oil forms the upper layer.

### Separation sequence

1. Predict the layer order using the relative densities.
2. Secure the stopper and keep the stopcock closed.
3. Invert the funnel while holding the stopper.
4. Vent briefly with the outlet directed away from people.
5. Return the funnel upright and allow the two phases to settle.
6. Remove the stopper and position a clean aqueous receiver.
7. Drain the denser lower water phase and close the stopcock when the interface reaches the tap.
8. Transfer the remaining upper oil phase through the top into its separate receiver.

The station includes deliberate errors for unsafe vent direction, incorrect density prediction, incorrect stopper sequence, premature drainage, missing receiver and interface overrun. A reset control enables another attempt.

During settling, the Field Guide shows progress. At the interface, close the stopcock before using the separate oil-transfer interaction to complete the station.

## Runtime screenshots

The following are individual gameplay captures from the running Godot application. Each image documents a distinct learner state; screenshots are not combined into a collage.

### 01 — The furnished Chemistry Wing

Explore the room and locate the two practical areas before interacting with the apparatus.

![Furnished Chemistry Wing](docs/screenshots/gameplay/00-mystery-bottle-lab.png)

### 02 — Burette preparation

The burette, funnel and stock solution are presented as spatial instruments in the preparation sequence.

![Burette preparation](docs/screenshots/gameplay/01-burette-preparation.png)

### 03 — Measured acid aliquot

The learner transfers a 25.0 mL sample into the titration flask using volumetric glassware.

![Prepared aliquot](docs/screenshots/gameplay/02-prepared-aliquot.png)

### 04 — Endpoint observation

The indicator response shows the simulated pink state after titrant delivery. The displayed pH can be above the first pale-pink endpoint if the learner overshoots.

![Pink endpoint](docs/screenshots/gameplay/03-pink-endpoint.png)

### 05 — Result accepted

A valid concentration restores the Chemistry Wing power relay and advances the practical to the transfer case.

![Power restored](docs/screenshots/gameplay/04-power-restored.png)

### 06 — Station B: separating funnel

The second practical focuses on the physical sequence for separating two liquid phases.

![Separating funnel station](docs/screenshots/gameplay/05-separating-funnel-station.png)

### 07 — Separated phases

The completed state shows the aqueous and oil phases collected separately.

![Separated water and oil phases](docs/screenshots/gameplay/06-separated-liquid-phases.png)

### 08 — Flask alignment and placement

The flask is aligned beneath the burette during titration. The placement cue helps when returning a held flask to the anchor.

![Flask aligned beneath the burette](docs/screenshots/gameplay/07-flask-aligned.png)

<details>
<summary>Additional interaction captures</summary>

#### Flask placement cue

![Flask placement indicator](docs/screenshots/gameplay/08-flask-placement-indicator.png)

#### Station B drainage

![Station B at the interface](docs/screenshots/gameplay/09-station-b-drainage.png)

#### Station B completion

![Station B completed](docs/screenshots/gameplay/10-station-b-complete.png)

</details>

## Desktop and OpenXR controls

| Action | Windows desktop | Android OpenXR |
|---|---|---|
| Move / look | W / A / S / D and mouse | Head tracking |
| Interact with highlighted object | E or left click | Controller trigger |
| Grab / drop an instrument | F | Controller grip |
| Throw a held instrument | G | Release grip to drop |
| Rotate a held instrument | Hold N and move mouse | Controller hand pose |
| Step the titration stopcock | Mouse wheel while aimed at handle | Hold right grip and roll wrist while aimed at handle |
| Pause / accessibility | Esc | Right-controller menu |

Grabbable instruments use physical rigid bodies and spring-constrained hand interaction. The visual laboratory includes a furnished science room, volumetric glassware, a compound microscope, safety glasses and nitrile gloves. Paarth's contribution adds the microscope and PPE GLB models, equipment pickup visuals and glove-equipping animations. Asset provenance and licence details are recorded in the third-party notices and asset licence register.

## Teacher evidence and privacy

The Station A clipboard exports a local CSV and HTML report under Godot's user:// directory. The report records technique actions, case and trial identifiers, meniscus viewing angles, reading offsets, mistakes, titres, entered and calculated concentration, and final relative error.

- mystery_bottle_teacher_report.csv
- mystery_bottle_teacher_report.html

The practical and PATCH diagnosis operate locally. The project does not require a learner account, cloud service, online roster or personal data.

## Validation and builds

The GitHub Actions workflow pins **Godot 4.8.0** and runs the project's automated gates on pushes and pull requests:

- Project resource import and chemistry/scene tests.
- First-person movement, collision and prop-physics regression.
- Negative and successful Mystery Bottle end-to-end playthroughs.
- Station B density, safety-sequence and separation playthroughs.
- Runtime gameplay screenshot capture.
- Windows x86_64 export with SHA-256 verification.
- Android ARM64 OpenXR APK export and package, ABI and OpenXR-payload checks.

The workflow's latest run and downloadable build artifacts are available from the Actions page. A successful automated export verifies the build pipeline; educator review and physical-device acceptance should still be completed on the intended Windows machine and headset.

## Run locally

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

The furnished Chemistry Wing GLB, models and textures are committed. Blender is not required for normal import, run or export.

### Clone, import and launch

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr

godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . --script res://tests/run_mistake_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_separation_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_flask_placement.gd
~~~

Open the project.godot file in Godot and run the scenes/main.tscn scene.

### Refresh gameplay captures

Run these commands with a graphical Godot renderer available. They launch the running scene and write PNGs to `docs/screenshots/gameplay/`.

~~~bash
godot --xr-mode off --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/capture_full_gameplay.gd
godot --xr-mode off --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/capture_separation_station.gd
godot --xr-mode off --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/capture_flask_alignment.gd
godot --xr-mode off --rendering-method gl_compatibility --audio-driver Dummy --path . --script res://tests/capture_station_b_steps.gd
~~~

### Export

Use the matching Godot export templates and repository export presets.

~~~bash
mkdir -p dist/windows
godot --headless --xr-mode off --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"

mkdir -p dist/android
godot --headless --xr-mode off --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
~~~

Distribute RIGOR-XR.exe and RIGOR-XR.pck together. The Android APK generated by the workflow is a debug evaluation build.

## Repository map

~~~text
scenes/
  main.tscn                             First-person Chemistry Wing entry
scripts/
  game/                                 Game root, mission definitions and signals
  science/                              Titration chemistry and calculations
  lab/
    lab_environment.gd                  Runtime mounts, HUD and mission routing
    titration/                          Mystery Bottle state, props, Field Guide and report
    separation/                         Density model, separating funnel and Station B
  player/                               Desktop first-person movement and interaction
  ui/                                   Accessibility and pause panel
  senses/                               Captions and optional sensory cues
  xr/                                   OpenXR session, pointers, teleport and controls
assets/
  models/chemistry_lab/                 Furnished laboratory and source assets
  models/props/                         Microscope, PPE and instrument models
  audio/                                Sound cues and music
  textures/                             Lab materials and diagrams
  licenses/                             Asset and contributor provenance
tests/                                  Science, physics and end-to-end validation
docs/
  screenshots/gameplay/                 Individual runtime evidence captures
  USER_GUIDE.md                         Desktop and OpenXR player instructions
  TITRATION_SPEC.md                     Chemistry and assessment specification
  DEMO_SCRIPT.md                        Presentation walkthrough
~~~

## Credits and licensing

RIGOR XR application code is licensed under the MIT License. Third-party models, textures and audio retain their respective licences and attribution requirements; see the third-party notices and asset licence registers. Paarth's microscope and PPE contribution is retained in the project with its source and licence provenance.
