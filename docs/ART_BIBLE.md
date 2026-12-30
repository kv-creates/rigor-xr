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

## Interface direction

The lab is the dominant view. A compact crosshair and short interaction prompts guide the player; learning content appears when a physical station or the Field Check is used. The field brief and system menu use dark graphite/navy surfaces with restrained teal highlights.

## Gameplay captures

Final screenshots must be generated from the running main scene with tests/capture_full_gameplay.gd. The fixed-view room preview images from the previous shell build have been removed from the release gallery. See README.md for the live gameplay sequence.
