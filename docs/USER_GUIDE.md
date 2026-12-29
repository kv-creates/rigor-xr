# RIGOR XR — student quick start

RIGOR XR is a guided spatial learning studio. Choose a world, explore its 3D apparatus, change a condition, run the model and complete the understanding check.

## 1. Start at the learning hub

Launch the application. The dashboard introduces the featured world and provides access to the four-world directory and the educator view.

The current learning worlds are:

- **City Under Rain** — redesign a neighbourhood catchment for heavy rainfall.
- **Bridge Builder** — see how a beam bends when its span, load or stiffness changes.
- **The Moving Swing** — explore the motion of a pendulum.
- **Particle Playground** — observe a calculated diffusion field.

## 2. Desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Move |
| Shift | Sprint |
| Space | Step / jump |
| Hold right mouse and move | Look around |
| E | Interact with a nearby world / control |
| Tab | Open or close the world directory |
| Esc | Release the mouse cursor |

The world inspection camera is used when appropriate inside the learning stage. Return to the hub through the in-app exit/navigation control.

## 3. Run a learning activity

1. Enter a world from the directory.
2. Read the learning goal and inspect the 3D apparatus.
3. Change the available conditions. Each control includes its unit or a plain-language description.
4. Run the activity.
5. Watch the 3D scene respond to the local calculation.
6. Read the result and the model boundary note.
7. Complete the three-question understanding check.

A question can be retried after feedback. World mastery is marked complete when all three questions are answered correctly.

## 4. Review progress

The educator view is available from the dashboard. It summarises device-local completion and question results, including attempts. It is intended for a shared prototype device.

**Not implemented:** named learner accounts, class rosters, multi-device synchronisation, cloud storage or a remote teacher portal. Progress is not automatically uploaded.

## 5. Android OpenXR

The repository provides a generic Android ARM64 OpenXR debug APK. Install it on a compatible headset/runtime with developer mode and USB debugging enabled. Use the headset's tracked view and controllers to interact with the spatial interface.

The generic APK is not a device-certified release. Test controller tracking, reachable UI placement, text readability, teleport comfort and sustained performance on the actual target headset.

### Passthrough

RIGOR checks runtime capability before enabling passthrough. A generic Android build does not include vendor-specific passthrough extensions or grant vendor camera permissions. A headset may require an additional vendor plugin and device-specific build. The project does not claim spatial anchors, room scanning, scene reconstruction or real-world occlusion.

## 6. Learning model boundaries

- City Under Rain is a schematic one-hectare educational water-balance model, not a local flood forecast.
- Bridge Builder is an idealised elastic-beam model, not structural engineering advice.
- The Moving Swing omits friction and rope elasticity.
- Particle Playground displays a computed concentration field, not a microscopic recording.

Read the world-specific result notes and [Scientific Models](SCIENTIFIC_MODELS.md) before interpreting outputs as real-world measurements.
