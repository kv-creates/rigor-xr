# Windows and Android OpenXR build guide

## Pinned baseline

- Godot **4.8.0 Standard** and matching export templates.
- JDK 17 and Android Studio/SDK for Android exports.
- No external asset pack or submodule checkout is required.

## Windows desktop

A pinned Windows Desktop export preset is committed as export_presets.cfg. GitHub Actions builds a Windows x86_64 executable and uploads it as the RIGOR-XR-Windows-x86_64 artifact after the headless smoke suite passes.

1. Install Godot 4.8.0 Standard.
2. Import project.godot and run the project.
3. Run the automated smoke suite.
4. In Project → Export, add Windows Desktop.
5. Export to a clean dist/windows/ directory.
6. Test the exported application on a second Windows machine without the editor.
7. Record the binary SHA-256, engine version, and test date.

The Windows renderer uses Forward+ for desktop visual quality. Do not add ray tracing or post-processing without profiling.

## Android OpenXR headset

A generic Android OpenXR debug preset is also included in export_presets.cfg (ARM64, OpenXR mode, debug signing). GitHub Actions installs the SDK/JDK, exports the APK, and uploads it as an artifact when the job passes. It intentionally does not enable a Meta/Pico vendor extension because the target headset model has not been confirmed. Godot 4.6+ supports a generic OpenXR loader on most Android-compatible headsets; device-specific vendor features can be added after hardware confirmation.

1. Install OpenJDK 17 and Android Studio with Android SDK/build tools.
2. Configure Android SDK and Java paths in Godot Editor Settings.
3. Configure the target headset runtime and Android OpenXR support.
4. Create an Android export preset with XR Mode = OpenXR and the appropriate headset feature set.
5. Godot 4.6+ can export directly to many Android-compatible OpenXR devices; vendor plugins are optional and should be added only when a device-specific extension is needed.
6. Export a debug APK, install on the physical headset, and verify launch and tracking.
7. Compare renderer configurations on the target hardware. Godot's Android XR documentation currently advises that the Compatibility renderer may be safer on Android XR devices, while general XR guidance recommends Mobile for standalone headsets. The project uses a mobile-platform Compatibility override as a conservative starting point; verify it on the actual headset.
8. Test UI readability, controller laser targeting, trigger clicks, session start/stop, and at least ten minutes of sustained operation.
9. Only after passing the device checks should a signed release APK/AAB be produced. Keep keystores and passwords outside Git.

## Device acceptance checklist

- [ ] Cold launch works offline.
- [ ] Desktop mode works without an OpenXR runtime.
- [ ] Missing OpenXR runtime produces a clear message.
- [ ] Headset mode initializes on the target hardware.
- [ ] Head pose and both controller poses track correctly.
- [ ] Controller laser ray hits the world-space UI panel.
- [ ] Trigger click activates buttons and sliders.
- [ ] UI text is readable and reachable without forced camera movement.
- [ ] Renderer comparison is completed on the actual target.
- [ ] Ten-minute thermal/performance test passes.
- [ ] All four missions open and return.
- [ ] Science results include units and assumptions.
- [ ] APK hash, export preset, and test record are stored with the release.

## Important

A passing desktop CI job is not evidence of Android export success. The current repository does not claim a built or signed APK or Windows installer until the actual artifacts are exported and tested.

References:
- [Godot 4.8 — Deploying to Android](https://docs.godotengine.org/en/4.8/tutorials/xr/deploying_to_android.html)
- [Godot 4.8 — OpenXR Settings](https://docs.godotengine.org/en/4.8/tutorials/xr/openxr_settings.html)
- [Godot 4.8 — Introducing XR Tools](https://docs.godotengine.org/en/4.8/tutorials/xr/introducing_xr_tools.html)
