# QA and release boundaries

## Automated validation

The [Validate and build RIGOR XR workflow](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) runs on pushes to main, pull requests targeting main, and manual dispatch.

| Job | What it verifies |
|---|---|
| godot-smoke-tests | Godot 4.8.0 import, headless startup, science/model regression tests, ten-world catalogue, first-person controller, physical controls, Chemistry prediction gate, interaction and assessment logic |
| windows-desktop-export | Windows x86_64 export, executable presence and SHA-256 manifest |
| android-openxr-debug-export | Generic Android ARM64 OpenXR debug export, APK signature, package ID, native library and action-map payload |
| application-screenshot-capture | Software-rendered dashboard, campus and ten first-person mission screenshots, plus three fixed-camera furnished Chemistry room captures |
| reaction-kinetics-stage1-capture | Isolated shell build/capture and furnished-room manifest threshold checks |

A green workflow validates the source revision and export pipeline. It does not replace manual desktop interaction or physical headset acceptance.

## Latest recorded successful baseline

- **Run:** [#251 — 52610166998](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998)
- **Validated head:** 5bbb0707c418f618a57da4ff80c59e4a07761ff3
- **Date:** 30 December 2026 (Asia/Kolkata)
- **Result:** all five jobs completed successfully.
- **Chemistry manifest:** 32 unique model builders, 95 placed props, 193 exported mesh objects; room envelope 12 × 10 × 4 m.

This is the successful baseline before the README, screenshot-capture and repository-cleanup pass. The cleanup branch head must pass its own workflow before being treated as validated. Check the [live branch workflow history](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Achemistry%2Fstage-1-furnished-live-lab) for the newest run.

### Run artifacts from the baseline

| Artifact | Contents |
|---|---|
| [Desktop App Screenshots](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998/artifacts/18180749302) | Dashboard, campus and ten first-person world screenshots |
| [Furnished Chemistry Lab Captures](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998/artifacts/18183350198) | Three fixed-camera room captures |
| [Furnished Chemistry Lab Preview](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998/artifacts/18182697436) | Generated GLB and machine-readable manifest |
| [Windows x86_64 Build](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998/artifacts/18183085935) | Windows executable, PCK and checksum manifest |
| [Android OpenXR ARM64 Debug APK](https://github.com/kv-creates/rigor-xr/actions/runs/52610166998/artifacts/18182561888) | Debug-signed generic OpenXR APK and checksum |

The screenshot pack contains real Godot viewport captures rendered by CI's software renderer. It is not a headset photograph or a performance measurement.

## Reproduce locally

Generate both Chemistry room GLBs before importing the project. See [Build Windows and Android](BUILD_WINDOWS_ANDROID.md) for the Blender commands and export setup.

~~~bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
~~~

## Physical-device acceptance — still open

- [ ] Install and cold-launch the generic APK on the intended headset.
- [ ] Verify head and both controller poses track correctly.
- [ ] Test controller pointing, selection, teleport, snap turn and physical instrument controls.
- [ ] Test specimen pickup, release and throw.
- [ ] Review text legibility, panel reach and interaction comfort.
- [ ] Complete all ten worlds and the Chemistry Field Check in headset mode.
- [ ] Profile frame rate, stability and thermal behaviour during a sustained session.
- [ ] Record headset model, OS/runtime version, APK checksum, test date and findings.

**No physical headset session is claimed.** Android export success confirms the APK was produced and its package contents were checked; it does not certify controller comfort, tracking, thermal performance, frame rate, passthrough or device compatibility.

## Known boundaries

- The Android package is a generic debug build, not a store release.
- No physical headset session or headset-specific performance result is claimed by CI.
- Vendor-specific passthrough integration is not included.
- Educator review and learning progress are device-local; there are no named accounts, class rosters or cloud synchronisation.
- The ten worlds use educational models and schematic apparatus, not calibrated engineering, environmental or chemical digital twins.
