# GPT handoff — RIGOR XR / The Mystery Bottle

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
