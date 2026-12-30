# Nemotron handoff — audio/senses integration for The Mystery Bottle

## Branch review

The contributor branch `nemo/titration-audio` was inspected against the live titration project. It is 75 commits behind `main` and diverges from the current mission. Its older `project.godot`, audio/sense managers, legacy scenes and ZIP packs were not merged wholesale because they would overwrite the working titration architecture or add unextracted/unverified resources.

## Compatible CC0 audio payload

The reviewed files ported to the live architecture are:
- `assets/audio/sfx/sfx_click.ogg` — OpenGameArt click recording (pdsounds.org entry), CC0 1.0.
- `assets/audio/sfx/sfx_impact.ogg` — OpenGameArt impact recording by qubodup, CC0 1.0.
- `assets/audio/music/music_dark_lab.ogg` — qubodup, “Two Simple Game Music Loops”, CC0 1.0.
- `assets/audio/music/music_power_restored.ogg` — same CC0 music pack, warmer restoration loop.
- All four files are recorded in `assets/licenses/nemotron.csv`. The original audio archives and unused ZIP packs are excluded.

## Live runtime contract

- Preserve the existing `GameSignals`, `AudioManager`, `MusicManager`, and `SenseManager` autoloads.
- The reviewed OGGs serve click/glass/impact and dark/restored music states; procedural audio remains the fallback for sounds without a reviewed file.
- Captions are compact and centered along the bottom. Stopcock haptics are optional feedback cues, not a simulation of actual mechanical resistance.
- No smell, heat or real tactile feedback is represented.

## Manual acceptance still required

- [ ] Verify music loops/crossfades and SFX levels on an actual audio device.
- [ ] Verify 3D spatialisation in the room.
- [ ] Verify captions and controller haptics on supported OpenXR hardware.
