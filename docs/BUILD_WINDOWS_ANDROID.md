# Windows and Android OpenXR build guide

## Pinned baseline

Clone with submodules enabled so the pinned Godot XR Tools 4.5.2 addon is present: git clone --recurse-submodules https://github.com/kv-creates/rigor-xr.git. The addon provides the world-space 2D UI surface and controller laser-pointer interaction.

- Godot **4.8.0 Standard** and matching export templates.
- JDK 17 and Android Studio/SDK for Android exports.
- No external asset pack is required by the current repository.

## Windows desktop

1. Install Godot 4.8.0 Standard.
2. Import project.godot and run the project.
3. Run the automated smoke suite.
4. In Project → Export, add Windows Desktop.
5. Export to a clean dist/windows/ directory.
6. Test the exported application on a second Windows machine without the editor.
7. Record the binary SHA-256, engine version, and test date.

The Windows renderer can use Forward+ for desktop visual quality; Android should use its own tested platform override. Do not add ray tracing or post-processing without profiling.

## Android OpenXR headset

1. Install OpenJDK 17 and Android Studio with Android SDK/build tools.
2. Configure Android SDK and Java paths in Godot Editor Settings.
3. Configure the target headset runtime and Android OpenXR support.
4. Create an Android export preset with XR Mode = OpenXR and the appropriate headset feature set.
5. Godot 4.6+ can export directly to many Android-compatible OpenXR devices; the OpenXR vendor plugin is optional but recommended for device-specific extensions and store release integration.
6. Export a debug APK, install on the physical headset, and verify launch and tracking.
7. Compare renderer configurations on the target hardware. Godot's Android XR documentation currently advises that the Compatibility renderer may be safer on Android XR devices, while general XR guidance recommends Mobile for standalone headsets. Do not assume either setting works universally.
8. Test UI readability, controller input, session start/stop, and at least ten minutes of sustained operation.
9. Only after passing the device checks should a signed release APK/AAB be produced. Keep keystores and passwords outside Git.

## Device acceptance checklist

- [ ] Cold launch works offline.
- [ ] Desktop mode works without an OpenXR runtime.
- [ ] Missing OpenXR runtime produces a clear message.
- [ ] Headset mode initializes on the target hardware.
- [ ] Head pose and both controller poses track correctly.
- [ ] Controller UI interaction is tested on-device.
- [ ] Text is readable and reachable without forced camera movement.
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
