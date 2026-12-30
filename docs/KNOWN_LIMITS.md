# Known limits and final acceptance plan

## What the automated release proves

A green GitHub Actions run proves only the exact commit that it reports:
- Godot 4.8 project import and script/class registration.
- Chemistry unit and active-scene contract tests.
- Full playthrough assertions for prediction, model run, misconception hint, explanation, transfer, local persistence, power relay, teacher-report files and restart.
- Live screenshot capture from the running game.
- Windows x86_64 export plus checksum verification.
- Android ARM64 generic OpenXR APK export, signature/package and native payload checks.

It does not prove real-world comfort, performance, controller ergonomics or compatibility on a particular PC/headset.

## Known product boundaries

- **One mission:** only the Chemistry Wing is part of the active game. The previous ten-world campus/directory is preserved at the legacy-ten-worlds tag, not shipped as the current experience.
- **Scientific range:** the Arrhenius fit is restricted to 1250–1650 K. The 1700 K case is a transfer prompt about extrapolation, not a measured or accepted experiment run.
- **Reference data:** the bundled NIST marker values are tabulated values calculated from the published fit; they are not independent raw detector measurements.
- **Sample prop:** the separate preparation beaker is a visual handling exercise. It is not a real chemical or a representation of an actual acetaldehyde sample.
- **Sensory substitution:** visual vapour, procedural sound, captions, virtual hand lag and optional haptics do not reproduce smell, heat or force. Virtual hand lag is visual only.
- **Audio provenance:** placeholder WAV files from the Nemotron source branch were not shipped because its own register marked them unlicensed placeholders. The active project makes original procedural sound cues at runtime; these are synthetic, not recordings.
- **Persistence:** progress, settings and reports remain on the device. There is no roster, account system, cloud sync or remote teacher dashboard.
- **Build signing:** Android APK is a generic debug-signed development build, not store-signed. The Windows build is a development export.
- **Performance:** no FPS or thermal target is claimed for end-user hardware from CI.

## Manual PC checks

- [ ] Run the downloaded Windows package on a clean Windows machine; keep the EXE and PCK together.
- [ ] Complete the full flow without using the test harness: tutorial, RISE/FALL/SAME prediction, temperature change, Run, beaker grab/tilt/pour, waft cue, wrong-answer PATCH hint, three explanations, 1700 K transfer, power restoration, report export, restart.
- [ ] Test WASD/mouse, E/left-click, F, N+mouse, Q, R and Esc.
- [ ] Verify report files and settings persist after closing and reopening the app.
- [ ] Check captions on/off, audio sliders, seated mode and hand-motion cue toggle.
- [ ] Record PC model, GPU, display resolution, build SHA-256, test date and observed frame time/issues.

## Manual headset checks

- [ ] Install the APK with ADB or the target headset's approved developer workflow.
- [ ] Confirm OpenXR session starts and both controller poses track.
- [ ] Verify pointer, trigger, grip, teleport and right-controller menu button.
- [ ] Confirm the virtual hand lag is only a visual cue and does not interfere with actual tracking.
- [ ] Test seated origin offset and ensure floor alignment remains comfortable.
- [ ] Confirm captions, audio levels and haptics work or degrade gracefully when a device feature is unsupported.
- [ ] Complete one full Chemistry mission and export a teacher report.
- [ ] Record headset make/model, OS, runtime version, APK checksum, test date, frame time, thermal behaviour and issues.

No physical PC or headset acceptance run is claimed in this repository automation.
