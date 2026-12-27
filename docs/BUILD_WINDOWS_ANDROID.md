# Windows and Android XR build guide

The source project is structured for both targets, but an APK/installer is not produced by a source commit. Export templates, SDKs, runtime support, signing, and on-device validation are separate release requirements.

## Pinned project baseline

- Godot **4.8.0 Standard**.
- No third-party asset pack is required for the current procedural shell.
- The project currently selects the **Mobile** renderer as a starting point for modern XR. Godot's Android XR deployment guide still warns that Compatibility can be the safer choice on some Android XR devices, while its general XR setup guide recommends Mobile for standalone XR. Treat renderer selection as a device test, not an assumption: create clean Mobile and Compatibility test exports and keep the one that passes the target headset's launch, visual, and sustained-frame tests.

## Windows desktop

1. Install Godot 4.8.0 Standard and matching export templates.
2. Open `project.godot` and wait for the editor import to finish.
3. Run the project and verify the mission atlas.
4. Open each mission and verify the orbit camera, parameter controls, prediction lock, and graceful missing-adapter message.
5. In **Project → Export**, add **Windows Desktop** and export to a clean `dist/windows/` directory.
6. Test on a second Windows machine without the editor. Confirm the app starts, the UI scales, and the lab can be exited/re-entered.

## Android OpenXR headset

1. Install OpenJDK 17 and Android Studio with the Android SDK platform/build tools required by Godot 4.8.
2. In Godot Editor → **Editor Settings → Export → Android**, configure the SDK and Java paths.
3. Configure the Android OpenXR path. Godot 4.6+ supports direct export to many Android-compatible OpenXR devices; install the Godot OpenXR vendor plugin when your target needs vendor-specific loaders/extensions or store integration.
4. Use a unique package name (the suggested starting identifier is `org.rigorxr.lab`). Configure the correct orientation, architectures, minimum SDK, and headset vendor requirements.
5. Add an Android export preset. Enable the Gradle build when required by the device/plugin. Select XR Mode = OpenXR and the target device's XR feature.
6. Export a debug APK and install it on the actual headset. Do not treat an emulator launch as a headset validation.
7. Verify OpenXR session start/stop, tracked head pose, controller discovery, readable UI at headset resolution, seated/standing comfort, and at least ten minutes of thermal/performance behaviour.
8. Only then prepare a signed release APK/AAB. Keep keystores and passwords outside Git and CI logs.

## Device acceptance checklist

- [ ] Cold launch works with no internet connection.
- [ ] Desktop mode works without a usable OpenXR runtime.
- [ ] Headset mode reports a useful failure when the runtime is absent.
- [ ] OpenXR initializes on the target device and the camera tracks correctly.
- [ ] Left/right controller nodes are tracked; interaction bindings are tested on-device.
- [ ] Text is readable and reachable without forced camera movement.
- [ ] Mobile and Compatibility renderer exports have been compared on the actual target.
- [ ] Ten-minute headset test shows no crash or thermal shutdown.
- [ ] Every mission opens and returns to the atlas.
- [ ] Science results include units, assumptions, and model version.

## Important

This guide is not proof of a successful export. Record the exact headset model, Godot version, Android SDK/build-tools versions, renderer, export preset, APK hash, and test date with each release candidate.

Reference: [Godot 4.8 — Deploying to Android](https://docs.godotengine.org/en/4.8/tutorials/xr/deploying_to_android.html) and [Godot 4.8 — Setting up XR](https://docs.godotengine.org/en/4.8/tutorials/xr/setting_up_xr.html).
