# Build guide — Windows and Android OpenXR

This guide covers importing the project, running its local checks and exporting both supported targets from the Godot editor or command line.

## Toolchain

| Component | Requirement |
|---|---|
| Engine | Godot **4.8.0 Standard** |
| Export templates | Matching Godot 4.8.0 templates |
| Desktop target | Windows x86_64 |
| Android Java | JDK 17 |
| Android SDK | SDK platform 36 and platform tools |
| Android build tools | 36.1.0 |
| Android NDK | 29.0.14206865 |
| XR target | Generic Android ARM64 OpenXR runtime |
| Chemistry room asset authoring | Blender **4.x** (headless, for the shell and furnished Chemistry lab) |

Install the Android components supported by your Godot 4.8 installation. Set the Java SDK and Android SDK paths in **Editor → Editor Settings → Export → Android** before exporting.

## Open and run the project

1. Clone the repository:

   ```bash
   git clone https://github.com/kv-creates/rigor-xr.git
   cd rigor-xr
   ```

2. Generate both authored Chemistry room assets before the first Godot import:

   ~~~bash
   mkdir -p assets/models/reaction_kinetics
   blender --background --factory-startup --python-use-system-env --python-exit-code 1 \
     --python tools/blender/build_reaction_kinetics_shell.py -- \
     --output assets/models/reaction_kinetics/reaction_room_shell.glb
   blender --background --factory-startup --python-use-system-env --python-exit-code 1 \
     --python tools/blender/build_reaction_kinetics_lab.py -- \
     --output assets/models/reaction_kinetics/reaction_kinetics_lab.glb \
     --manifest assets/models/reaction_kinetics/reaction_kinetics_lab_manifest.json
   ~~~

   The shell GLB supplies the base room scene; the furnished GLB is loaded by the live Chemistry mission. Both are generated build assets, not hand-edited files. The committed Blender Python scripts are the editable source of truth.
3. Open the project root in Godot 4.8.0.
4. Allow the first import to finish. Do not launch the main scene before asset import and global script-class registration complete.
5. Run `scenes/app_root.tscn` from the editor.

The application opens in the learning hub. Select a world from the directory or enter a marked portal.

## Run the local checks

Use a desktop/headless execution mode so the automated suite does not require an OpenXR headset:

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

The suite covers the ten-world catalogue, scenario definitions, science-adapter execution, first-person player/camera setup, physical console interactions, physics props, learning flow and room navigation.

## Export a Windows build

Install the matching Godot export templates. The committed **Windows Desktop** preset targets 64-bit Windows.

### Command line

```bash
mkdir -p dist/windows
godot --headless --path . --export-release "Windows Desktop" "dist/windows/RIGOR-XR.exe"
```

The output directory must retain both files:

- `RIGOR-XR.exe` — application executable.
- `RIGOR-XR.pck` — game data package loaded by the executable.

Distribute the pair together. Do not move or rename the PCK independently of the executable.

### Godot editor

Open **Project → Export**, select **Windows Desktop**, choose an output path and export the release build.

## Export an Android OpenXR build

The **Android OpenXR Generic** preset targets ARM64 and produces a debug-signed APK for development and headset evaluation.

1. Install JDK 17, Android SDK platform tools, the Android SDK platform and NDK versions compatible with the Godot export template.
2. In Godot Editor Settings, configure the Java SDK and Android SDK locations.
3. Install the matching Godot 4.8.0 export templates.
4. Confirm that the selected export preset is **Android OpenXR Generic**.

### Command line

```bash
mkdir -p dist/android
godot --headless --path . --export-debug "Android OpenXR Generic" "dist/android/RIGOR-XR.apk"
```

### Install on a connected device

Enable developer options and USB debugging on the Android headset, connect it, confirm that `adb devices` lists it, and install:

```bash
adb install -r dist/android/RIGOR-XR.apk
```

The APK uses the package identifier `org.rigorxr.lab`. It is a generic development package, not a store-ready release. For public distribution, use an appropriate production signing process and validate the target device/runtime.

## Headset acceptance checklist

Complete these checks on the actual headset and runtime intended for use:

- [ ] APK installs and launches successfully.
- [ ] Head pose and both controller poses track correctly.
- [ ] Controller rays can select the directory, physical controls and interactable props.
- [ ] Teleport targeting and movement are comfortable and reliable.
- [ ] Text, labels and consequence panels are legible at the device's normal render resolution.
- [ ] All ten science worlds can be entered, operated and exited.
- [ ] Instrument changes update the science model after a run.
- [ ] Grabbing, releasing and throwing physics props behave as expected.
- [ ] Optional Field Check and local progress work in headset mode.
- [ ] A sustained session has no unacceptable frame-time, thermal or stability issues.

Record the headset model, OS/runtime version, build checksum, test date and any observed issues.

**Export validation is not the same as physical device validation.** A successful Android package build confirms that the APK was produced; it does not certify headset comfort, tracking, thermal performance, frame rate, passthrough or controller ergonomics. The generic package does not include a vendor-specific passthrough implementation.

## Related documentation

- [Player Quick Start](USER_GUIDE.md)
- [System Architecture](ARCHITECTURE.md)
- [Scientific Models](SCIENTIFIC_MODELS.md)
- [Open Data Sources](OPEN_DATA_SOURCES.md)
