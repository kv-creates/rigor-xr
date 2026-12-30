# GPT handoff — chemistry-only entry integration

## This PR

- Replaced the default app entry with `scenes/main.tscn`.
- Added a direct Chemistry Wing launch root, desktop first-person entry and an Android/desktop OpenXR entry path.
- Added the shared `GameSignals` autoload interface and stable scene-node contract.
- Reduced science tests and CI to the reaction-kinetics experience.
- Added a post-merge workflow that tags the pre-pivot main commit as `legacy-ten-worlds`.

## Agent start gate

Do not begin Antigravity or Nemotron implementation against this contract until this PR has been merged by the user.

## Antigravity handoff

Preserve these runtime names where possible:
- `Lab/SpatialLearningStage/AfterhoursFurnishedChemistryRoom`
- `Lab/ExperimentApparatus/ReactionPredictionPad`
- `Lab/ExperimentApparatus/ShockTubeReactionVessel`
- `Lab/ExperimentApparatus/ChemistryPrepBeaker`
- `Lab/ExperimentApparatus/PatchRobotInteraction`
- `Lab/SpatialLearningStage/ChemistryPowerRelay`

Emit `GameSignals.visual_cue_requested` only for presentation requests; use `GameSignals.technique_observed` when a wafting, stirring or other technique has actually been observed. Do not infer technique success from a cue being played.

## Nemotron handoff

Mount the Sense Layer under `RIGORChemistryGame/SenseLayer` and audio under `RIGORChemistryGame/Audio`. Subscribe to:
- `sense_cue_requested`
- `audio_cue_requested`
- `haptic_cue_requested`
- `caption_requested`
- `misconception_hint_requested`

Reply through `sense_cue_completed` and `misconception_hint_provided`. No network/API dependency. The cues are substitutes, not reproduction of smell, heat or real mechanical resistance.

## Ownership boundary

The following legacy folders are deliberately not modified here because they are not in the supplied ownership list: `scripts/app/`, `scripts/campus/`, `scripts/catalog/`, `scripts/lab/`, `scripts/player/`, `scripts/xr/`, and `data/`. The new main scene does not instantiate the old app root, campus or dashboard. Any physical deletion from those unassigned paths needs an explicit owner assignment.

## Validation

GitHub Actions is the execution environment for Godot import, Chemistry tests, Windows export and Android OpenXR APK export. No local Godot runtime is claimed.
