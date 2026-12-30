# Architecture — Chemistry-only runtime

## Entry and scene ownership

Godot loads scenes/main.tscn. Its RIGORChemistryGame root constructs:
- the first-person desktop player and shared camera,
- the Antigravity Chemistry lab scene and one Chemistry mission definition,
- the Sense Layer beneath the stable SenseLayer mount,
- the CanvasLayer system menu and XR rig,
- the project autoload services for learning events, audio, music and Sense cues.

The player, lab and their gameplay children pause when the SceneTree is paused. The root and system menu continue processing so the user can resume or restart.

## Scientific model boundary

scripts/science/science_adapter.gd implements the acetaldehyde first-order Arrhenius fit. It reads the bundled NIST table and accepts only the published 1250–1650 K interval. No other science model is exposed by the active mission catalogue. The 1700 K transfer question tests evidence-boundary reasoning and is never evaluated as a validated experiment run.

## Gameplay event flow

Physical switches in the lab commit a prediction through the HUD. The HUD emits the run request; the lab calculates and presents the model result. The root translates lifecycle and prediction events into GameSignals. The Field Check emits explanation and transfer outcomes. On mastery, local LearningProgress writes an evidence record, the lab powers the relay and the music state changes.

PATCH hints are deterministic and local. No remote LLM or network call is involved.

## Audio and Sense Layer

AudioManager listens for audio cue events. MusicManager reacts to lab entry and successful power restoration. Procedural audio streams are synthesized at runtime from authored code. SenseManager owns caption, vapour and optional haptic cues. SenseSample is a training interaction attached to the separate preparation beaker.

Virtual hand lag changes the displayed controller-hand mesh only; the tracked controller itself remains authoritative. Haptics are optional substitute signals, never claims of actual heat or resistance.

## Persistence and educator output

LearningProgress writes mastery evidence to user://learning_progress.json. Settings are stored in user://settings.cfg. Teacher CSV/HTML reports are exported locally to user://reports. No accounts, roster, cloud sync or remote reporting exist.

## Build and QA

The validate workflow imports the project, runs unit/scene tests and a full automated playthrough, captures screenshots using the running game, exports Windows and Android OpenXR artifacts, and verifies checksums and APK payload metadata. Physical PC/headset acceptance remains a separate manual step.
