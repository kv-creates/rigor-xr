# GPT handoff — Chemistry integration and release

## Current task

Integrating Antigravity room visuals and Nemotron audio/Sense Layer into the single Chemistry game. Work branch: gpt/integrate-nemotron. Do not claim that this branch is merged or tested until current PR and Actions evidence are recorded here.

## Upstream review

- Antigravity branch anti/final was reviewed: one commit ahead of the post-Task-1 main, with a furnished Chemistry GLB (13,928,904 bytes), Blender source, PBR maps, posters, shaders, room subclass, licence register and handoff. PR #20 merged after its Godot/Windows/Android jobs passed.
- Nemotron branch nemo/nemotron-audio-senses was reviewed. Its 17 WAV files were explicitly marked as generated placeholder tones and not licensed field recordings. They were not copied into the release. Its audio and Sense Layer scripts were integrated after fixes for GDScript syntax, autoload lookups, haptics, captions, sample distance and stable virtual-hand lag.
- Legacy tag legacy-ten-worlds exists and dereferences to the exact pre-pivot commit d0bdcb76395d3c061ccda0cac2a3892deecbd3ba. The tag workflow was repaired in PR #22 and its CI push job succeeded.

## Integration added

- AudioManager, MusicManager and SenseManager are project autoloads. ProceduralAudio generates original cue streams at runtime; no third-party recording files are shipped.
- SenseSample is attached to the actual separate ChemistryPrepBeaker. It is deliberately not represented as a real acetaldehyde sample or actual smell.
- Desktop Q and headset trigger provide the waft cue. Haptics are emitted to tracked XR controllers or a connected joypad where supported.
- The virtual stirring-hand cue uses stable first-order visual lag only.
- Tutorial, Escape pause, settings, captions, seated/lower-camera mode, volume sliders, hand-cue toggle, local persistence and CSV/HTML teacher export were added.
- The HUD emits explanation and transfer events; wrong choices request and display local misconception hints.
- Full playthrough test and live gameplay screenshot capture were added to the workflow.

## Remaining validation

The integration branch CI run is authoritative. Record the run URL, exact head SHA, job outcomes, screenshot artifact and Windows/Android export artifacts after Actions completes. Fix CI failures before merging. Do not mark physical headset use as tested.

## Known constraints

- This is a Chemistry-only playable path; the earlier ten-world UI/code and datasets are being removed after the legacy tag is confirmed.
- Windows and Android exports are debug/dev deliverables.
- No physical headset or external PC acceptance was performed here.
- 1700 K is not a validated model run; it is a transfer prompt about extrapolation.
- Sensory and haptic cues are substitutes, not actual smell, heat or mechanical force.
