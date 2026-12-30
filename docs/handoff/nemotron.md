# Nemotron integration handoff

## Source branch

Reviewed branch: nemo/nemotron-audio-senses. Source commit: ef1fcd2082d77ced7c8defe8639047436d487557.

## Import decisions

- Retained and integrated audio manager and music state manager code.
- Retained and integrated SenseManager, SenseSample and StirringResistance logic after GDScript and runtime contract corrections.
- Did not import the 17 generated WAV files: the source register explicitly marked each as an unlicensed placeholder, not a CC0 field recording.
- The final audio layer uses original runtime procedural synthesis. It is disclosed as synthesized sound design, not field-recorded lab audio.
- Original Sense Layer source paths have a licence record in assets/licenses/nemotron.csv.

## Runtime behaviour

AudioManager consumes GameSignals.audio_cue_requested and state events. MusicManager follows lab_entered and power_restored. SenseManager consumes sense and haptic cue requests, displays caption and vapour cues, and emits safe waft technique evidence. Sample is attached to the actual ChemistryPrepBeaker.

Virtual hand lag is a visual cue only. It does not simulate real liquid viscosity, force feedback or mechanical resistance. Haptics are optional and dependent on controller/runtime support.

## Safety

The sample node is a simulated training prop. Its waft caption teaches distance and explicitly warns against directly sniffing unknown vapours. No real odorant is present.
