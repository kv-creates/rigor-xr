# RIGOR XR — The Mystery Bottle
## Gameplay, chemistry, node, signal and ownership specification

## 1. Mission contract

The learner finds the concentration of an unknown monoprotic HCl sample using standard **0.100 mol/L NaOH**. The laboratory power relay returns only after the calculated result is entered on the physical bench keypad and the technique gates are satisfied.

The primary simulated unknown is 0.0840 mol/L HCl in a 25.0 mL volumetric aliquot. The second, unseen transfer bottle has a different hidden concentration and a seeded air-bubble fault. It must be diagnosed using the local repair robot and corrected by the player.

All mission verbs map to physical scene objects. The HUD is read-only. The pause/accessibility panel is not used to perform a chemistry action.

### Required sequence

1. Put on goggles and gloves.
2. Rinse the burette with NaOH.
3. Place the funnel, fill the burette from the NaOH stock, and remove the funnel.
4. Flush the tip until the air bubble is cleared.
5. Read the initial meniscus at eye level.
6. Use a pipette filler and a 25.0 mL volumetric pipette to deliver the unknown HCl.
7. Add phenolphthalein.
8. Rotate the stopcock to open the flow. Swirl the flask; switch to dropwise delivery near the endpoint and close the stopcock when the solution turns pale pink.
9. Read the final meniscus and record the titre. Repeat with a fresh, rinsed flask until the last two titres agree within 0.10 mL.
10. Enter the HCl concentration on the 3D bench keypad.
11. Complete the new-unknown transfer diagnosis, separate acid/base/neutralised waste, clean the glassware and export the teacher report from the physical clipboard.

The water bottle and two physical answer plaques ask whether adding water changes the titre. The correct explanation is that water dilutes the solution but does not change the moles of HCl initially present.

## 2. Chemistry and state model

Reaction stoichiometry is 1:1:

\[
\mathrm{HCl + NaOH \longrightarrow NaCl + H_2O}
\]

For each update, the pH engine receives:
- acid moles actually present in the flask;
- hydroxide moles actually delivered, including contamination or unmetered additions;
- total solution volume (aliquot + added water + delivered titrant).

Before equivalence, pH follows the excess hydrogen-ion concentration. At equivalence, the ideal strong-acid/strong-base solution is neutral at the model's 25 °C reference temperature. After equivalence, pH follows excess hydroxide. Phenolphthalein changes to pink at the configured transition pH of 8.2.

The equivalence titre is:

\[
V_{\mathrm{NaOH,eq}} =
\frac{n_{\mathrm{HCl}}}{C_{\mathrm{NaOH}}}
\]

and the reported unknown concentration is:

\[
C_{\mathrm{HCl}} =
\frac{C_{\mathrm{NaOH}}\,V_{\mathrm{titre}}}{25.0\ \mathrm{mL}}
\]

The sample-volume denominator remains the calibrated 25.0 mL mark. A short or incorrectly delivered aliquot therefore biases the result; the implementation must not silently compensate for incorrect technique.

### Faults that affect the measurement

| Technique fault | State/measurement effect |
|---|---|
| Burette not conditioned with NaOH | Residual water dilutes the effective titrant concentration. |
| Funnel left in the burette | A small unmetered amount of NaOH can drain after the initial reading. |
| Air bubble not flushed | Part of the indicated burette delivery fills the tip rather than reaching the flask. |
| Meniscus read above/below eye level | Reading offset is calculated from the live camera-to-meniscus vertical angle. |
| Pipette filler not used | The delivered aliquot is short of the calibrated 25.0 mL amount. |
| Dirty flask | A basic residue in the flask contributes hydroxide before NaOH is delivered. |
| Endpoint overshot | Excess NaOH remains in the flask; the actual titre and final concentration change. |
| Inadequate swirling | The technique record captures a missing mixing step; local colour is not treated as a reliable whole-flask endpoint. |

Added distilled water increases total volume and changes instantaneous pH, but leaves acid moles unchanged. It therefore does **not** change the ideal equivalence titre.

The repair robot is fully offline. It inspects the action log and apparatus state and returns the most likely fault plus a corrective technique suggestion. The transfer case scopes the seeded bubble fault to the new bottle so a successful flush from the first mission cannot mask it.

## 3. Runtime node contract

scenes/main.tscn instantiates RIGORChemistryGame.

| Node path (relative to Lab) | Owner | Contract |
|---|---|---|
| TitrationMission | GPT | Procedure, state machine, pH, titres, repair robot orchestration, result gates and report trigger. |
| ExperimentApparatus | GPT runtime builder | Parent for the physical chemistry props. |
| ExperimentApparatus/BuretteAssembly | GPT runtime builder | Burette glass, BuretteLiquid, calibrated marks and tip. |
| ExperimentApparatus/SafetyGoggles | GPT runtime builder | wear_goggles interaction. |
| ExperimentApparatus/LabGloves | GPT runtime builder | wear_gloves interaction. |
| ExperimentApparatus/BuretteRinse | GPT runtime builder | rinse_burette interaction. |
| ExperimentApparatus/Funnel | GPT runtime builder | insert_funnel interaction. |
| ExperimentApparatus/NaOHStockBottle | GPT runtime builder | fill_burette interaction. |
| ExperimentApparatus/FunnelRemoval | GPT runtime builder | remove_funnel interaction. |
| ExperimentApparatus/TipFlush | GPT runtime builder | flush_bubble interaction. |
| ExperimentApparatus/MeniscusReader | GPT runtime builder | Start/end meniscus reading at the live view angle. |
| ExperimentApparatus/TitrationFlask | GPT runtime builder | swirl_flask, live solution material and pH state. |
| ExperimentApparatus/PipetteFiller | GPT runtime builder | Acquire the filler before sample delivery. |
| ExperimentApparatus/VolumetricPipette | GPT runtime builder | Deliver the HCl aliquot. |
| ExperimentApparatus/PhenolphthaleinDropper | GPT runtime builder | Add the indicator. |
| ExperimentApparatus/StopcockHandle | GPT runtime builder | Rotate closed → fast → dropwise → closed. |
| ExperimentApparatus/BenchKeypad | GPT runtime builder | Digit, decimal, clear and enter keys. |
| ExperimentApparatus/RepairRobot | GPT runtime builder | Offline diagnosis interaction. |
| ExperimentApparatus/TransferBottle | GPT runtime builder | Starts the transfer unknown and hidden fault. |
| ExperimentApparatus/TeacherClipboard | GPT runtime builder | Exports the technique report. |
| ExperimentApparatus/AcidWasteBin | GPT runtime builder | Acid-waste stream. |
| ExperimentApparatus/BaseWasteBin | GPT runtime builder | Base-waste stream. |
| ExperimentApparatus/NeutralWasteBin | GPT runtime builder | Neutralised titration waste. |
| ExperimentApparatus/GlasswareCleaningSink | GPT runtime builder | Final glassware cleaning step. |
| SpatialLearningStage/AfterhoursFurnishedChemistryRoom | Antigravity | Furnished room visual scene. |
| SpatialLearningStage/ChemistryPowerRelay | GPT runtime / Antigravity presentation | Power indicator and label. |
| ChemistryTitrationHUD (CanvasLayer child) | GPT | Read-only objective, interaction prompt, pH, indicator colour and trial status. |
| ChemistrySenseRuntime under SenseLayer | Nemotron | Optional sensory cues and caption support. |

Every interaction target is in group rigor_interactable and exposes metadata rigor_station_action plus rigor_prompt. Do not rename these nodes or metadata without updating the world builder, interaction router and playthrough tests together.

## 4. GameSignals contract

/root/GameSignals is the shared autoload. Titration events are:
- lab_entered(wing_id: StringName)
- titration_step_completed(step_id: StringName, evidence: Dictionary)
- titration_measurement_recorded(trial_index: int, titre_ml: float, reading_error_ml: float)
- titration_diagnosis_provided(mistake_id: StringName, message: String)
- titration_transfer_completed(passed: bool, evidence: Dictionary)
- technique_observed(technique_id: StringName, quality: StringName, evidence: Dictionary)
- mastery_completed(score: float, evidence: Dictionary)
- power_restored(evidence: Dictionary)
- caption_requested(caption_id: StringName, text: String, priority: StringName)

Nemotron's preserved event surface:
- sense_cue_requested(cue_id: StringName, payload: Dictionary)
- sense_cue_completed(cue_id: StringName, payload: Dictionary)
- audio_cue_requested(cue_id: StringName, payload: Dictionary)
- haptic_cue_requested(hand: StringName, amplitude: float, duration_s: float, frequency_hz: float)
- visual_cue_requested(cue_id: StringName, payload: Dictionary)
- lab_exit_requested

Signals are typed integration contracts. Update emitters, subscribers, test expectations and this document in the same change when altering one.

## 5. Folder ownership

| Owner | Folders | Responsibilities |
|---|---|---|
| GPT | scripts/game/, scripts/science/, scripts/lab/lab_environment.gd, scripts/lab/titration/, scripts/catalog/, scripts/player/, scripts/ui/, tests/, .github/workflows/, product docs and AGENTS.md | Gameplay loop, stoichiometry, pH, state, technique assessment, UI, tests, capture and CI. |
| Antigravity | scenes/, assets/models/, assets/textures/, shaders/, scripts/interaction/ | Room scenes, furniture/apparatus models, materials, shaders and interaction presentation. |
| Nemotron | scripts/audio/, scripts/senses/, scenes/senses/ | Audio, captions, optional haptics and substitute sensory cues. |

Keep changes within the assigned folders. Coordinate before a cross-owner interface change. Node names, signal signatures and shared resources are interfaces, not private implementation details.

## 6. Test and release gates

Run in Godot 4.8:

~~~
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
~~~

CI additionally captures five screenshots from the running game and exports Windows x86_64 and Android ARM64 OpenXR builds. CI success does not establish physical device acceptance.


## 7. Station B — Liquid–Liquid Separation

Station B is an optional physical-world practical mounted under `Lab/ExperimentApparatus/SeparatingFunnelStation`. Its state is owned by `Lab/SeparationMission` and is independent of `Lab/TitrationMission`.

### Science assumptions

- Immiscible demonstration pair: water and vegetable oil.
- Reference densities: water 0.998 g/mL; vegetable oil 0.910 g/mL.
- Starting volumes: 55 mL aqueous phase and 45 mL oil phase.
- The less-dense oil is the upper layer; water is the lower layer.
- These are teaching reference values near room temperature, not a product assay or CFD model.

### World interaction names

| Node | Action metadata | Meaning |
|---|---|---|
| `SeparationPredictionOilTop` | `separation_predict_oil_top` | Correct density-order prediction |
| `SeparationPredictionWaterTop` | `separation_predict_water_top` | Deliberately incorrect prediction |
| `SeparationStopper` | `separation_secure_stopper` | Seat the stopper |
| `SeparationFunnelGrip` | `separation_orient_funnel` | Invert, then return upright after safe venting |
| `SeparationVentSafe` | `separation_vent_away` | Vent while inverted and directed away from people |
| `SeparationVentUnsafe` | `separation_vent_toward` | Deliberate unsafe-vent negative case |
| `SeparationSettle` | `separation_settle_layers` | Start the upright settling interval |
| `SeparationRemoveStopper` | `separation_remove_stopper` | Remove stopper after settling |
| `SeparationAqueousReceiver` | `separation_place_aqueous_receiver` | Place the lower-phase receiver |
| `SeparationStopcockHandle` | `separation_rotate_stopcock` | Open or close the drainage tap |
| `SeparationTransferOil` | `separation_transfer_upper_layer` | Pour the upper layer through the top |
| `SeparationRestart` | `separation_restart` | Reset Station B |

### State and safety invariants

1. Stopper must be secured and the stopcock closed before inversion.
2. Vent only while inverted and directed away from people.
3. Return upright and allow the interface to settle before removing the stopper.
4. Position the aqueous receiver before opening the stopcock.
5. Drain the denser lower phase first. Close the tap promptly when the interface reaches it.
6. Transfer the upper oil phase through the funnel mouth only after the lower receiver is cleanly separated.

All Station B action metadata uses the `separation_*` namespace. `RigorLabEnvironment.interact_with` dispatches these targets to `SeparationMission`; other action targets continue to route to `TitrationMission`.

### CI contracts

- `tests/run_separation_playthrough.gd`: negative route for each of the 17 coded Station B mistakes plus a correct sequence through upper-phase transfer.
- `tests/capture_separation_station.gd`: two runtime captures of the live station.
- `.github/workflows/validate.yml`: runs the separation playthrough and verifies a seven-image gameplay gallery.
