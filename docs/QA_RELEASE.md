# QA and release gates — campus-first RIGOR XR

## Automated CI checks

1. Godot 4.8.0 project import/headless parse.
2. Scientific model, source data and capsule smoke suite.
3. All scenario-deck cases executed through the real ScienceAdapter and checked against mission parameter bounds.
4. Campus scene startup: player, camera, field HUD, optional directory, nine lab-door interaction areas and room transforms.
5. XR rig: world-space panel, both UI lasers, both teleport/interact rays.
6. All nine lab workspaces: room set dressing, apparatus, four station areas, scenario deck, result panel, evidence panel and capsule picker.
7. Prediction lock required before run; parameter/scenario changes clear the previous prediction.
8. Lab apparatus responds to model output for pendulum, beam and diffusion.
9. XR HUD can be reparented into the world-space SubViewport and restored to desktop CanvasLayer.
10. Windows export, Android generic ARM64 OpenXR export, APK structural verification, source-data report build and actual desktop screenshot capture.

## Local commands

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

## Manual Windows play test

- [ ] New user launches directly into the 3D campus, not a full-screen chart/dashboard.
- [ ] W/A/S/D, sprint, look and E interaction behave as documented.
- [ ] All nine lab doorways can be entered and exited.
- [ ] Each lab has four approachable stations and visible apparatus.
- [ ] Scenario deck contains at least two valid scenarios per mission.
- [ ] Scenario changes require a new prediction.
- [ ] Prediction lock is mandatory before a run.
- [ ] Pendulum, beam and diffusion apparatus respond to model outputs.
- [ ] Source/reference observations remain distinguishable from calculated models.
- [ ] Blind protocol export/import works in every lab.
- [ ] Directory and field guide remain available as navigation support.

## Manual headset test

- [ ] Generic OpenXR APK installs and launches on the chosen headset.
- [ ] Head pose and both controllers track.
- [ ] Controller ray/trigger operates the UI and lab stations.
- [ ] Teleport works on floor surfaces and snap turning is discrete.
- [ ] Panel is readable, placed to the side and doesn't occlude apparatus.
- [ ] Open/exit every lab.
- [ ] AR button performs capability detection; unavailable state is honest.
- [ ] On supported passthrough devices, apparatus appears as a camera-relative overlay and virtual shell is hidden/restored cleanly.
- [ ] Do not claim spatial anchors or occlusion until implemented and physically tested.
- [ ] Ten-minute sustained session and comfort review.

## Known release boundary

CI can test script/scene construction, desktop application capture and Android APK packaging. It cannot certify physical locomotion comfort, controller tracking, passthrough permissions, environmental occlusion, headset thermals or frame rate. Those remain physical-device release gates.
