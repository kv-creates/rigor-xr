# GPT handoff — RIGOR: Afterhours release

## Final state

The Chemistry-first integration is merged to `main`. Graphics were merged before the audio/Sense Layer integration. The release build is a single first-person Chemistry lab experience; the ten-world campus and unrelated experimental datasets are not shipped in the active tree.

### Merged PRs

| PR | Scope | Status |
|---|---|---|
| #19 | Chemistry-first game entry and Arrhenius science boundary | Merged |
| #20 | Antigravity furnished Chemistry room, GLB, textures, shaders and runtime | Merged |
| #22 | Legacy tag workflow identity and exact baseline pin | Merged |
| #23 | Nemotron audio/Sense Layer integration, full gameplay, tests, cleanup and release docs | Merged |

Repository: https://github.com/kv-creates/rigor-xr  
Main release validation: https://github.com/kv-creates/rigor-xr/actions/runs/52715000858  
Integration merge commit: `d020fe717bc2a60eb634eafdc4e8873f4fffd9a4`  
Screenshot gallery commit (images-only): `f759b4d4de635bfa2c84d279c93099d00127345b`

## CI evidence

The main-push run `52715000858` completed with conclusion **success** on the integration merge commit. All three jobs passed:

- Godot 4.8 import, unit and scene tests.
- Full automated Chemistry playthrough, including prediction, hands-on beaker grab/release, safe waft technique, Arrhenius run, PATCH hint, explanation, 1700 K transfer case, local save, relay restoration, report export, captions, seated mode, pause/resume and restart.
- Windows x86_64 export with EXE/PCK checksum verification.
- Android ARM64 Generic OpenXR debug APK export with APK signature, application ID, ARM64 native library and OpenXR payload checks.

The full-playthrough log recorded:
`{"explanation":5,"hint_provided":1,"hint_requested":1,"prediction":1,"restored":1,"run_completed":1,"run_started":1,"technique":1,"transfer_pass":1}`
and ended with `FULL PLAYTHROUGH: PASS`.

CI captured five real game screenshots at 1440×900 from the running main scene. They were uploaded as artifact `18225452611` and committed to `docs/screenshots/gameplay/` on main:
- `00-field-brief.png`
- `01-prediction-and-bench.png`
- `02-reaction-evidence.png`
- `03-transfer-1700k.png`
- `04-power-restored.png`

No screenshots are generated mockups or Blender renders.

## Release artifacts

Artifacts from the successful main run `52715000858`:

| Package | Artifact ID | Verification |
|---|---:|---|
| Windows x86_64 | `18225863365` | `RIGOR-XR.exe` and matching `.pck`; both SHA-256 checks passed |
| Android ARM64 OpenXR debug APK | `18225148157` | APK signature, package ID `org.rigorxr.lab`, ARM64 Godot library, OpenXR action map and SHA-256 checks passed |
| Live screenshots + logs | `18225452611` | Five 1440×900 PNGs and test/capture logs |

Verified local APK SHA-256:
`52c19292c97e704f127c94eb0091d4af521ffc808298992d63e9b8f22b70ab36`

Android output is a generic debug-signed development APK, not a Play Store / production-signed package. Windows and Android exports are CI-verified builds; CI has not run on a physical end-user PC or headset.

## Product and technical boundaries

- One playable Chemistry Wing mission; no ten-world mission directory or campus launcher in the active product.
- Legacy source and data were archived at tag `legacy-ten-worlds`, which resolves to the exact pre-pivot commit `d0bdcb76395d3c061ccda0cac2a3892deecbd3ba`.
- Cleanup removed 101 obsolete files (about 18.0 MB): dashboard/campus/app launcher, mission-card assets, non-Chemistry experimental datasets, old ten-world screenshots and obsolete room-shell generator resources. The Chemistry NIST reference CSV and its source note remain.
- The furnished Antigravity Chemistry GLB is committed; Blender is not needed for a normal project import or export.
- Nemotron placeholder WAVs were not shipped because their source register marked them as generated placeholders rather than licensed field recordings. Original procedural sound is synthesized at runtime.
- The separate beaker is an illustrative training prop, not a real acetaldehyde sample. Waft/visual vapour/audio/captions/haptics are substitute cues only. No real smell, heat or force is reproduced.
- The Arrhenius fit is restricted to 1250–1650 K. The 1700 K exercise tests recognition of extrapolation limits; it is not a validated model run.
- Learning evidence, preferences and CSV/HTML teacher reports remain local to the device. There is no roster, cloud sync or remote teacher dashboard.

## Remaining manual acceptance

The only remaining acceptance is on the target hardware. No such physical testing has been claimed by CI.

**Windows PC:** extract the package, keep `RIGOR-XR.exe` and `RIGOR-XR.pck` together, run the game, complete the learner flow, test WASD/mouse, E, F, N+mouse, Q, R and Esc, then verify persistence and teacher report files.

**Android headset:** install the debug APK using the headset's approved developer workflow; verify OpenXR session start, head and controller tracking, trigger/grip/teleport/menu button, seated origin, caption/audio settings and haptics; complete the mission and inspect comfort, frame time and thermal behaviour.

See `docs/KNOWN_LIMITS.md`, `docs/USER_GUIDE.md` and `docs/DEMO_SCRIPT.md` for the manual checklists and 3-minute demonstration.
