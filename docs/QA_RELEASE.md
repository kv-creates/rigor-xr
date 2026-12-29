# QA and release boundaries

## Automated GitHub Actions pipeline

The `Validate and build RIGOR XR` workflow runs on pushes to `main`, pull requests targeting `main`, and manual dispatch.

| Job | What it verifies |
|---|---|
| `godot-smoke-tests` | Godot 4.8.0 project import, headless startup, science/model regression checks, ten-world catalogue, first-person controller and physical instrument-console logic, interaction and assessment logic |
| `windows-desktop-export` | Windows x86_64 export, executable presence and SHA-256 manifest |
| `android-openxr-debug-export` | Generic Android ARM64 OpenXR debug export, APK signature, package ID, native library and action-map payload |
| `application-screenshot-capture` | Software-rendered desktop screenshots of the dashboard, learning hub, directory and ten worlds |

The screenshot job uploads a repeatable software-rendered screenshot artifact for each successful run. These images are desktop captures, not headset photographs; the workflow does not claim physical-headset evidence.

## Reproduce locally

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

Windows and Android exports require matching Godot 4.8.0 templates and their respective SDK toolchains.

## Evidence available in the repository

- The [README world-art gallery](../README.md#ten-playable-science-rooms) uses original world illustrations. Fresh gameplay captures are available from the screenshot artifact of a successful Actions run.
- [GitHub Actions](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml) contains job logs and downloadable build artifacts.
- Windows packages include executable/PCK checksums.
- Android packages include an APK checksum; CI verifies the debug APK signature and expected OpenXR/ARM64 payload.

## Physical-device tests — not covered by CI

- [ ] Install and cold-launch on the intended headset.
- [ ] Verify head and both controller tracking.
- [ ] Test controller pointing, selection, teleport, snap turn, specimen pickup and throwing.
- [ ] Review text readability, panel reach and interaction comfort.
- [ ] Complete all ten worlds, use the physical lab controls and complete the understanding checks in headset mode.
- [ ] Verify passthrough only on runtimes that expose the required support.
- [ ] Profile frame rate and thermal behaviour during a sustained session.
- [ ] Record headset model, runtime version, build checksum, test date and findings.

## Known limitations

- The Android package is a generic debug build, not a store release.
- No physical headset session or headset-specific performance result is claimed by CI.
- Passthrough may need a vendor-specific OpenXR extension, plugin and permission.
- The educator view is device-local; there are no named accounts, class rosters or cloud synchronisation.
- The ten worlds use educational models and schematic apparatus, not calibrated engineering or environmental digital twins.
- CI can validate the desktop player and physics object logic, but does not prove real controller comfort, tracked hand poses or headset interaction quality.

## Latest Afterhours Chemistry validation

- **Date:** 30 December 2026
- **Pull request:** [#17 — Chemistry Stage 1](https://github.com/kv-creates/rigor-xr/pull/17)
- **Validated source commit:** `f7209daa4c22969e77bcc72ac43a3308b3be1506`
- **Actions run:** [`52608989664`](https://github.com/kv-creates/rigor-xr/actions/runs/52608989664) — all five jobs passed.
- **Furnished-room manifest:** 32 unique model builders, 95 placed props, 193 mesh objects, room envelope 12 × 10 × 4 m.
- **Artifacts:** live Chemistry fixed-camera captures `18182136424`; application screenshots `18180878601`; Windows x86_64 package `18182003458`; Android OpenXR ARM64 debug APK `18180464557`; furnished GLB and manifest preview `18182910182`.
- The live mission screenshot shows the side-on acetaldehyde shock tube with PATCH moved to the right of the apparatus. The latest application screenshot pack includes dashboard, campus and all ten mission scenes.
- This is automated CI/build evidence only. Do not claim a physical Android headset session, controller comfort, tracked-hand interaction, headset performance or thermal testing until the checklist above is completed.

