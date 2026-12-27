# QA and release gates

## Automated checks

Run:

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

CI must pass before merging. The smoke suite covers catalogue metadata, scientific reference calculations, experimental CSV ingestion, invalid parameter rejection, blind capsule privacy/schema, application boot, four mission scene entries, HUD construction, and return navigation.

## Manual desktop acceptance

- [ ] Fresh clone imports in Godot 4.8.0 without missing resource warnings.
- [ ] Atlas layout works at 1440×900 and a smaller window.
- [ ] Each mission opens and returns to the atlas.
- [ ] Prediction must be entered and locked before running.
- [ ] All four science models return finite values and readable plots.
- [ ] Pendulum measured trace is labelled separately from the theoretical trajectory.
- [ ] Exported blind protocol contains no prediction or outcome.
- [ ] Imported protocol sets parameters and asks the replicating learner for a new prediction.
- [ ] App runs without internet access.

## Build artifact acceptance

- [ ] Windows x86_64 export job completes and uploads RIGOR-XR-Windows-x86_64.
- [ ] Exported Windows executable launches outside the editor.
- [ ] Android OpenXR Generic preset exports an ARM64 APK with the intended OpenXR mode.\n- [ ] CI verifies APK signature, package ID, ARM64 native library, and OpenXR action-map payload.\n- [ ] SHA-256 checksums are included with both platform artifacts.\n- [ ] Android export artifact is installed and launched on the actual target headset; CI export alone is not device verification.

## Android headset acceptance

A CI parse test does not validate OpenXR. Test on the actual headset and record:
- Headset make/model, OS/runtime version, and connection method.
- Godot version, export template, Android SDK/build-tools, and JDK versions.
- Renderer, APK SHA-256, and build date.
- Cold launch, session start/stop, head tracking, controller tracking, UI interaction, readable text, and 10-minute thermal/frame-rate run.

## Release blockers

Do not label the project a complete headset release until controller interaction and comfort have been exercised on the target hardware. Do not claim a signed APK or Windows installer unless the binary exists and has been tested outside the editor.
