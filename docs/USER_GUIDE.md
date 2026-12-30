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

1. Put on the safety goggles.
2. Put on the nitrile gloves.
3. Rinse and condition the burette with standard NaOH.
4. Press **E** on the highlighted filling funnel to seat it in the burette.
5. Press **E** on the NaOH stock bottle to fill the burette through the funnel.
6. Press **E** on the highlighted funnel again to remove it. Wait for it to return to its marked bench position; do not use **F** for this guided move.
7. The funnel is now out of the way. Press **E** on the small **TIP FLUSH** control below the burette to clear the trapped air bubble.
8. Press **E** on the meniscus reader and view the bottom of the meniscus at eye level.
9. Use **E** to ready the pipette filler; use **F** when you want to physically hold or release the instrument.
10. Deliver exactly 25.0 mL of unknown HCl with the volumetric pipette.
11. Add two drops of phenolphthalein.
12. Add distilled water for the dilution exercise, then choose the card explaining that the number of HCl moles is unchanged.
13. Swirl continuously while titrating. Use faster flow away from the endpoint and switch to dropwise delivery near faint pink. Close the stopcock promptly.
14. Read the final meniscus and enter the concentration once two successive titres agree within 0.10 mL. A correct entry restores the Chemistry Wing power relay.
15. Start the Transfer Bottle. Ask PATCH to diagnose the hidden fault from the current case history.
16. Flush the burette tip to correct the transfer-case air bubble, then repeat the sample preparation and titration.
17. Record the initial meniscus for the transfer case.
18. Ready and physically handle the pipette filler as required.
19. Complete the second titration, enter the new concentration, sort acid/base/neutralised waste, clean the apparatus and export the teacher report from the clipboard.

The number shown in the Field Guide is the current action, not the number of objects to collect. For the main burette setup, **step 6 removes the funnel; step 7 flushes the burette tip**. The funnel stays parked on the bench while you work with the tip-flush control.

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
6. Press **E** on the highlighted **SETTLE** control. Keep the funnel upright and still for 1.5 seconds while a sharp blue-water / amber-oil boundary forms.
7. Press **E** on **REMOVE STOPPER**. The stopper moves to the marked rest spot beside the stand.
8. The blue **AQUEOUS** receiver is already shown beneath the tap. Press **E** on the highlighted receiver control to confirm it is ready; do not select the amber oil receiver.
9. Press **E** on the tap control to open it. Watch the boundary move down the neck, then press **E** again as soon as it reaches the tap. Leaving the tap open contaminates the water receiver with oil.
10. With the tap closed, press **E** once on **OIL TRANSFER**. The remaining upper oil phase is moved to the separate amber receiver; do not drain it through the tap.

Use the station reset control to repeat after a technique mistake. Density values and settling/drain timing are simplified teaching assumptions.

## Learning support and safe practice

Captions and comfort settings are available from the pause panel. The Field Guide is designed to reduce first-time wayfinding and action-discovery friction in a 3D lab: each card names the instrument, explains the next operation and gives a concise reason for the technique. In-world highlights connect instructions to spatial objects instead of asking learners to search through menus. The simulation supports repeatable procedural rehearsal and discussion; tactile proficiency and chemical-safety sign-off remain part of supervised in-person laboratory practice.

## Teacher report

The Station A clipboard writes these local files:

- `user://mystery_bottle_teacher_report.csv`
- `user://mystery_bottle_teacher_report.html`

The report contains technique steps, mistakes, meniscus-view angles, reading errors, titres, entered/calculated concentration and final relative error.
