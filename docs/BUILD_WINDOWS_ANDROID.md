# Windows, Android OpenXR and mixed-reality build guide

## Baseline toolchain

- Godot 4.8.0 Standard and matching export templates.
- Windows Desktop export preset.
- JDK 17, Android SDK/NDK and ARM64 Android OpenXR Generic preset.

## Windows desktop

CI builds Windows x86_64 executable and PCK using the committed Windows preset. Extract both into one directory and run RIGOR-XR.exe.

Desktop input:
- WASD move; Shift sprint; Space step/jump;
- hold right mouse and move to look; release to restore the cursor;
- E interact; Tab mission directory; F1 field guide; Esc release cursor.

## Android generic OpenXR

The generic Android preset targets ARM64, OpenXR and immersive mode. CI installs the required toolchain, exports the debug APK and checks package ID, signature, architecture/runtime and bundled action map.

On the target headset:
1. enable developer mode and USB debugging;
2. install the debug APK;
3. launch into the OpenXR runtime;
4. test head pose, both controller trackers, UI laser/trigger, teleport ray, snap turn, all nine lab doors, stations and exit navigation;
5. record renderer, APK SHA-256, headset/runtime, build date and test result.

## Mixed-reality / passthrough

The app checks the runtime through XRInterface for passthrough support and compatible blend modes before enabling alpha/additive composition. The virtual room shell can be hidden while the scientific apparatus remains.

**Device-specific limitation:** a generic Android OpenXR APK does not include a Quest/Pico/other vendor passthrough extension or grant vendor camera permissions. A target device may require the Godot OpenXR Vendors plugin or equivalent runtime-specific integration. The app must report unavailable if the runtime does not support it.

Current overlay behaviour:
- capability check first;
- enable runtime passthrough only when supported;
- place the apparatus stage in front of the current headset camera;
- hide the virtual room shell;
- restore the prior virtual room transform when passthrough is disabled.

It is **not** spatially anchored and has no room scanning, occlusion mesh, environmental understanding or persisted world map. Do not describe it as those features.

## Physical acceptance checklist

- [ ] cold launch and offline experiment execution;
- [ ] OpenXR initialization succeeds on the selected headset;
- [ ] head and both controller trackers report expected poses;
- [ ] panel can be targeted and clicked with a controller;
- [ ] teleport targets are reachable; snap-turn works;
- [ ] every lab door and four stations can be targeted;
- [ ] text is legible and controls are within comfortable reach;
- [ ] passthrough enabled only if the runtime reports support;
- [ ] virtual room shell hides and scientific apparatus remains during passthrough;
- [ ] 10-minute sustained thermal/performance run;
- [ ] no boundary collisions or unexpected player falls;
- [ ] all nine labs open/exit and preserve the experiment session behaviour.

A green CI export is not physical headset validation. Keep keystores outside Git and record device-specific evidence before claiming device certification.
