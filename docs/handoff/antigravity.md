# Antigravity handoff — RIGOR XR / The Mystery Bottle

## Current integration contract

The active experience is now **The Mystery Bottle**, a first-person volumetric titration practical. The former reaction-kinetics lesson, 1700 K transfer prompt, shock-tube lesson apparatus and RISE/FALL/SAME prediction pad are no longer part of gameplay.

Antigravity owns:
- scenes/
- assets/models/
- assets/textures/
- shaders/
- scripts/interaction/

GPT owns the mission state and the ExperimentApparatus world-object builder. Nemotron owns audio and senses. Keep those ownership boundaries; coordinate node or signal changes against docs/TITRATION_SPEC.md.

## Furnished room retained

The current furnished room asset remains:
- assets/models/chemistry_lab/rigor_chemistry_lab.glb
- Source: assets/models/chemistry_lab/build_antigravity_lab.py
- Runtime scene: scenes/lab/lab_environment.tscn
- Runtime subclass: scripts/interaction/chemistry_lab_environment.gd

The model is still the high-detail Chemistry room described in the original Antigravity handoff. The GPT-owned host currently hides the imported ChalkboardPanel and SafetyPoster_Schematic parent nodes so the old kinetics lesson graphics do not appear in the titration build. The caution and general safety artwork remain visible.

## New gameplay interface

Lab/ExperimentApparatus is populated by GPT at runtime. Important children include:
- BuretteAssembly
- SafetyGoggles, LabGloves, BuretteRinse, Funnel, NaOHStockBottle, FunnelRemoval, TipFlush, MeniscusReader
- PipetteFiller, VolumetricPipette, PhenolphthaleinDropper
- TitrationFlask, StopcockHandle, FlaskSwirlGrip
- BenchKeypad, RepairRobot, TransferBottle, TeacherClipboard
- AcidWasteBin, BaseWasteBin, NeutralWasteBin, GlasswareCleaningSink

Each target is a physical interaction object and must retain its rigor_interactable group, rigor_station_action metadata and rigor_prompt metadata. The exact contract is in docs/TITRATION_SPEC.md.

The _chemistry_beaker property in the shared host now points to the titration flask, not the former training beaker. The mission uses a calibrated 25.0 mL HCl aliquot and 0.100 mol/L NaOH. The stopcock is a visible rotating object; the bench keypad is the only answer-entry device.

## Scene and runtime integration rules

The Antigravity child script continues to extend RigorLabEnvironment and should preserve:
- _room_shell
- _apparatus_root
- _chemistry_beaker
- _mission
- _reaction_rate_visual
- _build_afterhours_chemistry_room()
- _build_chemistry_power_relay()
- _add_chemistry_collision_box()
- _material()

The base host's _process(delta) remains available because the Antigravity child calls super._process(delta). Keep the furnished room named AfterhoursFurnishedChemistryRoom; keep the power relay under SpatialLearningStage.

## Suggested next visual pass

The runtime props are intentionally simple blockout geometry until Antigravity refines them. The next visual pass should make the burette markings/meniscus, pipette, filler, stopcock, conical flask, indicator bottle, bench keypad, transfer bottle and labelled waste bins visually legible and tactile. Do not reintroduce a reaction tube, temperature controller, prediction pad or old kinetics chalkboard. No fake gameplay screenshot is acceptable; only capture the running Godot scene.