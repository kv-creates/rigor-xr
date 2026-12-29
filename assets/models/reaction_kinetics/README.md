# Reaction Kinetics room assets

The runtime model `reaction_room_shell.glb` is generated locally from the committed Blender source:

```bash
blender --background --factory-startup --python tools/blender/build_reaction_kinetics_shell.py -- --output assets/models/reaction_kinetics/reaction_room_shell.glb
```

The generated GLB contains the original 5 × 6 × 3 m room shell, PBR materials and the repeated terracotta floor finish. The committed Blender Python script is the editable source of truth. Edit the script rather than hand-editing the generated GLB. The build intentionally does not leave a `.blend` inside `res://`, because Godot would attempt to import it as a Blender source file.

No third-party models, materials, textures or audio are included in this Stage 1 shell.
