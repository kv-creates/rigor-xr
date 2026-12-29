# Reaction Kinetics — Stage 1 review

**Status:** architectural shell preview captured from the running Godot build. Not the complete chemistry room and not approval to proceed to Stage 2.

## What is in this stage

- A standalone 5 × 6 × 3 m room shell authored by the committed Blender Python generator.
- Godot Y-up dimensions are converted to Blender Z-up before glTF export.
- PBR wall and ceiling materials, bevelled architectural trim, a gridded ceiling, three recessed light fixtures and an original terracotta tile field.
- A standalone Godot scene with floor/wall collision, three fixed cameras, a filmic environment, a bench-area ReflectionProbe and 4× MSAA.
- A capture test that saves three PNGs from the live Godot viewport and rejects black/near-empty frames.

## Fixed camera captures

The capture job writes these runtime images under `artifacts/reaction-kinetics-stage-1/`:

| Camera | Purpose |
|---|---|
| `reaction-shell-cam-a-entry-wide.png` | Room proportions, tiled floor, wall envelope and ceiling grid |
| `reaction-shell-cam-b-hero-bench.png` | Planned hero-bench viewpoint; bench itself is not installed in Stage 1 |
| `reaction-shell-cam-c-opposite-corner.png` | Opposite-side wall, ceiling and circulation view |

The images are captured by `tests/capture_reaction_kinetics_shell.gd` from a temporary, minimal Godot 4.8 project containing only the authored room GLB, scene, room script and capture test. This isolates the room render from unrelated research-data imports. They are not concept art or edited mock-ups.

## Technical verification

- Blender headless successfully generated the GLB from `tools/blender/build_reaction_kinetics_shell.py`.
- Godot 4.8 imported the generated GLB and instantiated the standalone room scene.
- All three fixed-camera captures passed the non-blank image check.
- The existing `tests/run_tests.gd` smoke suite passed on the tested revision; this is evidence that the science adapter and existing project flow remained intact.
- The full dashboard/campus/ten-world screenshot capture job passed.
- Windows x86_64 export passed.
- Generic Android ARM64 OpenXR debug APK export passed. No physical headset was available for runtime validation.
- CI captures use the Compatibility renderer with Mesa llvmpipe because the runner is a software-rendered Linux environment. This is not a measurement of desktop Forward+ performance.
- The Windows desktop export and generic Android ARM64 OpenXR debug APK export both passed on the latest verified revision. This confirms package generation and export validation, not physical headset launch, tracking, frame rate, comfort or thermal behaviour.

## Honest gaps versus the supplied references

1. **The room is deliberately empty.** It has no reaction bench, glassware, instrument cluster, shelving props or in-world experiment display. Those belong to Stage 2 and Stage 3.
2. **The architectural finish is still more stylised and clean than the reference rooms.** Wall panel treatment, trim and tile shading are a base layer, not a finished high-fidelity lab.
3. **Lighting is not final.** The current shell uses ambient and dynamic fill lighting plus a reflection probe. LightmapGI has not been baked, and soft shadow quality has not been approved on a real Forward+ desktop GPU.
4. **No glass/liquid shaders, particles, character hands, sound or physics rebuild are included yet.**
5. **No 1080p/60 FPS result is claimed.** The user's GPU model is not available and CI's software-rendered performance is not a substitute for measurement on the target PC.

## Next stage boundary

Do not proceed automatically. Stage 2 should add only the hero reaction bench, primary instruments and glassware, plus the first glass/liquid shader pass. Keep the science adapter, NIST-derived dataset, mission catalogue, progress storage and existing science results unchanged. Wait for review of this shell before beginning Stage 2.
