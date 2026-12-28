# RIGOR XR — Product blueprint for EDU-01
Status: target design, not a claim that all components are implemented.

## Identity
RIGOR XR — The World Is Your Lab.
Turn real-world evidence into spatial investigations that make students think, build, test and defend—not just watch.

## The Reality Loop
1. Brief: role, real problem, constraints, learning objective and success criteria.
2. Explore: spatial field site, artefacts, samples, layers and points of interest.
3. Question: learner selects or writes a testable hypothesis.
4. Model: inspect system variables, boundaries and assumptions.
5. Intervene: manipulate spatial objects and parameters.
6. Observe: run a deterministic simulation and/or inspect source measurements.
7. Reason: compare evidence, uncertainty and alternative explanations.
8. Transfer: solve a new context with changed constraints.
9. Defend: submit an Evidence Passport.

No stage should be decorative. Field exploration must feed the model; model outputs must respond to actions; assessment must inspect the evidence/action trail.

## Core USP 1 — Evidence Passport
Portable, replayable investigation record: mission ID/version; objectives; hypothesis/confidence; source evidence IDs and provenance classes; initial conditions and parameter changes; action log; selected measurements and uncertainty; model assumptions; interventions and outcomes; rubric breakdown; transfer response. Export JSON and a human-readable report. No account or personal identifier by default.

## Core USP 2 — Model Break
Learner inspects assumptions, toggles a controlled assumption, predicts where a model may fail, compares simplified and expanded model behaviour where scientifically defensible, and records why results changed. This makes scientific limits an active learning task.

## Flagship mission — MONSOON CITY
Mission: Design a neighbourhood that can absorb the storm.
Goals: read topography/land cover; distinguish rainfall, runoff, infiltration, storage and drainage; identify causal links; compare intervention trade-offs under a budget; interpret assumptions and uncertainty.

### Playable stages
A. Field reconnaissance: navigate a stylised neighbourhood; inspect elevation, drainage, land-cover and rainfall timeline; scan objects for evidence cards; mark likely flow paths.
B. Hypothesis: select a testable claim, confidence and supporting evidence; lock before the run.
C. Intervention build: grab/place permeable pavement, rain garden, retention tank, channel, drain grate and barrier. Each asset has explicit cost/capacity/infiltration parameters.
D. Storm test: select rainfall intensity/duration and blockage; run a deterministic educational runoff model; show spatial flow/ponding overlays, mass balance and assumptions; pause/replay.
E. Trade-off: compare baseline and intervention using cost, retained water, overflow, peak runoff proxy and affected area; explain uncertainty.
F. Transfer: new layout, different slope/land cover and smaller budget; assess principles rather than copied placements.

### Model contract
First prototype may use a transparent cell-based runoff sandbox. For each cell, rainfall volume = rainfall depth × cell area. Infiltration is capped by a declared rate and available water. Route surface water to lower neighbouring cells using a deterministic rule. Drain capacity and blockage are explicit. Track mass balance: initial + rainfall = infiltration + stored + outflow within a defined tolerance. Label output as a simplified educational model.
Do not use an uncalibrated model to claim real flood depths, arrival times or safety forecasts. Future integrations may evaluate HEC-RAS or LISFLOOD-FP only with suitable data, expertise and licensing.

### Candidate data
NASA GPM IMERG: https://gpm.nasa.gov/data/imerg
Copernicus DEM: https://dataspace.copernicus.eu/
OpenStreetMap attribution/licence: https://www.openstreetmap.org/copyright
India Meteorological Department: https://mausam.imd.gov.in/
Central Water Commission: https://cwc.gov.in/
ISRO Bhuvan: https://bhuvan.nrsc.gov.in/
Before bundling, record exact product/version, coverage, date, unit, resolution, licence, processing and limitations. Use labelled schematic data if redistribution terms are unclear.

## Expansion beyond one subject
Earth & City Systems: runoff, urban heat, watershed, seismic design.
Energy & Materials: battery behaviour, solar design, structural response, electrochemistry.
Life & Health Sciences: anatomy, diffusion, ecology, microscopy.
Matter & Reactions: kinetics, molecular assembly, separation.
Space & Planetary Science: exoplanets, orbital mechanics, planetary geology.
Build one flagship mission deeply and one smaller mission pack from existing RIGOR datasets. Do not build dozens of shallow demos.

## Device strategy
Mission logic, science models, assessment and passport are device-independent.
Windows desktop: mouse/keyboard, orbit/first-person camera and screen UI.
VR: OpenXR stereo, controllers and supported hand tracking.
MR headset: passthrough only on supported hardware/runtime and after physical testing.
Handheld AR: Android ARCore is a platform-specific integration; iOS ARKit is separate. Neither is automatically provided by the current Android OpenXR APK.
WebXR is a separate web delivery path, not a drop-in export of the Godot build.
Godot docs explicitly distinguish handheld AR from OpenXR headset support: https://docs.godotengine.org/en/stable/tutorials/xr/xr_terminology.html and https://docs.godotengine.org/en/latest/tutorials/xr/ar_passthrough.html

## Accessibility and comfort
Seated and standing modes; teleport/stationary navigation; smooth locomotion optional; large adjustable UI; captions/transcripts; high contrast; colour-independent cues; one-hand and desktop fallback; pause/exit/reset; no forced camera motion or flashing effects.

## Assessment
Use transparent rubric criteria: hypothesis; experimental design; evidence selection; causal reasoning; uncertainty; transfer; communication. Each criterion uses anchored 0–3 descriptors. Teacher can inspect the event log and override a score with a reason.
AI is optional and subordinate. Never let generative AI invent scientific readings or change model outputs. Deterministic checks govern numeric/physical constraints. Offline core must work without an AI endpoint.

## Architecture
Keep Godot 4.8, GDScript, Windows/Android OpenXR pipeline, ScienceAdapter, source manifests and existing regression tests. Evolve MissionCatalog into a MissionPack registry; MissionDefinition gains stages, interactions, sources, model contracts, rubric and transfer task; LabEnvironment becomes scene host; EvidenceApparatus becomes reusable interaction modules; ExperimentHUD becomes contextual mission UI; charts become optional evidence instruments; CapsuleManager evolves into PassportManager.

Suggested content structure:
content/packs/monsoon_city/{mission.json,rubric.json,sources.json,scenes/,assets/}
scripts/mission/{mission_runtime,stage_controller,interaction_registry,evidence_ledger,transfer_assessor}.gd
scripts/models/runoff_model.gd
scripts/devices/{desktop_input,openxr_input,passthrough_adapter}.gd
scripts/assessment/{rubric_engine,passport_manager}.gd

## Quality gates
Functional: all interactions have feedback/reset; all stages reachable; deterministic replay; passport round-trip.
Scientific: explicit units/assumptions; measurement/model separation; conservation checks; independent validation; no unsupported safety claims.
XR: controller/hand interaction works; no forced camera motion; target-device frame rate measured; physical device QA recorded.
Educational: clear success criteria; observable reasoning; transfer task; teacher-readable output; accessibility alternative.

## Two-person build
Person A: mission scene, spatial interactions, locomotion/comfort, desktop and OpenXR input, visual feedback and packaging.
Person B: mission schema, runoff model/validation, source manifest, rubric, passport and tests.
Integration contract: immutable MissionDefinition; typed MissionRuntime events; deterministic ScienceModel API; EvidenceLedger records actions; UI does not calculate science; scene geometry does not invent source data.

## Non-goals for first release
Full LMS, multiplayer avatar world, general no-code editor, AI tutor as centrepiece, dozens of shallow missions, universal phone AR, or real-world flood/seismic/medical/engineering safety predictions.

## Successful demo
In under five minutes: enter a spatial problem; inspect and manipulate the world; see a measurable consequence; inspect evidence/model provenance; solve a transfer scenario; let a teacher inspect the reasoning record; repeat on desktop and target headset.
