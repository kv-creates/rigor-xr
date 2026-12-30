# Build guide — Mystery Bottle desktop and Android OpenXR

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

The furnished chemistry lab GLB, textures and Blender source are committed. Blender is not required for a normal clone/import/export.

## Clone, import and run

~~~bash
git clone https://github.com/kv-creates/rigor-xr.git
cd rigor-xr
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
godot --headless --xr-mode off --path . --script res://tests/run_full_playthrough.gd
godot --headless --xr-mode off --path . --script res://tests/run_separation_playthrough.gd
~~~

Open the project in Godot 4.8 and run scenes/main.tscn. The game starts in the furnished Chemistry Wing, with the Mystery Bottle and optional separating-funnel station in the same scene.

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

CI verifies the exported APK's package metadata, signature, ABI and OpenXR native payload. A successful export is not a physical headset validation.
