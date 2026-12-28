# QA and release boundaries

## Automated GitHub Actions pipeline

The `Validate and build RIGOR XR` workflow runs on pushes to `main`, pull requests targeting `main`, and manual dispatch.

| Job | What it verifies |
|---|---|
| `godot-smoke-tests` | Godot 4.8.0 project import, headless startup, science/model regression checks, four-world catalogue, interaction and assessment logic |
| `windows-desktop-export` | Windows x86_64 export, executable presence and SHA-256 manifest |
| `android-openxr-debug-export` | Generic Android ARM64 OpenXR debug export, APK signature, package ID, native library and action-map payload |
| `application-screenshot-capture` | Software-rendered desktop screenshots of the dashboard, learning hub, directory and four worlds |

The screenshot-publishing workflow copies the successful main-branch screenshot artifact into `docs/screenshots/`. These images are repeatable software-rendered desktop captures, not headset photographs.

## Reproduce locally

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

Windows and Android exports require matching Godot 4.8.0 templates and their respective SDK toolchains.

## Evidence available in the repository

- The [README gallery](../README.md#explore-the-worlds) shows the most recent main-branch software-rendered screenshots.
- [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) contains job logs and downloadable build artifacts.
- Windows packages include executable/PCK checksums.
- Android packages include an APK checksum; CI verifies the debug APK signature and expected OpenXR/ARM64 payload.

## Physical-device tests — not covered by CI

- [ ] Install and cold-launch on the intended headset.
- [ ] Verify head and both controller tracking.
- [ ] Test controller pointing, selection, teleport and snap turn.
- [ ] Review text readability, panel reach and interaction comfort.
- [ ] Complete all four worlds and all understanding checks in headset mode.
- [ ] Verify passthrough only on runtimes that expose the required support.
- [ ] Profile frame rate and thermal behaviour during a sustained session.
- [ ] Record headset model, runtime version, build checksum, test date and findings.

## Known limitations

- The Android package is a generic debug build, not a store release.
- No physical headset session or headset-specific performance result is claimed by CI.
- Passthrough may need a vendor-specific OpenXR extension, plugin and permission.
- The educator view is device-local; there are no named accounts, class rosters or cloud synchronisation.
- The four worlds use educational models and schematic geometry, not calibrated engineering or environmental digital twins.
