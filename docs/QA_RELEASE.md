# QA and release boundaries

## Automated validation

The [Validate and build RIGOR XR workflow](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) runs on pushes to **main**, pull requests targeting **main**, and manual dispatch.

| Job | What it verifies |
|---|---|
| **godot-smoke-tests** | Godot 4.8.0 import, headless startup, science/model regression tests, ten-world catalogue, first-person controller, physical controls, Chemistry prediction gate, interaction and assessment logic |
| **windows-desktop-export** | Windows x86_64 export, executable presence and SHA-256 manifest |
| **android-openxr-debug-export** | Generic Android ARM64 OpenXR debug export, APK signature, package ID, native library and action-map payload |
| **application-screenshot-capture** | Dashboard, campus, ten first-person world captures and three fixed-camera furnished Chemistry captures |
| **reaction-kinetics-stage1-capture** | Isolated shell runtime capture and furnished-room manifest threshold checks |
| **publish-visual-evidence** | Main-only job that commits the validated 15-image capture set into docs/screenshots/ |

The gallery publisher runs only for a successful push to **main**, and only after all five validation, export and capture jobs pass. Pull-request runs upload artifacts for review but never write generated files into the target branch. When screenshots change, the publisher dispatches one additional validation run against the generated screenshot commit; that dispatch validates the exact new `main` head but does not run the publisher again.

## Current status

Use the [main-branch workflow history](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Amain) as the source of truth. Open the latest run and confirm its head SHA matches the repository's current main commit. A green run for an older commit is historical evidence, not proof for a newer revision.

Each successful main run retains these downloadable artifacts according to GitHub Actions retention settings:
- Windows x86_64 desktop package and SHA-256 manifest.
- Generic Android ARM64 OpenXR debug APK and checksum.
- Full-resolution desktop screenshot pack.
- Furnished Chemistry room camera pack and generated GLB/manifest preview.

The committed README gallery contains 15 runtime captures: dashboard, campus, ten first-person mission views and three fixed-camera Chemistry room views. Unlike temporary build artifacts, committed screenshots remain available in Git.

## Reproducible checks

Generate both Chemistry room GLBs before importing the project. See [Build Windows and Android](BUILD_WINDOWS_ANDROID.md) for Blender commands and export setup.

~~~bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
~~~

## Physical-device acceptance — still open

- [ ] Launch the exported Windows build and complete a hands-on interaction pass.
- [ ] Install and cold-launch the generic APK on the intended Android/OpenXR headset.
- [ ] Verify head and both controller poses track correctly.
- [ ] Test controller pointing, selection, teleport, snap turn and physical instrument controls.
- [ ] Test specimen pickup, release and throw.
- [ ] Review text legibility, panel reach and interaction comfort.
- [ ] Complete all ten worlds and the Chemistry Field Check in headset mode.
- [ ] Profile frame rate, stability and thermal behaviour during a sustained session.
- [ ] Record headset model, OS/runtime version, APK checksum, test date and findings.

**No physical headset session is claimed.** Android export success confirms that the APK was produced and its package contents were checked; it does not certify controller comfort, tracking, thermal performance, frame rate, passthrough or device compatibility.

## Known boundaries

- The Android package is a generic debug build, not a store-signed or device-certified release.
- Vendor-specific passthrough integration is not included.
- Educator review and learning progress are device-local; there are no named accounts, class rosters or cloud synchronisation.
- The ten worlds use educational models and schematic apparatus, not calibrated engineering, environmental or chemical digital twins.
