# RIGOR XR — field researcher's quick-start

RIGOR opens as a walkable scientific research campus. You are a researcher exploring specialist labs, not a user navigating a set of graphs.

## 1. Windows desktop controls

| Control | Action |
|---|---|
| W / A / S / D | Walk |
| Shift | Sprint |
| Space | Jump / step |
| Hold right mouse and move | Look around |
| E | Interact with a door or station |
| Tab | Open or close mission directory |
| F1 | Field guide |
| Esc | Release the mouse cursor |

For looking around, hold the right mouse button and move. Release it to return the cursor. Press Esc if you need to recover the pointer.

## 2. First time in the campus

1. Begin in the main research atrium. Read the room directory and the field-control hints.
2. Walk down the specialist corridor. Each room has its own discipline label, accent colour and entrance.
3. Aim the centre reticle at a door. Its interaction prompt appears.
4. Press E to enter.
5. Explore the apparatus and stations before opening the experiment controls.

Use Tab to show the searchable mission directory. It is a shortcut for choosing a room, not the main game loop.

## 3. Inside a specialist lab

Every room has four interactive stations:

- **Instrument console:** understand and operate the scientific instrument. The right-hand experiment panel contains the parameters and Run controls.
- **Calibration bay:** select a named scenario, for example a large-angle pendulum, a long-span beam or a selected source-data condition. The scenario deck loads a complete parameter set.
- **Evidence archive:** inspect where the measurements came from, what was calculated and what the current model assumes.
- **Replication vault:** inspect the blind handover process and use JSON protocol export/import in the workspace.

The room contains the apparatus and the experiment panel. A small plot is supporting evidence; it is not the whole laboratory.

## 4. Run an experiment

1. At the Calibration bay or in the Scenario Deck, select a different condition.
2. Inspect the 3D apparatus.
3. Adjust the controls manually if needed. Parameter controls display units and source selections.
4. Write a clear, falsifiable prediction in the prediction field.
5. Press **Lock prediction**.
6. Press **Run experiment**.
7. Observe the physical apparatus response where the mission has a dynamic model visualisation.
8. Read the numerical result, source evidence and assumptions. Keep measured/reference data distinct from calculated output.

Changing a parameter or scenario clears the old prediction. Lock a fresh prediction before the next run.

## 5. What physically responds?

- **Pendulum:** the bob swings using the model's finite-amplitude period and selected starting angle.
- **Beam:** the segmented beam bends according to the calculated static midspan deflection. The display exaggerates the displacement so it can be seen; the value and model assumptions remain in the result panel.
- **Reaction kinetics:** temperature changes the Arrhenius result and the reaction indicator. The indicator is a teaching visual, not a photochemical simulation.
- **Diffusion:** the chamber's 41 concentration columns are updated from the actual calculated Fickian profile. They are not fake particles or sensor readings.
- **Climate, earthquake, PIV, exoplanet and battery labs:** the apparatus is based on the source catalogue/measurement data and updates when a filter or data selection is run.

## 6. OpenXR headset controls

1. Build/install the generic ARM64 OpenXR debug APK.
2. Enter headset mode using the mission directory.
3. Aim a controller laser at the world-space panel and press trigger to activate controls.
4. Aim a controller at a teleportable floor patch and press trigger to teleport.
5. Use the right hand's primary thumbstick for discrete 30° snap turning.
6. Aim and press trigger on a lab entrance or one of the four station interaction volumes.

Teleport and snap turn are the initial comfort-oriented movement scheme. Test tracking, reachable panel placement, text size and comfort on the exact headset.

## 7. Mixed reality / passthrough

Inside a lab, select **AR / Passthrough**. RIGOR checks whether the active OpenXR runtime exposes the necessary passthrough support and an alpha/additive blend mode. If accepted, the virtual apparatus stage is moved in front of the user and the virtual room shell is hidden.

If the runtime does not support passthrough, RIGOR reports that honestly. The current generic Android APK does not include vendor-specific passthrough extensions. A headset may require a matching OpenXR vendor plugin, Android permission and device build. This mode does not claim spatial anchors, room scanning, scene understanding or real-world occlusion.

## 8. Source evidence and scientific honesty

Source datasets, calculated models and visual apparatus are distinct:

- Source/reference markers come from the bundled/cited research datasets.
- Calculated curves and apparatus responses come from the local ScienceAdapter.
- Schematic 3D geometry is not a source measurement.
- A model and a related source experiment may use different boundary conditions. RIGOR labels those differences instead of claiming direct validation.

## 9. Blind replication

1. Export the blind experiment protocol from the workspace.
2. Send the JSON file to the second learner.
3. The receiving learner opens the same mission and imports the protocol.
4. The receiving learner writes and locks a new prediction before running.
5. Compare the independent outputs and discuss discrepancies.

A capsule contains the mission ID and parameters. It does not contain the original learner's prediction or result.
