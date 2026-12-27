# Windows desktop and Android OpenXR build guide

## Toolchain

- Godot 4.8.0 Standard and matching export templates.
- Desktop build uses the Windows Desktop export preset.
- Android uses OpenJDK 17, Android SDK/NDK and the Android OpenXR Generic preset (ARM64).

## Windows

The Windows Desktop export preset writes dist/windows/RIGOR-XR.exe. GitHub Actions runs the export on Linux using Godot's Windows export template, verifies the executable exists, and uploads executable, PCK and SHA-256 checksum as RIGOR-XR-Windows-x86_64.

## Android generic OpenXR

The Android OpenXR Generic preset:
- targets ARM64;
- sets XR mode to OpenXR;
- uses immersive mode;
- does not enable a vendor-specific Meta/Pico feature extension;
- is a debug export, not a Play Store or headset-vendor store release.

CI installs JDK 17 and Android SDK packages, configures Godot's paths, exports the APK and checks APK signature, package ID, ARM64 Godot runtime and action-map payload. The APK and checksum are uploaded as RIGOR-XR-Android-OpenXR-ARM64-debug.

## Physical headset

A green export is not evidence of device launch. On the exact target headset:
1. enable developer mode and USB debugging;
2. install the generic ARM64 debug APK;
3. launch in the headset's OpenXR runtime;
4. confirm head tracking, both controllers, panel raycast/trigger interaction and panel legibility;
5. enter/exit every mission;
6. run a ten-minute thermal/frame-rate session and record observations.

Godot's Android XR renderer support differs between devices. The project uses a Compatibility mobile override as an initial choice; compare supported renderer settings on the actual headset before release. No device-specific store claim is made by the generic export.

## Release checklist

Keep keystores outside Git. Record the tested headset model/runtime, Godot and SDK versions, renderer, date, and APK SHA-256 with any signed release.
