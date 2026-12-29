"""Build the original RIGOR XR Reaction Kinetics room shell.

Run with:
  blender --background --factory-startup --python tools/blender/build_reaction_kinetics_shell.py -- --output assets/models/reaction_kinetics/reaction_room_shell.glb

Stage 1 contains only the architectural envelope. The hero bench, chemistry
apparatus, loose props, hands, audio and gameplay UI are intentionally separate.
All hard architectural edges are bevelled in the exported mesh. Runtime GDScript
does not assemble this room from primitive Mesh resources.
"""

from __future__ import annotations

import sys
from pathlib import Path
import bmesh
import bpy
from mathutils import Vector

PALETTE = {
    "WallIce": ((0.72, 0.82, 0.87, 1.0), 0.0, 0.83, 0.0),
    "WallHighlight": ((0.91, 0.94, 0.95, 1.0), 0.0, 0.78, 0.0),
    "WallShadow": ((0.40, 0.52, 0.58, 1.0), 0.0, 0.86, 0.0),
    "Grout": ((0.065, 0.034, 0.029, 1.0), 0.0, 0.97, 0.0),
    "Steel": ((0.235, 0.284, 0.318, 1.0), 0.72, 0.34, 0.0),
    "Graphite": ((0.034, 0.048, 0.064, 1.0), 0.18, 0.48, 0.0),
    "Ceiling": ((0.91, 0.94, 0.95, 1.0), 0.0, 0.68, 0.0),
    "LightLens": ((0.96, 0.985, 1.0, 1.0), 0.0, 0.18, 2.0),
    "DarkInset": ((0.027, 0.045, 0.060, 1.0), 0.12, 0.64, 0.0),
}


def _arguments() -> list[str]:
    if "--" not in sys.argv:
        return []
    return sys.argv[sys.argv.index("--") + 1 :]


def _output_path() -> Path:
    # Blender may strip the literal "--" separator from sys.argv depending on
    # version/build. Search the full argv for our named option instead.
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    if "--output" in args:
        index = args.index("--output")
        if index + 1 >= len(args):
            raise SystemExit("Expected a path after --output")
        return Path(args[index + 1]).resolve()
    return Path("assets/models/reaction_kinetics/reaction_room_shell.glb").resolve()


def _material(name: str) -> bpy.types.Material:
    color, metallic, roughness, emission = PALETTE[name]
    mat = bpy.data.materials.new(name=name)
    mat.diffuse_color = color
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = color
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission > 0.0:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = color
            elif "Emission" in bsdf.inputs:
                bsdf.inputs["Emission"].default_value = color
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission
    return mat


def _tile_field_material() -> bpy.types.Material:
    """Create and embed an original seamless terracotta tile pattern."""
    image = bpy.data.images.new("RIGOR Terracotta Tile Pattern", width=128, height=128, alpha=False)
    pixels = []
    for y in range(128):
        for x in range(128):
            if x < 5 or x > 122 or y < 5 or y > 122:
                color = (75, 52, 48)
            elif x < 7 or x > 120 or y < 7 or y > 120:
                color = (119, 58, 47)
            elif x < 9 or x > 118 or y < 9 or y > 118:
                color = (197, 118, 91)
            else:
                noise = ((x * 17 + y * 31 + (x * y) % 19) % 13) - 6
                color = (174 + noise, 83 + noise // 2, 65 + noise // 3)
            pixels.extend((
                max(0, min(255, color[0])) / 255.0,
                max(0, min(255, color[1])) / 255.0,
                max(0, min(255, color[2])) / 255.0,
                1.0,
            ))
    image.pixels.foreach_set(pixels)
    image.pack()

    mat = bpy.data.materials.new("TerracottaTileField")
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Metallic"].default_value = 0.0
    bsdf.inputs["Roughness"].default_value = 0.88
    tex = nodes.new("ShaderNodeTexImage")
    tex.name = "Original RIGOR tile surface"
    tex.image = image
    tex.interpolation = "Linear"
    links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def _add_floor_tile_field():
    mesh = bpy.data.meshes.new("TerracottaTileFieldMesh")
    godot_space_verts = [
        (-2.5, 0.002, -3.0),
        (-2.5, 0.002, 3.0),
        (2.5, 0.002, 3.0),
        (2.5, 0.002, -3.0),
    ]
    # Keep the floor a true XZ plane after Blender's Z-up -> glTF Y-up export.
    verts = [(x, -z, y) for x, y, z in godot_space_verts]
    mesh.from_pydata(verts, [], [(0, 1, 2, 3)])
    mesh.update()
    uv_layer = mesh.uv_layers.new(name="RoomTileRepeatUV")
    uv_by_vertex = [(0.0, 0.0), (0.0, 24.0), (20.0, 24.0), (20.0, 0.0)]
    for polygon in mesh.polygons:
        for loop_index in polygon.loop_indices:
            vertex_index = mesh.loops[loop_index].vertex_index
            uv_layer.data[loop_index].uv = uv_by_vertex[vertex_index]
    obj = bpy.data.objects.new("TerracottaTileField", mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.data.materials.append(_tile_field_material())
    return obj


class GeometryGroup:
    def __init__(self, name: str, material: bpy.types.Material):
        self.name = name
        self.material = material
        self.bm = bmesh.new()

    def add_bevelled_box(self, center, size, bevel: float):
        created = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = created["verts"]
        # The layout is authored in Godot's Y-up convention for readable
        # dimensions. Blender is Z-up, so convert each point to Blender space:
        # (x, y_up, z_depth) -> (x, -z_depth, y_up). The glTF exporter then
        # converts Blender Z-up into glTF/Godot Y-up.
        c = Vector((center[0], -center[2], center[1]))
        dims = Vector((size[0], size[2], size[1]))
        for vert in verts:
            vert.co = c + Vector((
                vert.co.x * dims.x,
                vert.co.y * dims.y,
                vert.co.z * dims.z,
            )) * 0.5
        if bevel > 0.0:
            vert_set = set(verts)
            edges = [
                edge for edge in self.bm.edges
                if edge.verts[0] in vert_set and edge.verts[1] in vert_set
            ]
            if edges:
                bmesh.ops.bevel(
                    self.bm,
                    geom=edges,
                    offset=min(bevel, min(size) * 0.22),
                    segments=3,
                    profile=0.5,
                    affect="EDGES",
                    clamp_overlap=True,
                )

    def finish(self):
        mesh = bpy.data.meshes.new(self.name + "Mesh")
        self.bm.to_mesh(mesh)
        self.bm.free()
        mesh.update()
        mesh.materials.append(self.material)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        for poly in mesh.polygons:
            poly.material_index = 0
            poly.use_smooth = False
        modifier = obj.modifiers.new("Weighted manufacturing normals", "WEIGHTED_NORMAL")
        modifier.keep_sharp = True
        modifier.weight = 40
        return obj


def build_scene(output: Path):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for item in list(datablocks):
            if item.users == 0:
                datablocks.remove(item)

    materials = {name: _material(name) for name in PALETTE}
    groups: dict[tuple[str, str], GeometryGroup] = {}

    def box(material_name: str, object_name: str, center, size, bevel=0.015):
        key = (material_name, object_name)
        if key not in groups:
            groups[key] = GeometryGroup(object_name, materials[material_name])
        groups[key].add_bevelled_box(center, size, bevel)

    def beams(material_name: str, object_name: str, specs, bevel=0.01):
        for center, size in specs:
            box(material_name, object_name, center, size, bevel)

    # 5 x 6 m floor and the substrate below its repeated PBR tile finish.
    box("Grout", "FloorGroutBed", (0, -0.075, 0), (5.0, 0.15, 6.0), 0.025)

    # Rear wall and side returns; the entry side remains open for the wide view.
    box("WallIce", "RearWall", (0, 1.5, -2.94), (5.0, 3.0, 0.12), 0.025)
    box("WallIce", "LeftWall", (-2.44, 1.5, 0), (0.12, 3.0, 6.0), 0.025)
    box("WallIce", "RightWall", (2.44, 1.5, 0), (0.12, 3.0, 6.0), 0.025)

    beams("WallHighlight", "RearWallPanels", [
        ((-1.78, 1.58, -2.865), (1.25, 2.65, 0.025)),
        ((-0.42, 1.58, -2.865), (1.25, 2.65, 0.025)),
        ((0.94, 1.58, -2.865), (1.25, 2.65, 0.025)),
        ((2.10, 1.58, -2.865), (0.35, 2.65, 0.025)),
    ], 0.012)
    beams("WallHighlight", "LeftWallPanels", [
        ((-2.365, 1.55, z), (0.025, 2.55, 1.28)) for z in (-2.15, -0.72, 0.72, 2.15)
    ], 0.01)
    beams("WallHighlight", "RightWallPanels", [
        ((2.365, 1.55, z), (0.025, 2.55, 1.28)) for z in (-2.15, -0.72, 0.72, 2.15)
    ], 0.01)

    beams("Steel", "WallSkirting", [
        ((0, 0.085, -2.858), (4.86, 0.17, 0.07)),
        ((-2.355, 0.085, 0), (0.07, 0.17, 5.86)),
        ((2.355, 0.085, 0), (0.07, 0.17, 5.86)),
    ], 0.012)
    beams("WallShadow", "CornerTrim", [
        ((-2.36, 1.5, -2.84), (0.10, 2.98, 0.10)),
        ((2.36, 1.5, -2.84), (0.10, 2.98, 0.10)),
    ], 0.018)

    # Ceiling and modular ceiling grid.
    box("Ceiling", "CeilingPlane", (0, 2.98, 0), (5.0, 0.04, 6.0), 0.012)
    rails = [((float(x), 2.94, 0), (0.025, 0.035, 5.88))
             for x in (-2.35, -1.88, -1.41, -0.94, -0.47, 0, 0.47, 0.94, 1.41, 1.88, 2.35)]
    rails += [((0, 2.94, float(z)), (4.88, 0.035, 0.025))
              for z in (-2.85, -2.375, -1.90, -1.425, -0.95, -0.475, 0, 0.475, 0.95, 1.425, 1.90, 2.375, 2.85)]
    beams("WallShadow", "CeilingGrid", rails, 0.006)

    # Three flush LED panels, each with a metal housing, dark recess and frosted lens.
    for material_name, object_name, y, dims in [
        ("Steel", "CeilingLightHousings", 2.925, (1.22, 0.035, 0.72)),
        ("DarkInset", "CeilingLightRecess", 2.903, (1.13, 0.012, 0.63)),
        ("LightLens", "CeilingLightDiffusers", 2.894, (1.08, 0.009, 0.58)),
    ]:
        beams(
            material_name,
            object_name,
            [((x, y, -0.05), dims) for x in (-1.55, 0.0, 1.55)],
            0.025 if material_name != "LightLens" else 0.035,
        )

    # Service trunk, vent slots and entry jamb/header.
    beams("Steel", "ServiceTrunk", [
        ((0.0, 2.78, -2.79), (4.35, 0.18, 0.18)),
        ((-2.21, 2.70, -1.85), (0.18, 0.22, 2.0)),
    ], 0.025)
    beams("Graphite", "VentSlots", [
        ((-1.25 + i * 0.18, 2.78, -2.685), (0.09, 0.07, 0.012)) for i in range(15)
    ], 0.012)
    beams("Steel", "EntryFrame", [
        ((-2.40, 1.50, 2.92), (0.10, 3.0, 0.14)),
        ((2.40, 1.50, 2.92), (0.10, 3.0, 0.14)),
        ((0.0, 2.91, 2.92), (4.8, 0.10, 0.14)),
    ], 0.018)

    for group in groups.values():
        group.finish()
    _add_floor_tile_field()

    output.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = bpy.context.selected_objects[0] if bpy.context.selected_objects else None
    # The Python source is the editable source of truth. Avoid leaving a .blend
    # inside res://: Godot's editor scans it and requires a separately configured
    # Blender path to import .blend files. Export only the runtime glTF asset.
    bpy.ops.export_scene.gltf(
        filepath=str(output),
        export_format="GLB",
        export_apply=True,
        export_materials="EXPORT",
        export_normals=True,
        export_cameras=False,
        export_lights=False,
    )
    print("RIGOR XR shell exported:", output)
    print("Mesh groups:", len(groups), "| floor: 20 x 24 repeated tile pattern")
    print("Room envelope: 5.0 m x 6.0 m x 3.0 m")


if __name__ == "__main__":
    build_scene(_output_path())
