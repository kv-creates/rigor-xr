# Antigravity handoff — RIGOR XR / The Mystery Bottle (`anti/titration`)

## Status — Ready for PR review

- **Branch**: `anti/titration` (branched from `origin/main` at `985d93e`)
- **Owned folders edited**: `assets/models/chemistry_lab/`, `assets/textures/graphics/`, `scripts/interaction/`, `assets/licenses/antigravity.csv`, `docs/handoff/antigravity.md`.
- **No GPT, Nemotron, or legacy files modified; `reference_private/` and `artifacts/` excluded via `.gitignore`.**

## Implemented on `anti/titration`

1. **Fixed room shell lighting & materials** (`build_antigravity_lab.py` + `chemistry_lab_environment.gd`):
   - Eliminated solid-black ducts and exhaust hood (`Mat_GalvMetal` metallic `0.35`, roughness `0.42` + `ProceduralSkyMaterial` in `WorldEnvironment` so metal reflects soft pale-blue tones).
   - Fixed washed-out ceiling panels and grid (panel emission `1.05`, glow intensity `0.14`, HDR threshold `1.28`).
   - Balanced terracotta floor tone (`Color(1.04, 0.89, 0.80)`, roughness `0.62`) so it is no longer over-saturated red.
2. **Titration apparatus & rigged hands** (`scripts/interaction/titration_visual_enhancer.gd` + `chemistry_lab_environment.gd`):
   - **50 mL Burette**: Class-A `0..50 mL` graduation scale (`burette_graduations.png`) readable at eye level, retort stand & dual-jaw clamp, curved meniscus cap (`BuretteMeniscusCap`) tracking `BuretteLiquid`, PTFE barrel & blue wing `StopcockHandle` with mouse-wheel stepping (`CLOSED` / `FAST FLOW` / `DROPWISE`), and live drop/splash `CPUParticles3D`.
   - **Conical Flask**: True Erlenmeyer silhouette on a white ceramic titration tile, Fresnel borosilicate glass shader, and transient pink swirl fade tracking `TitrationMission`.
   - **Grounded props & decals**: Labelled `AcidWasteBin`, `BaseWasteBin`, `NeutralWasteBin`, `NaOHStockBottle`, `PhenolphthaleinDropper`, `TransferBottle`, `TeacherClipboard`, `PPEPrepCart` under `SafetyGoggles`/`LabGloves`/`BuretteRinse`, `SinkPedestal` under `GlasswareCleaningSink`, un-mirrored `KeypadDisplay`, and noisy blockout `Label3D` billboards hidden.
   - **Rigged gloved hands**: Replaced boxy primitives on `LeftReachHand` / `RightReachHand` with sculpted nitrile-blue palms, wrist cuffs, and tapered capsule fingers/thumbs while keeping `GripGlove` & `GloveFingerRig_XX` names intact.

## Quality loop & tests (Real GPU: NVIDIA GeForce MX110, Vulkan 1.4.312, Forward+)

| Round | Avg FPS (1440×900) | Grab/Swirl Trials | Key fixes |
|---|---|---|---|
| Round 1 | 22.2 FPS | 20/20 passed | Fixed ducts/hood/ceiling/floor; caught `CylinderMesh.open_ended` error |
| Round 2 | 21.2 FPS | 20/20 passed | Fixed `cap_top`/`cap_bottom`, grounded waste bins, added meniscus & drops |
| Round 3 | **22.7 FPS** | **20/20 passed** | Flipped flask to Erlenmeyer cone, hid legacy blockout ticks & key labels, fixed `KeypadDisplay` facing, added `PPEPrepCart` & `SinkPedestal` |

- `tests/run_tests.gd`: **PASS**
- `tests/run_full_playthrough.gd`: **PASS**

## Handoff request for ChatGPT (`scripts/ui/`, `scripts/lab/titration/`)

- **HUD & caption bar size**: As shown in `CAM_A_EntryWide.png`, the top-left `ChemistryTitrationHUD` panel and bottom caption bar are still large translucent boxes across the screen. Please shrink them to compact corner text (like the target reference HUD) in `scripts/ui/` / `scripts/lab/titration/titration_hud.gd` so the 3D lab stays unobstructed.
- **Stopcock**: `StopcockHandle` now responds to mouse wheel when aimed at it; wrist-twist in OpenXR can also route to `TitrationMission.interact_with(stopcock)`.
