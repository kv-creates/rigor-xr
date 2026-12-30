# Nemotron handoff — audio and senses for The Mystery Bottle

## Ownership

Nemotron owns:
- scripts/audio/
- scripts/senses/
- scenes/senses/
- Nemotron asset provenance in assets/licenses/nemotron.csv

GPT owns game state, chemistry, read-only HUD, tests and CI. Antigravity owns scenes, models, textures, shaders and interaction. Keep those ownership boundaries and coordinate any shared signal changes against docs/TITRATION_SPEC.md.

## Current mission

The active mission is **The Mystery Bottle**: determine an unknown HCl concentration with 0.100 mol/L NaOH, complete two concordant titres, diagnose a hidden bubble fault on an unseen transfer unknown, restore power, sort waste and clean the glassware.

There is no longer a separate ChemistryPrepBeaker, sample-waft task or kinetics run. Do not attach SenseSample to the old beaker or imply a real chemical odour. The Sense Layer can remain optional and focus on captions, the tactile stopcock interaction and procedural cues.

## Preserved mounts and signals

- Runtime mount: RIGORChemistryGame/SenseLayer/ChemistrySenseRuntime
- Audio mount: RIGORChemistryGame/Audio
- Stirring resistance helper, where useful: StirringResistance

GameSignals.lab_entered now carries the stable Chemistry Wing ID chemistry for existing ambience/music routing; the mission resource has its own ID mystery_bottle.

Preserved cue surface:
- audio_cue_requested(cue_id, payload)
- sense_cue_requested(cue_id, payload)
- sense_cue_completed(cue_id, payload)
- haptic_cue_requested(hand, amplitude, duration_s, frequency_hz)
- visual_cue_requested(cue_id, payload)
- caption_requested(caption_id, text, priority)
- technique_observed(technique_id, quality, evidence)
- power_restored(evidence)

The GPT gameplay currently emits:
- clink after stopcock rotation;
- buttons for physical bench keypad input;
- success for the correct water explanation and accepted results;
- error for a wrong water explanation or rejected result;
- a light right_hand haptic cue on stopcock rotation.

The audio manager's Chemistry Wing routing remains compatible because the root emits lab_entered(&chemistry). Keep this ID stable unless you update the audio/music listeners and the spec together.

## Boundaries

All sounds remain original procedural synthesis; do not describe them as field recordings. Haptics and visual hand lag are optional substitutes, not real force feedback. No smell, heat or real liquid resistance is simulated. Caption safety and accessibility cues; keep all sensory features optional and non-blocking.