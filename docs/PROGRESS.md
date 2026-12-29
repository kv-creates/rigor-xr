# RIGOR: Afterhours — progress log

**Last updated:** 30 December 2026 (Asia/Kolkata)  
**Main baseline at latest refresh:** `main` @ `6625280c738774f10c7d2c9b56f4000c7742b60f`  
**Active task:** Step 0 — audit, plan and prepare chemistry gate  
**Overall status:** Step 0 documented in this PR; Chemistry wing is not complete.

## Session 0 — baseline and repository audit

### Completed

- [x] Verified repository metadata, default branch, permissions and current main commit.
- [x] Inspected the complete recursive tree: 203 entries (165 files, 38 directories); response was not truncated.
- [x] Enumerated all 15 branch refs and compared each side branch against main.
- [x] Reviewed PR history, open PRs, PR #12's files/description/review threads/CI and PR #13's merge and asset additions.
- [x] Read mainline README, architecture, art bible, scientific models, open-data provenance, QA, build guide and third-party notices.
- [x] Inspected project/export configuration, science-related core code, learning-progress storage, first-person controller, breakable sample and XR session.
- [x] Inspected the EDU-01 research/blueprint/roadmap branch as prior design reference, not as shipped implementation.
- [x] Downloaded and opened all three fixed-camera Stage 1 images from PR #12's GitHub Actions artifact. They are real runtime captures.
- [x] Compared those captures against the supplied reference images and recorded the three largest visible gaps in `docs/PLAN.md`.
- [x] Verified newly merged asset source pages. Corrected the incoming CC0-all-sounds statement: OGsoundFX's Chemistry reaction 3 sound is CC BY 4.0; jasonmchl's CO₂ bubbles and henrikcederblad's gas-leak sound are CC0.
- [x] Added per-file provenance entries for repository artwork, models, textures and audio under `assets/LICENSES.csv`.

### Mainline baseline verified

- Godot project feature version: 4.8; CI pins Godot 4.8.0.
- Current main offers ten student-facing science worlds across the six planned subject wings.
- Desktop rendering is Forward+; mobile fallback is currently Compatibility, not yet the requested Mobile renderer path.
- First-person navigation, physical console controls, pickup/throw, simple breakable sample, OpenXR controller pointing and teleport are present.
- Learning progress is one device-local JSON store keyed by mission, not a per-student teacher-report store.
- Prediction choices can be selected and locked before Experiment; the lab stores the statement. However, the current lab run path passes an empty prediction dictionary into the science adapter, so the prediction is not evaluated against the observed result. The optional three-question Field Check appears after a successful run. A required Explain stage, unseen Transfer stage, wing-power gate and rule-based misconception repair are not implemented.
- No verified local per-learner/per-concept CSV + HTML teacher report was found.
- Chemistry's NIST-based science adapter is reusable; PR #12 contains an isolated empty architectural shell only.
- Existing breakable sample makes simple box shards; full glass break/pour/spill/reset and Jolt use are not verified.

### Branch / PR record

- PR #13 ("Testing/functional validation") merged on 29 December 2026 as `5a579cf`. It adds raw chemistry/glassware models, a rigged arm model, three audio clips and six mission-card images.
- PR #12 ("Reaction Kinetics Stage 1") has since been merged as `ad2b38dda7fa3137031cb7348976baed362d4550`. It added an isolated 5 × 6 × 3 m empty room-shell scene and Blender generator; it is not connected to the live Reaction Kinetics mission.
- PR #12's earlier successful workflow run `52582448752` created a real shell capture artifact, Windows build, Android OpenXR ARM64 debug APK and full app screenshot artifact. The APK is for the older PR revision.
- PR #12 latest inspected run `52584811958`, attempt 1: Godot smoke, Blender shell generation/scene capture, Windows export and full app screenshot capture passed. Android setup failed before export because the runner's Godot 4.8.0 download returned HTTP 403 after a cache miss.
- The Android failed job was re-run. At the last check, attempt 2 was still in progress. Re-check before treating the PR head as green.
- Older visual, gameplay and documentation branch refs remain for history; outcomes were merged through PRs #6 and #8–#11. PR #13 is now in main. Diverged research branches are for selective inspection only; no blind whole-branch merge is planned.

### Local toolchain

| Tool | Local result |
|---|---|
| Godot / Godot 4 | Not installed |
| Matching Godot export templates | Not present |
| Blender | Not installed |
| Git LFS | Not installed |
| GitHub clone/network | DNS resolution for github.com failed |
| APT package index | DNS resolution for deb.debian.org failed |

The hosted GitHub Actions runner is currently the available Godot/Blender validation environment. This does not mean the local environment has those tools installed.

## Visual evidence and comparison

**Artifact:** PR #12 workflow run `52584811958`, artifact `RIGOR-XR-Reaction-Kinetics-Stage-1` (three fixed-camera Godot PNGs).

What is visible: pale wall panels, ceiling grid/recessed panels, terracotta tiled floor, simple architectural shell and fixed camera views.

Largest gaps against the reference:
1. No workbenches, instruments, storage, cabinets, shelving or supported props.
2. No glassware, reagents/liquids, tubing, posters, red drawer units or object-level density.
3. No hands/gloves, target labels, HUD, in-world experiment display, bubbles, particles or sound cues.

These screenshots are evidence of an empty room shell only, not of a finished chemistry lab or the live reaction-kinetics lesson.

## Next actions

1. Check PR #12 workflow attempt 2 and its Android job result/artifacts.
2. Keep PR #12 in draft until the room shell is reviewed as a base and the chemistry work areas are implemented. Do not call the shell a completed mission.
3. Start Chemistry implementation with Blender-authored hero bench + first reaction apparatus, then a live-scene fixed-camera capture and regression tests while preserving the NIST science output.
4. Validate the correct per-file licences before importing the raw assets into the runtime scene. The OGsoundFX clip must carry CC BY 4.0 attribution.
5. Keep Godot/Blender/local export limitations visible until tools can actually be run in a local development environment.

## Resume protocol

At the start of each session, read this file and `docs/PLAN.md`, refresh main/PR/Actions status, and inspect the current working diff. Update this log after each task with commit/PR IDs, tests actually run, screenshots actually inspected and blockers. Never claim success from a queued/running workflow or untested hardware.

## CI regression discovered during audit

- Documentation PR #14 triggered the existing Godot smoke gate. Mainline project import completed, but the test phase failed while parsing `RigorExperimentHUD`.
- The Actions log identifies a duplicate local variable declaration named `title` in `RigorExperimentHUD._build()`, introduced by the merged PR #13 HUD patch.
- The same import log reports that Godot attempted to import the raw source-only `.blend` files under `Assests_audios/` without a configured Blender executable.
- Opened hotfix PR #15 to remove the redundant duplicate heading and add an empty `.gdignore` to the source-only bundle. This is not a test bypass: the project continues to run the same smoke tests, while the Blender sources remain tracked/licensed but are not imported into the runtime PCK.
- PR #15 first run `52589237838`: smoke, Windows and screenshot jobs passed; Android aborted with a native `double free or corruption` while cold-reimporting the existing battery CSV.
- Added explicit `godot --headless --xr-mode off --editor --path . --quit` import before Android export, matching the already successful Windows and screenshot jobs. The dataset was inspected (28,369 bytes, 1,441 rows, two numeric columns) and left unchanged.
- PR #15 second run `52589893758` passed all four jobs. Artifacts: Android `18173723654`, Windows `18173708682`, screenshots `18172619486`. PR #15 was merged to main as squash commit `9c5e1c5ed5d33e796ce0f2dbaf248afcfff4a744`.

## Android export cold-import failure investigation

- PR #15 run `52589237838`: smoke tests, Windows export and full application screenshot capture passed; Android export failed with native `double free or corruption (!prev)` / exit code 134 during Godot's reimport of the existing file `data/experimental/electrochemistry/ocv_relaxation_24h__24h_discharge_li.csv`.
- Inspected that CSV directly: 28,369 bytes, 1,441 numeric rows plus a header, two columns throughout, no non-numeric values. The battery-data README documents 1,441 measurements per trace. The source dataset was not changed.
- The workflow difference was that Windows explicitly ran `godot --headless --xr-mode off --editor --path . --quit` before export, while Android exported immediately after SDK configuration. The screenshot job also uses an explicit editor import and passed.
- Updated PR #15 to run the same explicit headless editor import before Android export. This preserves the data files and adds no test bypass. The new CI result is pending verification.

## Live application captures reviewed

- PR #15 run `52589893758` produced the current desktop screenshot artifact `RIGOR-XR-Desktop-App-Screenshots` (artifact ID `18172619486`). Inspected the dashboard, campus and Reaction Kinetics PNGs plus Bridge Builder.
- The dashboard's world-card presentation is coherent, but still uses the older Spatial Learning Studio identity.
- The campus is a dark, repeated industrial corridor with no story dressing.
- Reaction Kinetics is a dark, minimally dressed room with one schematic reaction apparatus and a few controls; it lacks the bright, furnished reference lab, visible liquid/glassware/tubing, dense but organised props, red drawers, stocked shelves, posters and blue gloves. The upper-left HUD is large and text-heavy.
- The Bridge Builder room shares the same dark empty bay treatment, so Chemistry needs its own fully dressed, distinct room rather than simply more repeated room geometry.
- Three images were copied from the real CI screenshot artifact for this session: `/mnt/data/rigor-mainline-dashboard.png`, `/mnt/data/rigor-mainline-campus.png`, and `/mnt/data/rigor-mainline-reaction-kinetics.png`. The artifact ZIP is `/mnt/data/RIGOR-XR-App-Screenshots.zip`.
- These captures are software-rendered desktop evidence. They do not establish real Forward+ visual fidelity, Android launch, headset comfort or frame rate.

## Hotfix merge and current branch state

- Main is now at `9c5e1c5ed5d33e796ce0f2dbaf248afcfff4a744`, including PR #15.
- PR #14's initial run `52589393505` failed on the pre-hotfix base with the same duplicate-HUD parse error. The documentation branch is being synchronized to the hotfixed mainline before CI is re-run.
- Current open PRs before this documentation refresh: PR #12 (draft empty shell) and PR #14 (Step 0 documentation). PR #15 is merged.
- Synced the Step 0 branch to hotfixed main using merge commit `7997e37789bbe7b078911769088725ca1335c66c`; GitHub compare now reports 13 commits ahead, zero behind, and exactly five intended documentation/README/licence files changed.
- Local Godot, export templates, Blender and Git LFS remain unavailable in this environment due to network/DNS restrictions; hosted CI is the only executed build environment.


## Learning-loop implementation audit clarification

- Inspected `RigorExperimentHUD._prediction_choices()`, `_on_lock_prediction()`, `_on_run_experiment()`, `RigorLabEnvironment._on_prediction_locked()` and `_on_run_requested()`.
- Existing Prediction is a lockable statement and Experiment runs the selected science model. The environment stores the statement but currently invokes `run_experiment(mission_id, parameters, {})`, so it is not used for model feedback or misconception detection.
- Existing Field Check is a separate optional three-question quiz that becomes available after a successful experiment run. It is not equivalent to evidence-backed Explain or a new unseen Transfer case.
- The plan has been updated to preserve the useful existing Prediction/Experiment work and specify only the missing connections and stages.

## PR #12 merge and current branch refresh

- PR #12 merged on 29 December 2026 at 18:56:52 UTC as main commit `ad2b38dda7fa3137031cb7348976baed362d4550`.
- The merged files add the 5 × 6 × 3 m architectural shell, Blender generator, isolated Godot scene, three-camera capture test and build/provenance docs. The PR itself says the shell does not replace the live Reaction Kinetics mission.
- Confirmed `RigorLabEnvironment._build_mission_apparatus()` still creates the existing schematic reaction apparatus for `reaction_landscape`; it does not instantiate `RigorReactionKineticsRoomShell`. The shell remains a standalone preview with no benches, glassware, storage, props or interactions.
- Current main tree after PR #12 and PR #16: 214 entries (172 files, 42 directories), 15 branches total. PR #16 is merged; PR #14 (Step 0 documentation) is the only open PR.
- PR #16 workflow run `52591514682` passed all five jobs: Godot smoke, isolated shell generation/three-camera capture, Windows export, Android OpenXR ARM64 export and whole-project screenshot capture. Artifacts: Windows `18175900317`, Android `18174058201`, shell camera captures `18174057986`, generated shell assets `18173324307`, and application screenshots `18176080056`. PR #16 merged as `6625280c738774f10c7d2c9b56f4000c7742b60f`.
- PR #14 is still based on the older main SHA `9c5e1c5`. It must be synced to `ad2b38d` and PR #16's result incorporated before Step 0 docs are merged.


## Godot 4.8 importer workaround merged

- Upstream issue [Godot #125712](https://github.com/godotengine/godot/issues/125712) records the threaded CSVTranslation heap-corruption race with the same double-free signature and the `editor/import/use_multiple_threads=false` workaround.
- PR #16 set `editor/import/use_multiple_threads=false` and added a smoke-suite assertion. It changes editor asset-import concurrency only; runtime behaviour and science data are untouched.
- PR #16 full run `52591514682` passed all five jobs on the current mainline including the merged PR #12 room shell. PR #16 merged as `6625280c738774f10c7d2c9b56f4000c7742b60f`.
- Fresh downloadable build artifacts from that run: Windows `18175900317`, Android `18174058201`; app screenshot set `18176080056`; shell camera set `18174057986`.
