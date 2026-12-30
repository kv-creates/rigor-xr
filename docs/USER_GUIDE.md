# Player quick start — The Mystery Bottle

RIGOR XR opens directly into a first-person analytical chemistry lab. The mission is to find the concentration of the unknown HCl using 0.100 mol/L NaOH.

## Desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Walk |
| Mouse movement | Look around |
| E or left click | Interact with the highlighted laboratory object |
| F | Grab or release a grabbable object |
| N + mouse movement | Rotate a held object |
| Esc | Pause / accessibility settings / resume |

The HUD only shows the mission objective, the current interaction prompt and live chemistry status. Use the objects in the room to perform the titration.

## The practical

1. Interact with the goggles and gloves.
2. Rinse the burette with NaOH. Put the funnel in, fill from the stock bottle, then remove the funnel.
3. Flush the burette tip to clear the air bubble.
4. Read the meniscus with your eye level aligned to the bottom of the curve.
5. Take the pipette filler and deliver 25.0 mL from the Mystery Bottle into the flask.
6. Add phenolphthalein. You may add distilled water to the flask; water dilutes the solution but does not remove acid moles.
7. Rotate the stopcock to open flow. Swirl the flask while titrant enters; change to dropwise flow as the indicator approaches pale pink. Rotate again to close the stopcock.
8. Record the final meniscus. Prepare a fresh flask and repeat until two successive titres differ by no more than 0.10 mL.
9. Use the 3D bench keypad to enter your calculated HCl concentration in mol/L. A correct answer restores lab power.
10. Start the transfer bottle, ask the repair robot to diagnose its hidden fault and complete a second titration.
11. Sort acid, base and neutralised waste, clean the glassware and use the physical clipboard to export the teacher report.

## Understanding the readout

- The numeric pH is derived from the current acid moles, hydroxide moles and total flask volume.
- Phenolphthalein is pink in the simulation from approximately pH 8.2.
- Residual burette water, an air bubble, a funnel left in place, a dirty flask, parallax, an incorrect aliquot and overshooting can all change the measured result.
- The last two titres must agree within 0.10 mL before the keypad accepts a result.

## Pause and accessibility

Esc on desktop or the right-controller menu button in OpenXR opens the pause panel. It only contains caption, seated/lower-camera and hand-smoothing preferences; mission actions remain in the room.

## Teacher report

The clipboard writes mystery_bottle_teacher_report.csv and .html under the local Godot user:// directory. The report contains the recorded technique steps, mistakes, viewing angle and reading error, titres, entered concentration, calculated concentration and final relative error.
