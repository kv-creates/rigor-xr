# Chemistry Wing visual direction

## Built room

The active experience uses Antigravity's authored furnished Chemistry lab GLB, Blender source, PBR maps and original glass/liquid/vapour shaders. The committed model manifest records 45 model types, 114 placed props and 459 exported mesh objects in an 8.8 × 8.8 × 3.2 m room. Mesh-object count is not the same as independently interactive object count.

The room is bright and used rather than horror-themed: cool pale walls, ceiling panels, working benches, steel and blue equipment housings, laboratory glassware and restrained coloured solutions. The key interaction surfaces remain legible from the player camera.

## Runtime hierarchy

- Main scene: scenes/main.tscn.
- Lab: scenes/lab/lab_environment.tscn, using scripts/interaction/chemistry_lab_environment.gd.
- Furnished asset: assets/models/chemistry_lab/rigor_chemistry_lab.glb.
- Editable source and manifest: assets/models/chemistry_lab/.
- Glass, liquid and vapour shader source: shaders/.

## First-person motion and interaction

The desktop controller uses a capsule body, grounded acceleration and braking, low-amplitude camera bob, a brief landing response and a separate soft-follow pivot for the glove hands. Reach animations use short cubic easing and separate left/right timelines so one action cannot cancel the other hand.

Selected bench instruments are live rigid bodies with gravity and room collision. A damped spring holds a prop near the hand while preserving its world collision shape; F drops and G deliberately throws on desktop. Other small interaction targets remain ray-only and do not block the player capsule.

This pass improves weight and physical continuity but does not claim full-body skeletal animation or motion matching. The visible hands remain procedural glove meshes.

## Interface direction

The lab is the dominant view. A compact crosshair and short interaction prompts guide the player; learning content appears when a physical station or the Field Check is used. The field brief and system menu use dark graphite/navy surfaces with restrained teal highlights.

## Gameplay captures

Final screenshots must be generated from the running main scene with tests/capture_full_gameplay.gd. The fixed-view room preview images from the previous shell build have been removed from the release gallery. See README.md for the live gameplay sequence.
