# RIGOR: Afterhours — delivery plan

**Audit date:** 30 December 2026 (Asia/Kolkata)  
**Main baseline:** `main` @ `6625280c738774f10c7d2c9b56f4000c7742b60f`  
**Current status:** Step 0 audit is merged. Step 1 Chemistry source, live integration and automated Windows/Android export all pass on draft PR #17 (workflow run `52608989664`). The wing is not yet accepted as fully device-ready: exported-Windows hands-on QA and a real OpenXR headset session remain open.

## Product direction

RIGOR: Afterhours is an original, school-appropriate mystery set in a science institute that has gone dark. Each wing is restored only after the learner demonstrates understanding. The atmosphere can use broad toy-factory mystery cues—oversized practical machinery, old signage, unusual original mascots, environmental storytelling and warm/cool work lights—but characters, designs, writing, sounds and assets must be original or properly licensed. No chase-monster loop and no copied game IP.

The visual target is a bright, dense, believable working laboratory: pale walls, tiled floors, blue instruments, red drawer units, cabinets and stocked shelves, glassware with visible liquid, connected tubing, ceiling ducts/lights, posters and organised work zones. The images supplied in the conversation are visual references only; they are not repository assets and must not be committed.

## Product contract

- **Targets:** Windows desktop and Android OpenXR ARM64.
- **Rendering:** Forward+ on desktop; Godot Mobile renderer and a reduced quality preset on Android XR. Use baked static lighting where reproducible, cheaper glass on Android, and fewer/shorter particles.
- **Offline core:** no mandatory account, remote API or network dependency for learning.
- **Scientific integrity:** keep source files, source dates, units, calculations, model boundaries and regression tests intact. Never relabel a model result as a measurement.
- **Originality and licensing:** every visual/audio asset must be original or individually checked and entered in `assets/LICENSES.csv`. CC-BY assets require attribution. No unclear or non-commercial assets.
- **Performance goals:** 60 FPS at 1080p on PC and 72 FPS on headset are targets only. Both remain **unmeasured** until measured on representative physical hardware.

## Six wings / ten experiments

| Wing | Experiments | Scientific basis already present in the project |
|---|---|---|
| Chemistry | Reaction Kinetics | NIST Bentz/Striebel source-bounded Arrhenius fit; 17 NIST table values are calculated from that fit, not raw detector readings |
| Mechanics and Structures | Bridge Builder; The Moving Swing | Ideal elastic beam response and finite-amplitude pendulum model |
| Particles and Life | Particle Playground | Fick diffusion model and sourced Alexa 647 reference coefficients |
| Earth and Climate | City Under Rain; The CO₂ Record; Earthquake Atlas | Educational water-balance model, NOAA observation snapshots and USGS-ComCat-derived historical catalogue |
| Flow and Energy | OpenFlume Flow; Battery Recovery | Measured OpenFlume PIV profiles and measured battery OCV relaxation traces |
| Space | Exoplanet Archive | Fixed NASA Exoplanet Archive PSCompPars snapshot and its composite-parameter cautions |

Main currently exposes ten selectable worlds. The six-wing structure should organise them without duplicating or silently changing their calculations.

## Step 0 — verified baseline

### Present on current main

- Godot 4.8 GDScript project and a scene-driven application entry point.
- Ten science worlds, local calculations and bundled source datasets.
- Walkable campus/world directory and first-person desktop controller.
- OpenXR session setup, controller ray UI interaction and teleport controller.
- Physical instrument controls, a generic experiment HUD, optional three-question Field Check and local learning-progress JSON.
- Pickup/throw interaction and a simple breakable-sample prototype.
- GitHub Actions jobs for Godot smoke tests, Windows x86_64 export, generic Android ARM64 OpenXR debug APK export and software-rendered desktop screenshots.
- Architecture, art bible, scientific model, data provenance, build, player and QA documentation.
- Merged PR #13 added chemistry-related Blender files, textures, a rigged arm file, three sound files and additional dashboard artwork. They are source assets, not yet assembled into the playable chemistry room.

### Gaps against Afterhours

| Area | Verified baseline | Required change |
|---|---|---|
| Story/game shell | Neutral learning hub; ten independent rooms | Afterhours title, powered institute/wings, original guide/repair character, save/continue, pause and settings |
| Chemistry room | Generic procedural live lab; merged PR #12 adds a separate empty shell scene, but it is not instantiated by the live Reaction Kinetics mission | Complete furnished room with connected hero apparatus and an approximately five-minute mission |
| Learning loop | Prediction choices can be locked, then the player can run the model; an optional three-question Field Check appears after a successful run. The lab stores the prediction, but the current run path does not pass it into the science adapter for grading. | Connect prediction to recorded evidence; add a required Explain stage, unseen Transfer condition and evidence-based wing power gate |
| Misconception support | No rule-based repair robot found | Offline misconception rules, targeted hint, then a fresh attempt |
| Prop/material quality | Many procedural runtime objects; newly merged source models are not yet assembled into a finished room | At least 25 distinct models and 60 deliberately supported placements; proper PBR, glass, liquid, tubing, detail and sound |
| Physics | Pickup/throw plus a simple breakable sample | Stable grab/place/pour/throw, snap points, break/reset and spill/debris cleanup; validate Jolt |
| Hands | Animated first-person reach hands and controller interaction | Rigged blue gloves for desktop and XR; do not claim tracked hand IK without implementation/testing |
| Teacher evidence | One device-local progress file keyed by mission ID | Local learner profiles; per-concept predictions, attempts, misconception, transfer and time; CSV + HTML report |
| Field trip | City Under Rain is a schematic catchment exercise | Walkable/tabletop city where rainfall, earthquake and CO₂ evidence is inspectable in context |
| Accessibility | XR teleport exists | Captions, seated mode, snap turn, comfort vignette and colour-independent cues |
| Rendering | Desktop Forward+; mobile fallback currently Compatibility | Move/validate Android XR on Mobile renderer and profile quality tiers on real devices |

The inspected HUD already provides Prediction choice/lock and a Run Experiment action. The lab stores the locked statement, but `_on_run_requested()` currently calls the science adapter with an empty prediction dictionary; there is no prediction-vs-evidence evaluation. The three-question Field Check is optional and appears after a successful run; it is not the required Explain and blind Transfer stage. The inspected progress store is a single user-local JSON record set keyed by mission, not the requested teacher-report system. The inspected breakable sample creates simple rigid-body box fragments; it is not a complete glass/pour/spill/reset system. No Jolt configuration was identified in main's project configuration. Current mobile renderer setting is `gl_compatibility`, not the requested `mobile`.

## Repository, branch and PR audit

Current main tree: **214 entries** (172 files and 42 directories), with no truncated tree response. Fifteen branches were discovered (main plus fourteen side branches). The following ahead/behind counts compare side-branch refs against main at `6625280`; they are graph distances, not recommendations to merge.

| Branch | Ahead / behind main | Disposition |
|---|---:|---|
`build/experiential-rework` | 22 / 61 | Diverged; inspect specific science/test changes only |
`build/merge-main-into-redesign` | 0 / 62 | Behind only; no unique diff |
`docs/afterhours-step0-audit` | synced / 0 behind | This audit PR branch; exactly five intended documentation/licence/README paths differ |
`docs/release-polish` | 1 / 59 | Stale; docs outcome already merged through PR #6 |
`fix/restore-mainline-smoke-after-assets` | 3 / 29 | Stale branch for merged PR #15 hotfix |
`fix/stabilize-godot-csv-import` | 2 / 1 | PR #16's fix is merged; stale branch ref |
`gameplay/first-person-lab-interaction` | 74 / 49 | Stale ref; gameplay outcome was merged through PR #11 |
`reaction-kinetics/stage-1-room-shell` | 0 / 11 | PR #12 is merged; branch behind main, shell preview only |
`rebuild/spatial-learning-studio` | 13 / 60 | Diverged; inspect selectively, no whole-branch merge |
`redesign/edu01-experiential-platform` | 7 / 83 | Research/blueprint/Monsoon City specification only; not current implementation |
`testing/functional-validation` | 0 / 30 | PR #13 was merged; stale branch |
`visual/gritty-city-facade-pass` | 4 / 51 | Stale ref; visual outcome represented by PR #10 |
`visual/immersive-atrium-and-lab-pass` | 8 / 53 | Stale ref; visual outcome represented by PR #9 |
`visual/spatial-cinema-overhaul` | 3 / 56 | Stale ref; visual outcome represented by PR #8 |

PR #13 ("Testing/functional validation") merged on 29 December 2026 as commit `5a579cf`. It adds a bundled chemistry set, glassware, an arm rig, three audio clips and six mission images. The incoming `Assests_audios/ASSET_LICENSES.md` incorrectly grouped all three sounds as CC0. The chemistry-reaction clip by OGsoundFX is CC BY 4.0, not CC0; this audit corrects that entry and adds per-file provenance in `assets/LICENSES.csv`.

PR #12 (shell), #13 (asset bundle), #15 (import/HUD hotfix) and #16 (Godot CSV import workaround) are merged. PR #14 is the only currently open PR. The merged PR #12 shell is a useful architecture base, not a completed chemistry room.

### PR #12 merged shell evidence and current status

- Earlier workflow run [52582448752](https://github.com/kv-creates/rigor-xr/actions/runs/52582448752) passed and produced the standalone room captures/assets, Windows build, Android ARM64 debug APK and full application screenshot artifact. Its APK belongs to the earlier PR revision, not the current head.
- PR #12 run [52582448752](https://github.com/kv-creates/rigor-xr/actions/runs/52582448752) passed its isolated shell capture, smoke suite, Windows export, Android ARM64 debug APK export and app screenshot capture. Run [52584811958](https://github.com/kv-creates/rigor-xr/actions/runs/52584811958) had a transient Godot setup HTTP 403 on its first Android attempt; its retry remained stalled at Blender setup. The merged-shell build was subsequently revalidated end-to-end in PR #16 run `52591514682`.
- PR #15 run [52589893758](https://github.com/kv-creates/rigor-xr/actions/runs/52589893758) passed smoke tests, Windows export, Android export and app screenshot capture. It removed the duplicate HUD title, added .gdignore for source-only Blender files and made Android export explicitly import the project before packaging. It merged as `9c5e1c5`.
- After PR #12 merged, the PR #16 validation run [52591514682](https://github.com/kv-creates/rigor-xr/actions/runs/52591514682) passed all five jobs: Godot smoke, isolated shell generation/three-camera capture, Windows export, Android OpenXR ARM64 export and full application screenshot capture. It produced fresh Windows artifact `18175900317`, Android artifact `18174058201`, Stage 1 captures `18174057986` / GLB `18173324307`, and desktop screenshots `18176080056`. PR #16 was squash-merged to main as `6625280`.

### Inspection of the three fixed-camera PR #12 screenshots

The screenshots are real Godot viewport captures from the isolated Stage 1 scene, not concept art. Compared with the supplied references, the three biggest gaps are:

1. **No laboratory work areas:** no bench, hero apparatus, cabinets, shelving, chair, sink, instrument or reagent storage. The room reads as an empty architectural shell.
2. **No object-level richness:** no glassware, coloured liquid, tubing, posters, wall equipment, red drawer units or organised prop clusters.
3. **No learning/interaction layer:** no in-world scientific display, target labels, compact HUD, hand/glove, liquid effects, bubbles, particles or sound.

The merged shell supplies a 5 × 6 × 3 m room envelope, tiled floor, pale wall panels, ceiling grid, recessed lights, collision and three fixed cameras. `scenes/lab/reaction_kinetics_room_shell.tscn` is an isolated preview and is not wired into `RigorLabEnvironment._build_mission_apparatus()` or the live `reaction_landscape` mission. The GLB is generated by Blender in CI from the committed Python script rather than stored as a runtime binary in the repository. It is a useful architecture starting point, not a completed chemistry environment.

## Strict implementation order

### Step 1 — Chemistry wing first and complete

Target approximately five minutes from entering the dark room to restoring power. The full learning loop must be playable without external instructions.

- Use the PR #12 shell as a starting point, but furnish and improve it before connecting it to the live Reaction Kinetics mission.
- Place at least **60 props from at least 25 unique models**. The latest CI-generated manifest verifies 32 models / 95 placements, including one original PATCH repair robot. Every model must be authored or licence-verified, with believable dimensions, bevels, UVs, PBR materials, collision and plausible support/contact.
- Create deliberate zones: workbench, hotplate/stirrer, analytical balance, reaction vessel, glassware, reagent storage, shelves/cabinets, retort stands, connected tubing, in-world display, safety equipment and circulation space.
- Glass must remain readable against light and dark backgrounds. A separate illustrative sample-preparation beaker now has a fill level, bubbles, tilt-responsive horizontal free surface, visible pour stream, draining and procedural pour audio. The preserved NIST shock-tube model drives tracer scale/colour and a small reaction indicator. Visual colour/effects are cues, not extra experimental measurements. Final visual QA is still pending.
- Preserve the NIST-derived model, source values, units and evidence boundaries.
- Capture CAM A/B/C from the running Godot scene, inspect the images, log the three largest visual gaps and iterate before calling the gate complete. The first fully integrated room/camera run passed all five CI jobs before later interaction and power-state changes; those later changes require a new complete green run and fresh capture review.

### Step 2 — Interaction and physics

- Validate Jolt as a supported 3D physics backend on both target renderers before adopting it.
- Implement stable grab, drop, place, pour and throw; snap points; resettable breakage; glass shards/spill cleanup; and regression tests for floor/bench tunnelling.
- Add rigged original blue gloves for desktop and XR controller interaction. Tracked hand input is separate and remains unclaimed until implemented/tested.
- Test all interactions on replay/reset paths. Do not weaken assertions to make a test pass.

### Step 3 — Game shell

- Add title screen, hub, six wing doors/power states, save/continue, pause, settings and a compact contextual HUD.
- Preserve immediate access to the active experiment; keep the hero apparatus visible.
- Keep narrative school-appropriate and atmospheric; do not add chase or borrowed-IP mechanics.

### Step 4 — Teacher report and field trip

- Store local events per learner profile and concept: prediction, attempt count, misconception rule, experiment settings, evidence/explanation, transfer result and elapsed time.
- Export locally to CSV and readable HTML with schema/version, event timestamps and clear labels. No account or network is required.
- Build one walkable or tabletop city field trip; rainfall, earthquake and CO₂ evidence must be inspectable in place and labelled with its source/date.

### Step 5 — Reusable room kit and remaining five wings

Turn the chemistry room into modular room, bench, shelf, glassware, instrument, lighting and interaction components. Then implement, test and keep playable each wing in sequence:

1. Mechanics and Structures — Bridge Builder; The Moving Swing.
2. Particles and Life — Particle Playground.
3. Earth and Climate — City Under Rain; The CO₂ Record; Earthquake Atlas.
4. Flow and Energy — OpenFlume Flow; Battery Recovery.
5. Space — Exoplanet Archive.

Every experiment gets distinct hero apparatus and the full loop. If time or stability prevents a complete wing, it stays visibly locked rather than being presented as a shallow playable room.

## Asset and licence policy

- Prefer individually checked CC0 assets from Poly Haven, ambientCG, Kenney and Quaternius, plus CC0 audio from Freesound. CC-BY assets are allowed only with attribution. Verify each actual source page; do not assume every item in a pack shares one licence.
- Custom models are authored by committed Blender Python scripts and exported as glTF 2.0 / GLB with realistic dimensions, bevels, UVs, PBR materials and simple collision.
- Every bundled visual/audio file must appear in `assets/LICENSES.csv` with local path, source URL, creator, exact licence and verification note. Existing dataset terms remain documented in `data/experimental/*/README.md`, `docs/OPEN_DATA_SOURCES.md` and `THIRD_PARTY_NOTICES.md`.
- No ripped game assets, unclear “free download” reposts, non-commercial assets or unverified files. Do not commit the supplied reference screenshots.
- Use Git LFS only if Actions can fetch LFS objects reliably; keep a normal clone viable and avoid importing caches/generated outputs into source control.

## QA and release gates

For every task: implement the smallest coherent unit; run headless import and tests; run the relevant export; capture fixed cameras from the running game; open and inspect the images; compare against the references; record the three largest gaps; fix them; and capture again. Commit focused changes, use one PR per build step and merge only when its required CI checks pass.

Automated coverage must include:
- Existing science/data regressions and model-to-visual mapping checks.
- Prediction/experiment/explain/transfer state transitions and misconception-rule tests.
- Grab/place/pour/throw/reset and collision stability tests.
- Chemistry model/placement count, uniqueness and support checks.
- Teacher CSV/HTML correctness and round-trip tests.
- Field-trip source/provenance tests.
- Windows/APK package checksums and real application screenshot capture.

Use LightmapGI when the bake is reproducible in CI. If baking cannot be done, document the actual blocker and measured fallback. Software-rendered CI is not a substitute for desktop Forward+ or headset hardware measurements. APK export is packaging evidence, not headset launch, comfort, tracking, thermal or frame-rate validation.

## Definition of done

- A new player completes the chemistry wing without help.
- Grab, pour, break and reset work without objects falling through surfaces.
- Teacher reports contain correct per-learner/per-concept data and export to CSV + HTML.
- One field trip exposes rainfall, earthquake and CO₂ evidence in place.
- Merged build-step PRs produce downloadable Windows and Android artifacts.
- README, per-asset licences, a three-minute demo script and known-limits list match the tested build.
- Every platform claim has evidence; anything not tested on real hardware remains marked unmeasured.

## Current mainline runtime screenshot assessment

**Capture source:** GitHub Actions workflow run [52589893758](https://github.com/kv-creates/rigor-xr/actions/runs/52589893758), application-screenshot-capture job, artifact `RIGOR-XR-Desktop-App-Screenshots`. Captures are generated by running the Godot project with the CI software renderer; they are not mock-ups. They are desktop software-rendering evidence only, not a headset capture or a performance measurement.

- The dashboard already has a clear world-card layout, local indicator and useful experiment entry points. Its content still presents the older “Spatial Learning Studio” identity rather than Afterhours.
- The campus is a dark, long industrial corridor with repeated empty portals; it has no story dressing, living institution activity or readable wing-power narrative.
- The live Reaction Kinetics scene has one central schematic reaction tube/particle cluster and a few simple controls. The surrounding bay has large empty surfaces, a dim flat wall/ceiling structure, no realistic chemistry bench, no organised shelves or storage, no glassware set, no visible liquid volume, no connected apparatus or safety dressing.
- The live experiment HUD consumes a large rectangular area in the upper-left and uses dense, small instructional text. The visible first-person arms are pale low-detail forearms/hands, not the target rigged blue lab gloves.
- The Bridge Builder screenshot uses the same dark, sparsely dressed room architecture and a single centred mechanical rig.

### Three biggest current runtime visual gaps

1. **Room construction and lighting:** replace the dark bare bay with the bright pale-walled chemistry lab, tiled floor, clean worktops, red drawer bases, storage cabinets, stocked shelves, ceiling ducts and rectangular light panels.
2. **Hero apparatus and prop density:** construct a readable workbench with the reaction vessel, balance/hotplate, beakers/flasks, bottle set, stands, tubing, reagent holders, labelled storage and wall posters. The project needs the full 25-model/60-placement acceptance gate rather than a single abstract particle display.
3. **Hands and teaching UI:** add the original rigged blue gloves; redesign the HUD as a compact spatial/corner overlay and make the learning loop progress through physical prediction, experiment, evidence explanation and blind transfer.

The latest inspected runtime images are the dashboard, campus and Reaction Kinetics captures from PR #16 run `52591514682`, artifact `18176080056`. Use the three-camera PR #12 shell screenshots from the same run, artifact `18174057986`, separately to validate room geometry. Never compare a headset target against CI software-renderer output as though they were equivalent.

