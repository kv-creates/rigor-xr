# Build guide — Windows and Android OpenXR

## Toolchain

- Godot **4.8.0 Standard** and matching export templates.
- Windows Desktop export preset.
- Android: JDK 17, Android SDK / NDK and the generic Android OpenXR export preset.
- CI currently installs Godot 4.8.0 and uses Ubuntu-hosted runners.

## Run from the editor

1. Clone the repository.
2. Open the repository root in Godot 4.8.0.
3. Allow project resources and global script classes to import.
4. Run `scenes/app_root.tscn`.

## Run project checks

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

## Windows desktop export

The committed `Windows Desktop` preset exports an x86_64 executable and its companion PCK.

1. Install the Godot 4.8.0 export templates.
2. Open **Project → Export** and select **Windows Desktop**.
3. Export to a new directory.
4. Keep `RIGOR-XR.exe` and `RIGOR-XR.pck` together.
5. Run `RIGOR-XR.exe`.

The CI artifact includes a `SHA256SUMS.txt` file for integrity checking.

## Android generic OpenXR export

The committed `Android OpenXR Generic` preset targets ARM64 and produces a debug-signed APK.

1. Install JDK 17 and the Android SDK / NDK versions supported by Godot 4.8.
2. Configure the Android SDK and Java paths in Godot Editor Settings.
3. Install the matching Godot Android export templates.
4. Select **Android OpenXR Generic** in Project → Export.
5. Export the APK and verify its signature/package before distribution.

The CI workflow additionally checks the package ID, ARM64 native library, OpenXR action map and APK signature. The CI artifact includes the APK SHA-256 file.

## Download CI builds

Open [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml), select the latest successful main-branch run, and download:

- `RIGOR-XR-Windows-x86_64`
- `RIGOR-XR-Android-OpenXR-ARM64-debug`
- `RIGOR-XR-Desktop-App-Screenshots`

Actions artifacts expire according to the repository retention policy. These are CI artifacts, not permanent release packages.

## Headset acceptance checklist

- [ ] APK installs and launches on the selected Android OpenXR headset.
- [ ] Head pose and both controller poses track.
- [ ] Controller ray / trigger can operate the learning interface.
- [ ] Teleport and snap turning work and feel comfortable.
- [ ] Text is legible at normal headset resolution.
- [ ] All four learning worlds can be entered and exited.
- [ ] Controls, apparatus responses and understanding checks work in headset mode.
- [ ] Passthrough is shown only when the runtime explicitly reports support.
- [ ] Ten-minute sustained run has no unacceptable thermal or performance issue.
- [ ] Record headset model, runtime version, APK checksum, test date and observed issues.

**Important:** a successful CI export is not a physical headset test. The generic APK is debug-signed and is not a store-ready release. No device-specific performance or comfort claim should be made until the checklist is completed on the target hardware.
