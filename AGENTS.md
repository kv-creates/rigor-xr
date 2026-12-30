# RIGOR XR — contributor and integration contract

## Product scope

The released application is one first-person Chemistry laboratory game. A learner predicts, runs a source-bounded reaction-kinetics model, handles a separate sample beaker, explains evidence, answers an unseen 1700 K transfer prompt, and restores the Chemistry Wing. Target session length is 5–7 minutes.

The main project scene is scenes/main.tscn. Do not reintroduce the ten-world directory, campus launcher or unrelated science missions into the shipped experience. The pre-pivot tree is preserved by the annotated legacy-ten-worlds tag, targeting commit d0bdcb76395d3c061ccda0cac2a3892deecbd3ba.

## Safety and sensory claims

The Sense Layer provides visual vapour, procedural sound, captions, optional controller haptics and a visual-only lag on the virtual hand. It does not reproduce smell, heat or actual mechanical resistance. Teach wafting from a distance; never instruct users to sniff an unknown vapour. The purple beaker sample is an illustrative interaction prop, not a chemical sample or the shock-tube reaction vessel.

The 1700 K prompt is an extrapolation and evidence-boundary question. The model rejects temperatures outside the NIST fit interval of 1250–1650 K.

## Runtime map

| Node / path | Purpose |
|---|---|
| scenes/main.tscn | Single Chemistry game entry |
| RIGORChemistryGame/Player | Desktop first-person controller |
| RIGORChemistryGame/Lab | Antigravity-authored furnished room and existing chemistry apparatus |
| RIGORChemistryGame/SenseLayer/ChemistrySenseRuntime | Nemotron/GPT Sense Layer |
| RIGORChemistryGame/Audio | Stable audio mount |
| Lab/ExperimentApparatus/ReactionPredictionPad | RISE / FALL / SAME physical prediction gate |
| Lab/ExperimentApparatus/ShockTubeReactionVessel | Sealed reaction apparatus visualisation |
| Lab/ExperimentApparatus/ChemistryPrepBeaker | Separate sample-handling beaker |
| Lab/ExperimentApparatus/PatchRobotInteraction | Offline PATCH hint station |
| Lab/SpatialLearningStage/ChemistryPowerRelay | End-of-mission power state |

## Signal contract

GameSignals is the autoload at /root/GameSignals. Keep typed event signatures stable unless all emitters, subscribers and tests are changed together. Key signals include prediction_committed, experiment_run_started/completed, explanation_step_completed, transfer_case_completed, misconception_hint_requested/provided, sense_cue_requested/completed, audio_cue_requested, haptic_cue_requested, caption_requested, technique_observed, mastery_completed and power_restored.

## Ownership / integration

The current integration is maintained as one product; the old three-agent folder boundary is no longer a restriction. Review project-wide changes against the single-Chemistry scope and preserve per-file license provenance in assets/licenses/*.csv.

- scripts/game, scripts/science, scripts/ui, scripts/core, scripts/player, scripts/xr: gameplay, model boundary, persistence, desktop and headset integration.
- scripts/lab, scenes/lab: Chemistry apparatus and room runtime.
- scripts/interaction, assets/models/chemistry_lab, assets/textures, shaders: furnished room source and presentation.
- scripts/audio, scripts/senses, scenes/senses: audio and substitute sensory cues.
- tests, .github/workflows: regression, screenshot capture, exports and release checks.
- data/experimental/chemistry: only bundled reference dataset used by this build.

## Change discipline

- Start from latest main and create a descriptive branch.
- Never force-push; use expected-head checks on any ref update.
- Do not merge a PR unless its required CI checks pass and the head SHA has not changed.
- Keep tests strict. Fix the implementation rather than weakening assertions.
- Capture screenshots from the running game. Never label renders, Blender views, placeholders or mockups as gameplay.
- Never claim a physical headset or user PC test was run by CI.
- Update docs/handoff/gpt.md after substantial integration or release tasks.

## CI gates

The validate workflow must complete Godot import and unit/scene tests, the end-to-end playthrough, live runtime screenshot capture, Windows x86_64 export and Android ARM64 OpenXR APK export. Package artifacts must carry their checksum manifest.
