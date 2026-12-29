# Antigravity handoff — chemistry lab graphics, lighting, physics & hands

## Status — Ready for PR review (`anti/final`)

- **Branch**: `anti/final` (created from `origin/main` at `abfbae0` after PR #19 merge)
- **Isolated worktree**: `D:\rigor-anti` (kept clean and separate from concurrent Nemotron work in main folder)
- **Owned folders edited**: `assets/models/chemistry_lab/`, `assets/textures/pbr/`, `assets/textures/graphics/`, `shaders/`, `scripts/interaction/`, `scenes/lab/`, `assets/licenses/antigravity.csv`, `docs/handoff/antigravity.md`.
- **`.gitignore`**: added `reference_private/` so private target screenshots are never committed.
- **No GPT, Nemotron, or legacy read-only files modified.**

## Deliverables

1. **High-detail Chemistry Lab GLB** (`assets/models/chemistry_lab/rigor_chemistry_lab.glb`, built by `build_antigravity_lab.py` in Blender 4.3.2):
   - **45 unique beveled/UV-mapped/PBR models** (exceeds ≥30 target)
   - **114 placed grounded props**, **459 exported meshes** (exceeds ≥80 target)
   - Real metric scale: **8.8 × 8.8 × 3.2 m**
   - CC0 PBR maps logged in `assets/licenses/antigravity.csv`: Poly Haven `terracotta_floor_tiles`, ambientCG `Plaster001`, `Metal049A`, `Cardboard002`, `Wood095`.
   - Original generated graphics: IUPAC Periodic Table, Acetaldehyde Kinetics Chalkboard, Caution Poster, Wafting Safety Poster, Shock-Tube Schematic Poster, Acoustic Ceiling Grid, Instrument LCD readout, Field Protocol Clipboard.
2. **Live Godot Shaders** (`shaders/`):
   - `lab_glass.gdshader` — Fresnel rim reflection, thin-wall borosilicate transparency
   - `lab_liquid.gdshader` — Smooth seam-free swirling purple/pink/blue/mint liquid, rising micro-bubbles, emissive reaction glow
   - `lab_vapour.gdshader` — Additive swirling vapour ribbons + particle sparks
3. **Runtime Integration** (`scripts/interaction/chemistry_lab_environment.gd` + `scenes/lab/lab_environment.tscn`):
   - Subclasses `RigorLabEnvironment` to preserve every `AGENTS.md` node path, signal, and `tests/run_tests.gd` assertion.
   - Desktop Forward+ lighting: ACES filmic tonemapping, SSAO, FXAA, orthogonal directional shadows, restrained glow, 3 balanced ceiling fills, purple hero-flask bounce light, `ReflectionProbe`.
   - Mobile/Android preset automatically disables SSAO and reduces particle/glow cost.
   - 3 fixed quality-loop cameras: `CAM_A_EntryWide`, `CAM_B_HeroBench`, `CAM_C_OppositeCorner`.

## Quality Loop Results (Real GPU — NVIDIA GeForce MX110, Vulkan 1.4.312, Forward+)

| Round | Avg FPS (1440×900) | Grab/Pour Trials | Key fixes applied |
|---|---|---|---|
| Round 1 | 14.5 FPS | 20/20 passed | Initial GLB + shaders + lighting; identified overexposure, backwards hero-bench riser, floating shelf props, misaligned shock-tube island |
| Round 2 | 9.5 FPS | 20/20 passed | Fixed hero-bench rotation (+90°) and shelf prop alignment, centered central island bench, raised periodic table, tuned darker PBR albedos & lighting contrast |
| Round 3 | **21.1 FPS** | **20/20 passed** | Rewrote `lab_liquid.gdshader` (smooth seam-free swirl), warmed terracotta floor tint, switched to orthogonal shadow map + FXAA (2.2× FPS gain) |

All 6 required `AGENTS.md` runtime paths verified present:
- `Lab/SpatialLearningStage/AfterhoursFurnishedChemistryRoom`
- `Lab/ExperimentApparatus/ReactionPredictionPad`
- `Lab/ExperimentApparatus/ShockTubeReactionVessel`
- `Lab/ExperimentApparatus/ChemistryPrepBeaker`
- `Lab/ExperimentApparatus/PatchRobotInteraction`
- `Lab/SpatialLearningStage/ChemistryPowerRelay`

## Remaining differences vs target references

- Legacy `ShockTubeReactionVessel` floating `Label3D` text appears mirrored from the entry angle because it is owned by read-only `scripts/lab/lab_environment.gd`.
- Legacy `ChemistryPrepBeaker` sits beside the central island corner (reachable and passes 20/20 grab/pour trials).
- `LightmapGI` static bake and full physical OpenXR headset acceptance remain future passes (no physical headset attached on this machine).
- FPS measured on entry-level laptop GPU (NVIDIA GeForce MX110, 2 GB VRAM) at 1440×900 Forward+: 21.1 avg FPS.
