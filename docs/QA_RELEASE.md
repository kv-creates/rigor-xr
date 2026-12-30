# QA and release checklist

## CI gates

The validate workflow is required for PRs and main pushes:
1. Godot 4.8 import and Chemistry unit/scene regression.
2. Full run-through: physical prediction, real HUD-to-lab model execution, beaker grab/release, safe waft technique, misconception hint, explanation questions, 1700 K transfer, persistence, power restoration, teacher-report export, pause/settings and restart.
3. Five runtime screenshot states generated from the game scene.
4. Windows x86_64 export plus SHA-256 verification.
5. Android ARM64 OpenXR debug APK export, signature, package and native OpenXR payload verification.

A passing status applies only to the exact SHA shown on the run. Review the newest green run at the current main head.

## Manual acceptance still required

- [ ] PC: run Windows EXE and PCK together and complete the entire learner flow.
- [ ] PC: verify keyboard/mouse, beaker physics, sound levels, captions, settings persistence, report files and restart.
- [ ] Headset: install generic APK, start OpenXR and verify head/controller tracking.
- [ ] Headset: test trigger, grip, teleport, pause, seated offset, captions, audio and optional haptics.
- [ ] Headset: complete the whole Chemistry mission; inspect readability, comfort, frame time and thermal behaviour.

CI export success is not a headset test. Do not report physical acceptance without a dated device record.
