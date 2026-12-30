# RIGOR XR — agent integration contract

## Product boundary

RIGOR XR is one chemistry-lab game about acetaldehyde reaction kinetics. The player predicts a trend, runs a source-bounded experiment, explains evidence, and solves an unseen 1700 K transfer case to restore the dark lab. Target play time is 5–7 minutes.

The **Sense Layer** substitutes for unavailable headset senses and resistance. It may use visible vapour, controller haptics, slower virtual-hand motion, sound and captions to teach technique. Never claim that a headset reproduces smell, heat, real liquid resistance or other physical sensations. The correct chemical-handling technique is wafting, not sniffing.

## Folder ownership

| Owner | May edit | Must not edit |
|---|---|---|
| GPT / ChatGPT | `scripts/game/`, `scripts/science/`, `scripts/ui/`, `tests/`, `.github/`, `project.godot`, `scenes/main.tscn`, `AGENTS.md`, `docs/handoff/gpt.md`, `assets/licenses/gpt.csv` | Antigravity or Nemotron owned paths |
| Antigravity | `scenes/lab/`, `assets/models/`, `assets/textures/`, `shaders/`, `scripts/interaction/`, `docs/handoff/antigravity.md`, `assets/licenses/antigravity.csv` | GPT or Nemotron owned paths |
| OpenCode Nemotron | `assets/audio/`, `scripts/audio/`, `scripts/senses/`, `scenes/senses/`, `docs/handoff/nemotron.md`, `assets/licenses/nemotron.csv` | GPT or Antigravity owned paths |

Legacy paths not assigned above (including `scripts/app/`, `scripts/campus/`, `scripts/catalog/`, `scripts/lab/`, `scripts/player/`, `scripts/xr/` and `data/`) are read-only for this integration phase. Request an owner assignment before changing or deleting them.

## Shared runtime node paths

The main scene is `res://scenes/main.tscn`. Its root is `RIGORChemistryGame`.

| Absolute scene path | Owner / purpose |
|---|---|
| `/root/RIGORChemistryGame` | GPT — chemistry game root and lifecycle |
| `/root/RIGORChemistryGame/Player` | GPT integration — existing first-person controller instance |
| `/root/RIGORChemistryGame/Player/FirstPersonCamera` | GPT integration — desktop camera |
| `/root/RIGORChemistryGame/Lab` | GPT integration — active chemistry lab instance |
| `/root/RIGORChemistryGame/Lab/SpatialLearningStage/AfterhoursFurnishedChemistryRoom` | Antigravity — authored room GLB root |
| `/root/RIGORChemistryGame/Lab/ExperimentApparatus/ReactionPredictionPad` | Antigravity — three physical prediction switches |
| `/root/RIGORChemistryGame/Lab/ExperimentApparatus/ShockTubeReactionVessel` | Antigravity — sealed horizontal shock tube |
| `/root/RIGORChemistryGame/Lab/ExperimentApparatus/ChemistryPrepBeaker` | Antigravity — separate sample-handling beaker |
| `/root/RIGORChemistryGame/Lab/ExperimentApparatus/PatchRobotInteraction` | Antigravity — PATCH interaction target |
| `/root/RIGORChemistryGame/Lab/SpatialLearningStage/ChemistryPowerRelay` | Antigravity — powered/unpowered room state |
| `/root/RIGORChemistryGame/SenseLayer` | Nemotron — Sense Layer scene mount point |
| `/root/RIGORChemistryGame/Audio` | Nemotron — audio scene mount point |

The `Lab` node is the integration boundary. Antigravity may replace authored children while preserving the named apparatus nodes or documenting a requested path change in its handoff. Nemotron may instance its own scenes beneath `SenseLayer` and `Audio`.

## Shared signal bus

`GameSignals` is an autoload singleton at `/root/GameSignals`, implemented in `scripts/game/game_signals.gd`. Signal names and typed arguments are the cross-agent API. Do not create parallel global buses or rename a shared signal without a handoff note and coordinated PR.

| Signal | Typed arguments | Intended consumer |
|---|---|---|
| `lab_entered` | `mission_id: StringName` | All agents |
| `prediction_committed` | `mission_id: StringName, prediction: Dictionary` | Antigravity, Nemotron |
| `experiment_run_started` | `run_id: int, mission_id: StringName, parameters: Dictionary` | Nemotron |
| `experiment_run_completed` | `run_id: int, mission_id: StringName, result: Dictionary` | Antigravity, Nemotron |
| `explanation_step_completed` | `step_id: StringName, answer_id: StringName, correct: bool, evidence: Dictionary` | GPT, Nemotron |
| `transfer_case_completed` | `temperature_k: float, passed: bool, evidence: Dictionary` | GPT, Nemotron |
| `misconception_hint_requested` | `misconception_id: StringName, context: Dictionary` | GPT → Nemotron |
| `misconception_hint_provided` | `misconception_id: StringName, message: String` | Nemotron → GPT |
| `sense_cue_requested` | `cue_id: StringName, payload: Dictionary` | GPT → Nemotron |
| `sense_cue_completed` | `cue_id: StringName, payload: Dictionary` | Nemotron → GPT |
| `audio_cue_requested` | `cue_id: StringName, payload: Dictionary` | GPT → Nemotron |
| `haptic_cue_requested` | `hand: StringName, amplitude: float, duration_s: float, frequency_hz: float` | GPT → Nemotron |
| `visual_cue_requested` | `cue_id: StringName, payload: Dictionary` | GPT → Antigravity |
| `caption_requested` | `caption_id: StringName, text: String, priority: StringName` | GPT → Nemotron |
| `technique_observed` | `technique_id: StringName, quality: StringName, evidence: Dictionary` | Antigravity → GPT |
| `mastery_completed` | `score: float, evidence: Dictionary` | All agents |
| `power_restored` | `evidence: Dictionary` | Antigravity, Nemotron |
| `lab_exit_requested` | no arguments | All agents |

Every signal above is declared even before its final gameplay emitter/consumer is implemented. Agents can connect to the stub and work independently. Use dictionaries for additive payload fields; do not change typed positional arguments without coordinating.

## Integration rules

- Prediction is committed before the model is allowed to run.
- The accepted fit interval is 1250–1650 K. 1700 K is an unseen transfer case, not a validated fit result.
- PATCH guidance is offline and rule-based. No API key, network request or cloud chatbot.
- The shock tube is the source reaction vessel. The interactive beaker is a separate sample-handling prop.
- Sense cues teach technique; they do not claim to reproduce physical smell, heat or resistance.
- All important cues must have a caption-equivalent path.
- Power restoration follows successful mastery and a successful local progress write.

## Git rules

1. Start every task from the latest `main`.
2. GPT branches use `gpt/<task>`; one small PR per task.
3. Never force-push. Never commit directly to `main`.
4. Never edit another agent's owned folders. Put requests and required paths in your own `docs/handoff/<agent>.md`.
5. Do not merge another agent's PR or start dependent work until the owner has reviewed and the user has merged the integration PR.
6. Keep generated builds, APKs, cache directories and temporary captures out of Git.
7. Record third-party assets and their licences in the owning agent's CSV.
8. A CI pass is not a physical headset acceptance test. State exactly what was tested.
