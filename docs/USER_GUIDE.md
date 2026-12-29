# RIGOR XR — player quick start

RIGOR XR is a first-person spatial science game. Enter a laboratory, walk around the apparatus, use physical controls on the instrument bench and run the local science model to see what changes.

## 1. Enter a laboratory

Launch the app into the learning hub. Open the world directory with **Tab**, select one of the ten rooms, or walk up to a marked portal and press **E**. The lab camera is attached to the player; you are inside the room rather than looking at an orbit-camera preview.

## 2. Desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Move inside the lab |
| Mouse movement | Look around while pointer capture is active |
| Right mouse button | Toggle pointer capture / release the cursor |
| Shift | Sprint |
| Space | Jump |
| E or left click | Use the highlighted instrument switch or apparatus |
| F | Pick up the highlighted prop; press again to throw it |
| R | Run the current science model |
| Tab | Open or close the learning-world directory |
| F1 | Toggle the field guide |
| Esc | Release the mouse cursor |

Right-click once to switch into mouse-look mode. Right-click again or press Esc to release the pointer so you can use the HUD. The small HUD displays the current world, essential controls and model consequence.

## 3. Change and run an experiment

1. Walk to the instrument console.
2. Aim at a physical **+** or **−** switch and press E / left click.
3. Watch the numeric readout on the console change. Some measured datasets have discrete source conditions; those controls step only through available records.
4. In Chemistry, first commit **RISE**, **FALL** or **SAME** on the physical prediction pad. The reaction model stays locked until this physical prediction is recorded. Other worlds do not require this gate.
5. Press the physical green **RUN** switch or press **R**.
6. Watch the apparatus respond and read the consequence panel.
7. Change another condition and run again to compare outcomes.

There are no on-screen parameter sliders. The result uses the values currently displayed on the physical instrument console. Chemistry is a deliberate exception to the optional prediction flow: its RISE / FALL / SAME bench pad must be committed before a run.

## 4. Explore and handle props

Each room includes a movable specimen crate and a breakable sample bottle. Aim at a prop and press **E** or left click to pick it up. Press **F** to throw the held object. A hard impact can break the glass sample into physics-driven fragments.

The first-person work gloves animate when the player reaches for an interactable. The environment is designed for bounded movement within the lab; collision walls prevent walking out of the room.

## 5. The ten learning rooms

- **City Under Rain** — explore green infrastructure, hard surfaces and detention storage in a schematic stormwater model.
- **Bridge Builder** — change bridge span, load and material stiffness and watch the segmented beam deflect.
- **The Moving Swing** — explore pendulum length, release angle and gravity.
- **Particle Playground** — change diffusion rate, chamber size and elapsed time.
- **Reaction Kinetics** — explore how temperature affects a source-bounded reaction-rate model.
- **The CO₂ Record** — compare NOAA atmospheric observations against a selected baseline year.
- **Earthquake Atlas** — filter a fixed USGS-ComCat-derived catalogue snapshot.
- **OpenFlume Flow** — inspect source-measured PIV velocity profiles across recorded gate conditions.
- **Exoplanet Archive** — filter a fixed NASA confirmed-planet snapshot and view representative catalogue records.
- **Battery Recovery** — select a cell, conditioning mode and available SOC trace to inspect measured OCV relaxation.

## 6. Understanding check and educator view

After a successful model run, a short understanding check can be completed using what you observed. Most worlds use three prompts; Chemistry uses three explanation questions plus a 1700 K transfer case outside the 1250–1650 K fit range. A wrong answer can be retried after feedback. Progress and responses are stored locally on the device. The educator view summarises device-local completion and evidence.

**Not implemented:** named learner accounts, class rosters, multi-device synchronisation, cloud storage or a remote teacher portal. Progress is not automatically uploaded.

## 7. Android OpenXR

The generic Android ARM64 OpenXR debug APK supports controller-ray selection and teleportation. Aim at an interactable and use the controller trigger. Aim at a marked floor and use the trigger to teleport. Trigger interaction can pick up / throw grabbable props; the grip-click action is also supported for grab/release.

This is not a device-certified release. Test head and controller tracking, text readability, interaction reach, teleport comfort, sustained frame rate and thermals on the exact headset/runtime. The generic package does not bundle vendor-specific passthrough extensions.

## 8. Learning model boundaries

RIGOR XR is an educational game, not a professional engineering, hydrology, climate, earthquake, battery or chemical-safety tool. NOAA, USGS, OpenFlume, NASA and battery worlds explore fixed bundled source snapshots; they are not live feeds. Read [Scientific Models](SCIENTIFIC_MODELS.md) and [Open Data Sources](OPEN_DATA_SOURCES.md) before interpreting outputs as measurements or forecasts.
