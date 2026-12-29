# Reaction Kinetics room assets

The runtime model `reaction_room_shell.glb` is generated locally from the committed Blender source:

```bash
blender --background --factory-startup --python tools/blender/build_reaction_kinetics_shell.py -- --output assets/models/reaction_kinetics/reaction_room_shell.glb
```

The generated GLB contains the original 5 × 6 × 3 m room shell, PBR materials and the repeated terracotta floor finish. The committed Blender Python script is the editable source of truth. Edit the script rather than hand-editing the generated GLB. The build intentionally does not leave a `.blend` inside `res://`, because Godot would attempt to import it as a Blender source file.

No third-party models, materials, textures or audio are included in this Stage 1 shell.


## Furnished Chemistry wing generator (Stage 1)

The first furnished-room build is authored by `tools/blender/build_reaction_kinetics_lab.py` and produces:

- `reaction_kinetics_lab.glb` — room interior and placed props.
- `reaction_kinetics_lab_manifest.json` — model names, placement counts and room dimensions.

Run it with Blender 4.x:

```bash
blender --background --factory-startup --python-use-system-env --python-exit-code 1 \
  --python tools/blender/build_reaction_kinetics_lab.py -- \
  --output assets/models/reaction_kinetics/reaction_kinetics_lab.glb \
  --manifest assets/models/reaction_kinetics/reaction_kinetics_lab_manifest.json
```

The generator asserts at least 25 unique model types and 60 deliberate prop placements and emits an individual placement manifest. The current verified manifest contains 32 unique model builders and 95 placed props (193 exported mesh objects). It currently includes the PATCH repair robot as an additional original prop model. The generated GLB is loaded by the live `reaction_landscape` Chemistry mission; final post-PATCH manifest verification, visual comparison and full interaction QA remain open gates.


## PATCH repair robot

`PatchRepairRobot` is an original maintenance helper built entirely by the Blender source. It is placed on the Chemistry wet bench; its in-game interaction area opens the offline rule-based repair guidance stored in the Chemistry Field Check. No third-party character or audio assets are used.


## Current furnished Chemistry wing

The live reaction-kinetics mission loads the Blender-authored furnished room from reaction_kinetics_lab.glb. The editable source is tools/blender/build_reaction_kinetics_lab.py; its CI-generated manifest records original model builders, placements and exported mesh objects.

The latest recorded successful manifest contains 32 unique model builders, 95 placed props and 193 exported mesh objects in a 12 × 10 × 4 m room. The furnished scene includes the horizontal shock-tube bench, wet bench, glassware, PATCH robot and room finishes. These counts are asset-generation evidence, not a count of independently interactive objects.

See [Chemistry Wing implementation](../../../docs/CHEMISTRY_WING.md) and [QA boundaries](../../../docs/QA_RELEASE.md). Physical headset acceptance remains open.
