# Player guide — RIGOR XR

RIGOR XR starts inside a furnished first-person Chemistry Wing. There are two physical-world practical stations: **Station A — The Mystery Bottle** and **Station B — Liquid–Liquid Separation**. A persistent Field Guide card explains one action at a time, gives a short technique tip and highlights the relevant instrument in the room. Follow the green **NEXT STEP** marker; the guide advances only after the mission confirms the action. Incorrect actions leave the current step active and explain how to recover.

### First-time navigation

- **WASD** walks; move the mouse to look around. Walking speed is intentionally kept below a running pace.
- Keep the centre reticle on the highlighted target, then press **E** or left-click to use it.
- Press **F** to pick up or drop an instrument. **E** performs its lab action; **F** physically handles it.
- Right-click toggles the mouse cursor. Press **Esc** to open the pause and comfort settings.
- Start by looking for the green marker and the Field Guide card. Do not try to use every object on the bench at once; only the highlighted target is the next required action.

## Desktop and OpenXR controls

| Action | Windows desktop | Android OpenXR |
|---|---|---|
| Move / look | WASD / mouse | Head tracking |
| Interact | E or left click | Controller trigger |
| Grab / drop a grabbable instrument | F | Controller grip |
| Throw a held instrument | G | Not available; release grip to drop |
| Rotate held object | Hold N + move mouse | Controller hand pose |
| Step titration stopcock | Mouse wheel while aimed at handle | Hold right grip and roll wrist while aimed at handle |
| Pause / accessibility | Esc | Right-controller menu |

The pause panel contains caption, seated/lower-camera and virtual-hand smoothing preferences. The movement legend stays visible while you work, so a first-time learner does not need to remember the controls from a separate document.

## Station A — The Mystery Bottle

The task is to determine the unknown HCl concentration using 0.100 mol/L NaOH.

1. Put on goggles and gloves.
2. Rinse the burette with NaOH, place the funnel, fill the burette and remove the funnel.
3. Flush the tip to clear the air bubble, then read the meniscus at eye level.
4. Use the pipette filler and 25.0 mL volumetric pipette to deliver HCl. Add phenolphthalein.
5. Swirl while titrating. Use fast flow away from the endpoint and dropwise delivery near pale pink. Close the stopcock promptly.
6. Read the final meniscus. Rinse the flask and repeat until two successive titres agree within 0.10 mL.
7. Calculate the concentration and enter it on the physical keypad. Correct entry restores the Chemistry Wing power relay.
8. Start the Transfer Bottle. Ask PATCH to diagnose the hidden fault from the current case history, flush the tip, repeat the titration and enter the new concentration.
9. Sort acid, base and neutralised waste. Clean the apparatus and export the teacher report from the physical clipboard.

### Understanding the titration readout

- pH is calculated from current acid moles, hydroxide moles and total flask volume.
- Phenolphthalein is modelled as pink from approximately pH 8.2.
- Added water changes concentration and instantaneous pH but does not change HCl moles or the equivalence titre.
- Residual burette water, an air bubble, a funnel left in place, a dirty flask, parallax, a short aliquot and endpoint overshoot affect the simulated result.

## Station B — Liquid–Liquid Separation

The optional station contains two immiscible liquids: water (reference density about 0.998 g/mL) and vegetable oil (about 0.910 g/mL). Oil is less dense and forms the upper phase.

1. Choose the prediction that places oil above water.
2. Secure the stopper and check that the stopcock is closed.
3. Invert the separating funnel while holding the stopper.
4. Vent briefly with the outlet pointed away from people. Never vent toward the operator.
5. Return the funnel upright and place it securely in the stand.
6. Keep it upright and still until a sharp blue-water / amber-oil boundary is visible.
7. Remove the stopper from the top of the funnel. The removed stopper is shown on the bench beside the stand.
8. Place the labelled aqueous receiver directly beneath the tap and make sure it is stable.
9. Open the stopcock and watch the boundary move down the neck. Close the tap as soon as the interface reaches it; leaving it open lets oil contaminate the water receiver.
10. Keep the tap closed and pour the remaining upper oil through the wide top opening into its separate receiver. Do not drain the oil through the tap.

Use the station reset control to repeat after a technique mistake. Density values and settling/drain timing are simplified teaching assumptions.

## Learning support and safe practice

Captions and comfort settings are available from the pause panel. The Field Guide is designed to reduce first-time wayfinding and action-discovery friction in a 3D lab: each card names the instrument, explains the next operation and gives a concise reason for the technique. In-world highlights connect instructions to spatial objects instead of asking learners to search through menus. The simulation supports repeatable procedural rehearsal and discussion; tactile proficiency and chemical-safety sign-off remain part of supervised in-person laboratory practice.

## Teacher report

The Station A clipboard writes these local files:

- `user://mystery_bottle_teacher_report.csv`
- `user://mystery_bottle_teacher_report.html`

The report contains technique steps, mistakes, meniscus-view angles, reading errors, titres, entered/calculated concentration and final relative error.
