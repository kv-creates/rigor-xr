# Build guide — Chemistry desktop and Android OpenXR

## Toolchain

| Component | Requirement |
|---|---|
| Engine | Godot 4.8.0 Standard |
| Export templates | Matching Godot 4.8 templates |
| Desktop | Windows x86_64 |
| Android Java | JDK 17 |
| Android SDK platform | Android 36 |
| Android build tools | 36.1.0 |
| Android NDK | 29.0.14206865 |
| XR target | Generic Android ARM64 OpenXR runtime |

The Chemistry room GLB, textures and Blender source are committed. Blender is not required for a normal clone/import/export. The old ten-world source assets are not part of this build.

## Clone, import and run

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
~~~

Open the project in Godot 4.8 and run scenes/main.tscn. The build launches directly into the Chemistry Wing.

## Desktop controls

| Input | Action |
|---|---|
| WASD | Walk |
| Mouse | Look |
| E / left click | Interact |
| F | Grab / release a physics prop |
| N + mouse movement | Tilt a held beaker |
| Q | Waft the training sample |
| R | Run the experiment after prediction |
| Esc | Pause / settings |

## Windows export

Install matching Godot export templates and select Windows Desktop.

~~~bash
mkdir -p dist/windows
godot --headless --xr-mode off --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"
~~~

Distribute RIGOR-XR.exe and RIGOR-XR.pck together. Do not separate the PCK from its executable.

## Android OpenXR export

Set the Java SDK and Android SDK paths in Godot Editor Settings. Install the SDK components from the toolchain table and matching Godot templates. Select Android OpenXR Generic.

~~~bash
mkdir -p dist/android
godot --headless --xr-mode off --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
~~~

The exported APK is a generic debug-signed development package with application ID org.rigorxr.lab. It is not production/store signed.

## CI outputs

The validate workflow runs Godot import and regression tests, full gameplay, screenshot capture, Windows export and Android export. Each successful platform job publishes its package with SHA-256 checksums. Use the newest successful run for the current main commit; a previous commit's artifact is not proof for the latest source.

## Physical device validation

A successful export validates packaging, not a physical headset. Follow the PC and headset checklists in KNOWN_LIMITS.md before presenting this as device-accepted.
