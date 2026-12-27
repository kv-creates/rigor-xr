# QA and release gates

## Automated CI matrix

The pinned Godot 4.8.0 pipeline performs:
1. project import and headless parse;
2. scientific/data/capsule/application smoke suite;
3. Windows x86_64 desktop export and executable presence check;
4. Android ARM64 generic OpenXR debug APK export;
5. APK signature, package ID, ARM64 native runtime, and bundled OpenXR action-map inspection;
6. SHA-256 generation and artifact upload.

The smoke suite covers nine catalogue tracks, reference calculations for analytical models, source-row integrity for the real datasets, source-value regression checks, all nine mission entries, evidence panels, headset UI construction, and blind protocol round-trip.

## Local validation commands

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

## Manual desktop acceptance

- [ ] Fresh clone imports using Godot 4.8.0 Standard.
- [ ] Dashboard search and discipline filter narrow the catalogue correctly.
- [ ] Nine mission cards show the source/evidence description.
- [ ] Every mission opens and returns to the dashboard.
- [ ] Prediction must be entered and locked before running.
- [ ] All parameter controls change the intended source filters or model inputs.
- [ ] Result metrics, assumptions, source labels and charts are readable.
- [ ] Source measurements and calculated model curves remain distinct.
- [ ] PIV profile shows source standard deviations and states the row-order axis limitation.
- [ ] NASA archive filters produce non-empty source-derived population results and annual counts.
- [ ] Battery cell, conditioning and SOC selectors load source traces and reject missing combinations.
- [ ] Capsule export/import works for all nine mission IDs and keeps prediction/outcome blind.
- [ ] No network is required for mission execution.

## Build outputs

- [ ] Windows x86_64 executable/PCK exports and is present in the CI artifact.
- [ ] Android ARM64 generic OpenXR APK exports and has a valid debug signature.
- [ ] APK package ID, ARM64 Godot runtime library, and OpenXR action map are present.
- [ ] ZIP artifacts include SHA-256 checksums.
- [ ] Windows executable launches outside the editor.

## Visual evidence output

CI generates ten source-data PNG charts and a landscape RIGOR-XR-Evidence-Preview-Report.pdf from the committed experiment CSVs/reference tables. A separate Xvfb/Mesa job launches the Godot app and captures the dashboard plus all nine mission workspaces. These are actual desktop application captures, not headset-camera footage. Verify each screenshot and PDF before using them in a competition submission.

## Physical Android headset acceptance

CI cannot emulate a real OpenXR headset. On the target device, record the headset model/runtime, Godot version, APK SHA-256 and renderer, then test:
- [ ] cold launch and OpenXR session initialization;
- [ ] head pose and left/right controller tracking;
- [ ] world-space panel placement, legibility, controller ray hits and trigger clicks;
- [ ] all nine labs open/exit without app loss;
- [ ] sustained ten-minute thermal and frame-rate test;
- [ ] APK installation and offline run.

Do not label the project device-certified until these physical checks have been completed.
