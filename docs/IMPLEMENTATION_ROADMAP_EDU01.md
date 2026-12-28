# RIGOR XR — EDU-01 implementation roadmap
Status: build plan. Target features are not represented as already implemented.

## Baseline audit — 28 Dec 2026
Verified in repository: Godot 4.8 GDScript; nine mission IDs across physics, engineering, chemistry, biophysics, climate, geoscience, hydraulics, astronomy and electrochemistry; bundled CSVs/source notices; deterministic ScienceAdapter and tests; search/filter dashboard; generic experiment HUD; generic lab stage with procedural apparatus; Windows and Android ARM64 OpenXR export workflow; evidence capsule import/export.
Current product interaction remains parameter controls → prediction lock → run → text summary/charts. It is not yet a field investigation or action-level assessment platform.

## Product gaps
1. Mission loop is model/graph-first, not field/investigation-first.
2. Most 3D apparatus is procedural display geometry; spatial interaction is limited.
3. Existing tracks are separate exercises, not connected real-world missions.
4. No complete teacher/facilitator workflow.
5. No action-level assessment rubric or blind transfer challenge.
6. Blind protocol is not yet a complete Evidence Passport.
7. Headset export validation is not physical-device acceptance.
8. Handheld AR is not delivered by the current OpenXR APK.

## Phase 0 — protect baseline
Keep main untouched during redesign. Record current CI run, artifacts, screenshots and commit. Tag baseline before refactor. Run smoke tests/export checks. Preserve scientific datasets and notices.
Acceptance: clean baseline can be restored and current tests still pass.

## Phase 1 — mission runtime contract
Define mission pack schema: stage graph, interaction registry, evidence manifest, deterministic model interface, rubric, transfer task and accessibility/device requirements.
Acceptance: schema validates; one mission loads from content pack without hard-coded AppRoot branch; missing assets fail with useful diagnostics.

## Phase 2 — flagship spatial mission
Build MONSOON CITY as an educational runoff sandbox: compact neighbourhood; inspectable terrain/land-cover/drainage; spatial markers; drag/drop interventions; deterministic cell-based model; visible flow/ponding overlay; baseline vs intervention; budget; pause/replay/reset.
Acceptance: user finishes without manual; each intervention changes inputs and visible output; mass balance is tested; schematic geometry and simplified assumptions are labelled; no flood forecast claim.

## Phase 3 — Evidence Passport and assessment
Record prediction, selected evidence, actions, parameters, outputs, explanation, transfer answer, rubric and scoring rationale.
Acceptance: export/import round-trip preserves mission version, source references and event order; no personal identifiers by default; scores inspectable and overridable.

## Phase 4 — device adapters
Windows mouse/keyboard; OpenXR controller; optional supported hand tracking; seated/standing; passthrough MR only on supported runtime; Android ARCore as separate future integration; iOS ARKit and WebXR later.
Acceptance: desktop and OpenXR share mission state/model output; essential tasks have accessible fallback; physical headset model/runtime/build hash recorded.

## Phase 5 — mission pack proof
Convert one existing mission (battery OCV or diffusion) to new runtime and add one small variant. Reuse existing scientific engine and data.
Acceptance: same runtime and evidence schema; no duplicate science code; provenance visible in-world and passport.

## Two-person split
Person A: scene, interactions, comfort, desktop/OpenXR controls, UX and packaging.
Person B: schema, runoff model and validation, source manifest, rubric, passport and tests.
Integration boundary: immutable mission definition; typed runtime events; deterministic model API; event ledger; UI does not calculate science; geometry does not invent source data.

## Test matrix
| Layer | Test | Pass condition |
|---|---|---|
| Mission schema | Required fields/types | Invalid pack rejected |
| Model | Same-input determinism | Identical outputs |
| Runoff | Water balance | Residual within tolerance |
| Interactions | Place/remove/undo/reset | Exact baseline restoration |
| Evidence ledger | Event ordering/references | Round-trip preserved |
| Rubric | Anchored scoring | Same evidence, same score |
| Desktop | Complete mission | No soft lock |
| OpenXR | Controller selection/manipulation | Critical tasks usable |
| Accessibility | Seated and desktop path | No standing-only critical action |
| Build | Windows/Android export | Artifacts install and launch |
| Device QA | Physical headset | Runtime, tracking, comfort and frame rate recorded |

## Evidence policy
Do not claim Quest-tested or universal XR compatibility without a physical device test. CI export, APK signature checks and desktop screenshots prove build steps—not headset tracking, comfort, thermals or learning outcomes.

## Release checklist
- [ ] Source licences and attribution complete.
- [ ] No third-party asset with unclear redistribution terms.
- [ ] No unlabelled synthetic or schematic content.
- [ ] One flagship mission completes in 3–5 minutes.
- [ ] One intervention visibly changes the environment.
- [ ] Model limitations appear at the moment they matter.
- [ ] Evidence Passport exported and reopened.
- [ ] Transfer challenge completed.
- [ ] Teacher/facilitator can interpret output.
- [ ] Desktop fallback tested.
- [ ] Actual target headset tested and model/runtime documented.
- [ ] Demo recording captured.
- [ ] Official seven-slide template followed.

## External references
Godot XR terminology: https://docs.godotengine.org/en/stable/tutorials/xr/xr_terminology.html
Godot AR passthrough: https://docs.godotengine.org/en/latest/tutorials/xr/ar_passthrough.html
NASA GPM IMERG: https://gpm.nasa.gov/data/imerg
Copernicus Data Space: https://dataspace.copernicus.eu/
OpenStreetMap licence: https://www.openstreetmap.org/copyright
India Meteorological Department: https://mausam.imd.gov.in/
Central Water Commission: https://cwc.gov.in/
ISRO Bhuvan: https://bhuvan.nrsc.gov.in/
