# GPT handoff — RIGOR XR / The Mystery Bottle

## Testing branch update

The `testing/titration-scene-fixes` branch adds flask placement and alignment cues, clearer dilution guidance, and Station B settling and completion guidance. Station B remains independent of titration. The README gallery has been refreshed from the running Godot scene, including placement and Station B completion captures.

Local Godot 4.8 checks completed for science/scene contracts, full and mistake titration playthroughs, separation and flask placement. Runtime capture scripts completed using the Compatibility renderer. Godot reported screen-space AA and object-leak warnings during capture or shutdown. Physical headset acceptance and CI validation of the new commit remain outstanding.

## Release state

The Mystery Bottle titration rebuild has been merged into `main`.

- PR: https://github.com/kv-creates/rigor-xr/pull/24
- Tested PR head: `3d0743905c244250cdae47716596dde56949d75d`
- Squash merge: `10203ed3e3818071eee3213b05061828a2b751e8`
- Successful PR validation: https://github.com/kv-creates/rigor-xr/actions/runs/52724560983
- Latest main validation: https://github.com/kv-creates/rigor-xr/actions/runs/52725359484
- Screenshot-gallery commit on main: `94b8c326057e9f3a18e9fca684b947974543c6f8`

The PR validation completed successfully: Godot 4.8 project import; titration science and scene tests; full primary and transfer playthrough; five live gameplay captures; Windows x86_64 export; Android ARM64 OpenXR APK export, package/signature/native payload verification and checksum generation. The latest main workflow (run 52725359484 on main SHA `e2163ce6e31feb194dbfcbc56b5d26dedb4605d1`) has also passed import, science/scene tests, full playthrough, runtime screenshot capture, artifact upload and screenshot-gallery commit. Its Windows/Android jobs were queued when this note was refreshed. Both platform exports, APK verification and artifacts passed on the tested PR head in run 52724560983 before merge.

## Product state

The game opens directly into the furnished analytical laboratory. The only mission is **The Mystery Bottle**: determine unknown HCl concentration using standard 0.100 mol/L NaOH. Mission actions are performed on physical 3D objects; the HUD is read-only and the pause panel contains accessibility/comfort settings only.

The sequence includes goggles and gloves; burette conditioning, funnel filling/removal and tip flushing; meniscus reading with camera-view-angle parallax; a 25.0 mL volumetric aliquot with pipette filler; phenolphthalein; rotating stopcock and flask swirling; dropwise endpoint; two consecutive titres agreeing within 0.10 mL; physical bench keypad; power restoration; a new unknown with a hidden bubble fault; offline repair diagnosis; waste sorting; glassware cleaning; and local teacher-report export.

Water added to the titration flask changes total volume and instantaneous pH but does not change HCl moles or the equivalence titre. The player is asked to explain this.

## Code layout

- `scripts/science/titration_chemistry.gd`: stoichiometry, actual-moles pH, dilution invariance, titrant and measurement helpers.
- `scripts/lab/lab_environment.gd`: GPT runtime host, read-only HUD mount, power relay and mission router.
- `scripts/lab/titration/`: world props, procedure state, offline repair robot, read-only HUD and report export.
- `scripts/game/`: mission definition, game root and shared signal bus.
- `scripts/player/`: first-person movement and world-object interaction.
- `scripts/ui/`: pause/accessibility-only panel.
- `tests/run_tests.gd`: chemistry and scene-contract tests.
- `tests/run_full_playthrough.gd`: deterministic in-world primary and transfer route.
- `tests/capture_full_gameplay.gd`: five captures generated from the running game.
- `.github/workflows/validate.yml`: import/tests/playthrough/screenshots plus Windows and Android exports.
- `docs/TITRATION_SPEC.md`: node names, signals, ownership and scientific contracts.

The committed live screenshots are in `docs/screenshots/gameplay/`:
- `00-mystery-bottle-lab.png`
- `01-burette-preparation.png`
- `02-prepared-aliquot.png`
- `03-pink-endpoint.png`
- `04-power-restored.png`

The workflow also publishes run artifacts:
- `RIGOR-XR-Mystery-Bottle-live-gameplay`
- `RIGOR-XR-Titration-Windows-x86_64`
- `RIGOR-XR-Titration-Android-OpenXR-ARM64-debug`

## Agent ownership

- GPT: gameplay, science, UI, tests, CI and product docs.
- Antigravity: `scenes/`, `assets/models/`, `assets/textures/`, `shaders/` and `scripts/interaction/`.
- Nemotron: `scripts/audio/`, `scripts/senses/` and `scenes/senses/`.

Keep Antigravity and Nemotron source folders stable unless a cross-owner contract change is coordinated. Node paths, interaction metadata and signal signatures are defined in `docs/TITRATION_SPEC.md`.

## Remaining manual acceptance

CI exports are not physical-device testing. Still test on an actual Windows machine and a supported Android OpenXR headset: first-person controls, headset entry, trigger/grip mapping, stopcock manipulation, keypad selection, seated mode, readability, motion comfort, frame pacing, thermals and battery. No manual Windows-device or headset test is claimed by this handoff.

## Resume checklist

1. Check the current `main` SHA and the latest Actions run before editing.
2. Preserve the merged Mystery Bottle mission; do not restore reaction kinetics, the shock tube, 1700 K case, prediction pad, sliders or Run Model controls.
3. Keep science tests strict; fix implementation defects rather than weakening assertions.
4. Capture screenshots only from the running Godot scene.
5. Coordinate node/signal interface changes with Antigravity and Nemotron using `docs/TITRATION_SPEC.md`.


## Release integration — branch gpt/release-audio-mistake-suite

- Graphics PR #25 merged to main at `e411bc4f788fd49c641889570092d8bc1158350b`. The tested PR run #52733883413 passed Godot import/science/scene tests, full world-object playthrough/capture, Windows x86_64 export and Android ARM64 OpenXR APK verification.
- Post-merge main run #52734427381 completed successfully for Godot import/tests, Windows x86_64 export and Android ARM64 OpenXR APK export.
- New integration branch: `gpt/release-audio-mistake-suite`. It includes the 4 reviewed Nemotron CC0 OGG files + provenance, existing-manager audio wiring, compact HUD/captions, desktop mouse-wheel stopcock stepping, OpenXR right-grip wrist-roll stepping, automated coverage for 17 currently-recorded mistake codes, negative keypad/waste-gate checks on the correct route, and docs updates.
- The Nemotron branch itself is stale/diverged and not to be merged directly; use the clean port from this branch.
- Educational-fidelity language: “The game trains procedure, observation and judgement, not real stopcock or pipette feel.” Haptics are cue pulses only, not mechanical resistance.
- Screenshots must remain real Godot captures. Physical PC/headset manual acceptance has not been performed. The README contains the manual acceptance checklist.
- Next: open/review PR for this branch; wait for Godot test/mistake suite, Windows and Android OpenXR jobs; debug failures without relaxing assertions. Only after every gate is green may the optional separating-funnel station be considered.


## Station B + README completion — branch gpt/separating-funnel-readme-release

- Main baseline verified before Station B work: current main SHA `19e833a89e3f3f9eddc8eb7905b01f60edc580b6`. Post-merge main run `52737810255` passed Godot import, titration science/scene tests, all 17 titration mistake routes, the complete titration playthrough, live screenshot capture and both Windows x86_64 and Android ARM64 OpenXR export jobs.
- Earlier integration PR #26 is merged; merge commit `2b18b48913e714c0989644f26c1b581b4d00b7e5`. Windows, Android APK and live gameplay artifacts were uploaded from green PR run `52737115995`.
- New branch: `gpt/separating-funnel-readme-release`.
- Station B is mounted as `Lab/SeparationMission` and `Lab/ExperimentApparatus/SeparatingFunnelStation`. It has independent procedure state and uses action IDs prefixed `separation_`; titration state and reports are not modified.
- Station B reference data: 55 mL water (0.998 g/mL) and 45 mL vegetable oil (0.910 g/mL). Order: predict oil upper; secure stopper; invert; vent away from operator; return upright; settle; remove stopper; position aqueous receiver; drain lower phase and close at interface; pour upper oil from the top.
- Station B scripts: `scripts/lab/separation/separation_chemistry.gd`, `separation_world_builder.gd`, `separating_funnel_mission.gd`.
- Tests: `tests/run_separation_playthrough.gd` covers 17 negative cases plus one correct route. Two additional runtime screenshots are captured by `tests/capture_separation_station.gd`. CI verifies seven images total.
- README rebuilt to cover both stations, science boundaries, runtime screenshot gallery, desktop/OpenXR controls, teacher report, artifacts, build requirements, repository map and manual acceptance. The required statement remains explicit: “The game trains procedure, observation and judgement, not real stopcock or pipette feel.”
- No physical Windows PC or OpenXR headset testing is claimed. Hardware acceptance must include Station B reach/comfort and safe-vent interaction.
- Next: run PR CI. Fix every Godot/runtime/test/export error without weakening assertions. Do not merge until Godot import, both playthroughs, seven live screenshots, Windows build and Android OpenXR APK all pass. After merge, verify the corresponding main run and screenshot-gallery commit.


## Final two-station release — merged and CI-verified

- PR #27: https://github.com/kv-creates/rigor-xr/pull/27
- Merge commit: `f8a93c9ab73bebe01e4db39c7b1644bd498652fd`
- Successful post-merge validation: https://github.com/kv-creates/rigor-xr/actions/runs/52741229473
- Screenshot-gallery commit/current main SHA: `06bf4bc80b65222fc893a01a2bc1ec474297de26`
- The post-merge run passed project import, chemistry/scene tests, all titration mistake routes, correct Mystery Bottle two-case playthrough, Station B density/scene checks, 17 separation mistake routes plus correct phase separation, seven runtime captures, Windows x86_64 export, Android ARM64 OpenXR APK export, APK signature/package/ABI/OpenXR payload checks and checksum.
- Verified artifact IDs from that main run: Windows `18236367800`, Android OpenXR APK `18236869086`, gameplay evidence `18237705422`.
- README now links these build and evidence artifacts, shows the seven committed real runtime captures and contains the explicit learning boundary: “The game trains procedure, observation and judgement, not real stopcock or pipette feel.”
- Station B remains a separate `RigorSeparatingFunnelMission` with a `separation_*` interaction namespace. It does not alter the HCl/NaOH titration state machine.
- No physical Windows PC or OpenXR headset manual test has been performed. The README's target-device checklist remains open; the exports are verified CI artifacts only.
