"""Build the high-detail, real-scale RIGOR XR Chemistry Lab GLB.

Generates 40+ unique beveled, UV-mapped, PBR-textured Blender models and
places ~115+ grounded props inside a bright 8.8 x 8.8 x 3.2 m university
chemistry laboratory matching the user's style target while staying 100%
original to the acetaldehyde reaction-kinetics mission.

Run with:
    blender --background --factory-startup --python-exit-code 1 \
      --python assets/models/chemistry_lab/build_antigravity_lab.py
"""

from __future__ import annotations

import json
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
TEX_PBR = os.path.join(REPO_ROOT, "assets", "textures", "pbr")
TEX_GFX = os.path.join(REPO_ROOT, "assets", "textures", "graphics")
OUT_GLB = os.path.join(SCRIPT_DIR, "rigor_chemistry_lab.glb")
OUT_MANIFEST = os.path.join(SCRIPT_DIR, "rigor_chemistry_lab_manifest.json")

# Room dimensions (meters, Blender Z-up -> Godot Y-up; Godot +Z = Blender -Y)
ROOM_W = 8.8   # X in [-4.4, +4.4]
ROOM_D = 8.8   # Y in [-4.4, +4.4]  (Back wall = Y=-4.4 -> Godot Z=+4.4)
ROOM_H = 3.2   # Z in [0.0, 3.2]
BENCH_H = 0.86

MODEL_REGISTRY: set[str] = set()
PLACEMENTS: list[dict] = []
MATERIALS: dict[str, bpy.types.Material] = {}


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def load_image(path: str, colorspace: str = "sRGB") -> bpy.types.Image | None:
    if not os.path.exists(path):
        print(f"WARNING: missing texture {path}", file=sys.stderr)
        return None
    img = bpy.data.images.load(path, check_existing=True)
    img.colorspace_settings.name = colorspace
    return img


def make_pbr_mat(
    name: str,
    color=(0.7, 0.7, 0.7, 1.0),
    roughness=0.5,
    metallic=0.0,
    emission=None,
    emission_strength=0.0,
    alpha=1.0,
    albedo_path=None,
    normal_path=None,
    rough_path=None,
    metal_path=None,
    uv_scale=(1.0, 1.0),
    tint_strength=0.0,
    normal_strength=0.65,
) -> bpy.types.Material:
    if name in MATERIALS:
        return MATERIALS[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])

    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Alpha" in bsdf.inputs:
        bsdf.inputs["Alpha"].default_value = alpha
    if alpha < 0.99:
        mat.blend_method = "BLEND" if hasattr(mat, "blend_method") else "OPAQUE"

    if emission is not None and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = emission
        bsdf.inputs["Emission Strength"].default_value = emission_strength

    # Optional UV mapping node
    uv_node = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (uv_scale[0], uv_scale[1], 1.0)
    nt.links.new(uv_node.outputs["UV"], mapping.inputs["Vector"])

    if albedo_path:
        img = load_image(albedo_path, "sRGB")
        if img:
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = img
            nt.links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
            if tint_strength > 0.0:
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = tint_strength
                mix.inputs["B"].default_value = color
                nt.links.new(tex.outputs["Color"], mix.inputs["A"])
                nt.links.new(mix.outputs["Result"], bsdf.inputs["Base Color"])
            else:
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if rough_path:
        img = load_image(rough_path, "Non-Color")
        if img:
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = img
            nt.links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Roughness"])

    if metal_path:
        img = load_image(metal_path, "Non-Color")
        if img:
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = img
            nt.links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Metallic"])

    if normal_path:
        img = load_image(normal_path, "Non-Color")
        if img:
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = img
            nt.links.new(mapping.outputs["Vector"], tex.inputs["Vector"])
            nmap = nt.nodes.new("ShaderNodeNormalMap")
            nmap.inputs["Strength"].default_value = normal_strength
            nt.links.new(tex.outputs["Color"], nmap.inputs["Color"])
            nt.links.new(nmap.outputs["Normal"], bsdf.inputs["Normal"])

    MATERIALS[name] = mat
    return mat


def init_materials() -> None:
    tc = os.path.join(TEX_PBR, "terracotta_floor_tiles")
    pl = os.path.join(TEX_PBR, "plaster001")
    mt = os.path.join(TEX_PBR, "metal049a")
    cb = os.path.join(TEX_PBR, "cardboard002")
    wd = os.path.join(TEX_PBR, "wood095")

    make_pbr_mat(
        "Mat_Terracotta",
        color=(0.84, 0.76, 0.70, 1.0),
        roughness=0.64,
        albedo_path=os.path.join(tc, "terracotta_floor_tiles_Diffuse_1k.jpg"),
        normal_path=os.path.join(tc, "terracotta_floor_tiles_nor_gl_1k.jpg"),
        rough_path=os.path.join(tc, "terracotta_floor_tiles_Rough_1k.jpg"),
        uv_scale=(5.5, 5.5),
        normal_strength=0.72,
        tint_strength=0.45,
    )
    make_pbr_mat(
        "Mat_WallPaleBlue",
        color=(0.56, 0.72, 0.86, 1.0),
        roughness=0.86,
        normal_path=os.path.join(pl, "Plaster001_1K-JPG_NormalGL.jpg"),
        rough_path=os.path.join(pl, "Plaster001_1K-JPG_Roughness.jpg"),
        uv_scale=(4.0, 2.0),
        normal_strength=0.18,
    )
    make_pbr_mat("Mat_Baseboard", color=(0.18, 0.21, 0.26, 1.0), roughness=0.58)
    make_pbr_mat(
        "Mat_CeilingGrid",
        color=(0.84, 0.87, 0.90, 1.0),
        albedo_path=os.path.join(TEX_GFX, "ceiling_grid.png"),
        roughness=0.90,
        uv_scale=(4.5, 4.5),
        tint_strength=0.35,
    )
    make_pbr_mat(
        "Mat_LightPanelEmit",
        color=(0.94, 0.96, 0.99, 1.0),
        roughness=0.30,
        emission=(0.92, 0.95, 1.0, 1.0),
        emission_strength=1.15,
    )
    make_pbr_mat(
        "Mat_GalvMetal",
        color=(0.72, 0.76, 0.80, 1.0),
        roughness=0.42,
        metallic=0.35,
        albedo_path=os.path.join(mt, "Metal049A_1K-JPG_Color.jpg"),
        normal_path=os.path.join(mt, "Metal049A_1K-JPG_NormalGL.jpg"),
        rough_path=os.path.join(mt, "Metal049A_1K-JPG_Roughness.jpg"),
        uv_scale=(2.0, 2.0),
        normal_strength=0.35,
        tint_strength=0.55,
    )
    make_pbr_mat("Mat_Chrome", color=(0.76, 0.80, 0.84, 1.0), roughness=0.18, metallic=0.94)
    make_pbr_mat("Mat_DarkSteel", color=(0.13, 0.16, 0.20, 1.0), roughness=0.42, metallic=0.68)
    make_pbr_mat("Mat_BenchTopGrey", color=(0.54, 0.58, 0.62, 1.0), roughness=0.46, metallic=0.04)
    make_pbr_mat("Mat_BenchBodyGrey", color=(0.36, 0.40, 0.44, 1.0), roughness=0.50, metallic=0.14)
    make_pbr_mat("Mat_BenchDrawerDark", color=(0.24, 0.28, 0.32, 1.0), roughness=0.46, metallic=0.20)
    make_pbr_mat("Mat_BenchTopBlue", color=(0.12, 0.15, 0.46, 1.0), roughness=0.44, metallic=0.04)
    make_pbr_mat("Mat_ShelfWhite", color=(0.64, 0.68, 0.72, 1.0), roughness=0.46)
    make_pbr_mat("Mat_CabinetRed", color=(0.58, 0.10, 0.10, 1.0), roughness=0.38, metallic=0.22)
    make_pbr_mat("Mat_InstrumentBlue", color=(0.06, 0.14, 0.56, 1.0), roughness=0.28, metallic=0.14)
    make_pbr_mat("Mat_InstrumentLightBlue", color=(0.16, 0.34, 0.76, 1.0), roughness=0.30, metallic=0.10)
    make_pbr_mat("Mat_ChairSlate", color=(0.11, 0.15, 0.22, 1.0), roughness=0.54)
    make_pbr_mat("Mat_OutletCream", color=(0.88, 0.87, 0.83, 1.0), roughness=0.46)
    make_pbr_mat("Mat_SwitchRed", color=(0.88, 0.14, 0.14, 1.0), roughness=0.30, emission=(0.9, 0.12, 0.12, 1.0), emission_strength=0.6)
    make_pbr_mat("Mat_LedGreen", color=(0.18, 0.92, 0.46, 1.0), roughness=0.22, emission=(0.2, 0.95, 0.45, 1.0), emission_strength=1.6)
    make_pbr_mat("Mat_TrayRed", color=(0.82, 0.19, 0.16, 1.0), roughness=0.40)
    make_pbr_mat("Mat_TrayBlue", color=(0.14, 0.38, 0.82, 1.0), roughness=0.40)
    make_pbr_mat("Mat_TrayYellow", color=(0.92, 0.78, 0.16, 1.0), roughness=0.40)
    make_pbr_mat("Mat_TrashBlue", color=(0.12, 0.56, 0.86, 1.0), roughness=0.34)
    make_pbr_mat("Mat_RubberBlack", color=(0.09, 0.09, 0.11, 1.0), roughness=0.78)
    make_pbr_mat("Mat_PlasticWhite", color=(0.90, 0.91, 0.89, 1.0), roughness=0.38)
    make_pbr_mat("Mat_PlasticTranslucent", color=(0.84, 0.88, 0.82, 0.88), roughness=0.34)
    make_pbr_mat("Mat_Glass", color=(0.88, 0.95, 1.0, 0.24), roughness=0.06, metallic=0.05, alpha=0.24)
    make_pbr_mat("Mat_GlassTubing", color=(0.86, 0.91, 0.96, 0.58), roughness=0.14, alpha=0.58)
    make_pbr_mat("Mat_AmberGlass", color=(0.56, 0.34, 0.08, 0.84), roughness=0.12, alpha=0.84)
    make_pbr_mat("Mat_LiquidPurple", color=(0.68, 0.22, 0.98, 0.94), roughness=0.10, emission=(0.72, 0.24, 1.0, 1.0), emission_strength=1.15)
    make_pbr_mat("Mat_LiquidPink", color=(0.96, 0.34, 0.72, 0.94), roughness=0.10, emission=(0.96, 0.34, 0.74, 1.0), emission_strength=1.05)
    make_pbr_mat("Mat_LiquidBlue", color=(0.24, 0.44, 0.98, 0.94), roughness=0.10, emission=(0.28, 0.52, 1.0, 1.0), emission_strength=1.1)
    make_pbr_mat("Mat_LiquidMint", color=(0.32, 0.88, 0.68, 0.90), roughness=0.12, emission=(0.28, 0.86, 0.68, 1.0), emission_strength=0.65)
    make_pbr_mat("Mat_FunnelYellow", color=(0.78, 0.62, 0.14, 1.0), roughness=0.35)
    make_pbr_mat(
        "Mat_Cardboard",
        roughness=0.86,
        albedo_path=os.path.join(cb, "Cardboard002_1K-JPG_Color.jpg"),
        normal_path=os.path.join(cb, "Cardboard002_1K-JPG_NormalGL.jpg"),
        rough_path=os.path.join(cb, "Cardboard002_1K-JPG_Roughness.jpg"),
        uv_scale=(1.2, 1.2),
    )
    make_pbr_mat(
        "Mat_Wood",
        roughness=0.66,
        albedo_path=os.path.join(wd, "Wood095_1K-JPG_Color.jpg"),
        normal_path=os.path.join(wd, "Wood095_1K-JPG_NormalGL.jpg"),
        rough_path=os.path.join(wd, "Wood095_1K-JPG_Roughness.jpg"),
        uv_scale=(1.0, 1.0),
    )
    # Original graphic materials
    make_pbr_mat("Mat_PeriodicTable", albedo_path=os.path.join(TEX_GFX, "periodic_table.png"), roughness=0.36)
    make_pbr_mat("Mat_Chalkboard", albedo_path=os.path.join(TEX_GFX, "chalkboard_kinetics.png"), roughness=0.88)
    make_pbr_mat("Mat_PosterCaution", albedo_path=os.path.join(TEX_GFX, "poster_caution.png"), roughness=0.45)
    make_pbr_mat("Mat_PosterWaft", albedo_path=os.path.join(TEX_GFX, "poster_waft.png"), roughness=0.45)
    make_pbr_mat("Mat_PosterSchematic", albedo_path=os.path.join(TEX_GFX, "poster_schematic.png"), roughness=0.42)
    make_pbr_mat("Mat_Notepad", albedo_path=os.path.join(TEX_GFX, "notepad_sheet.png"), roughness=0.78)
    make_pbr_mat(
        "Mat_InstrumentLCD",
        albedo_path=os.path.join(TEX_GFX, "instrument_lcd.png"),
        roughness=0.20,
        emission=(0.35, 0.72, 0.85, 1.0),
        emission_strength=0.45,
    )


def register_prop(model_type: str, name: str, loc: tuple[float, float, float]) -> None:
    MODEL_REGISTRY.add(model_type)
    PLACEMENTS.append({"model": model_type, "name": name, "loc": [round(v, 3) for v in loc]})


def make_obj(name: str, bm: bmesh.types.BMesh, mat_name: str, parent=None, smooth=False) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    if smooth:
        for p in mesh.polygons:
            p.use_smooth = True
    # Auto box UV if missing
    if not mesh.uv_layers:
        uv_layer = mesh.uv_layers.new(name="UVMap")
        for poly in mesh.polygons:
            n = poly.normal
            ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
            for li in poly.loop_indices:
                v = mesh.vertices[mesh.loops[li].vertex_index].co
                if az >= ax and az >= ay:
                    uv_layer.data[li].uv = (v.x, v.y)
                elif ax >= ay:
                    uv_layer.data[li].uv = (v.y, v.z)
                else:
                    uv_layer.data[li].uv = (v.x, v.z)
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(MATERIALS[mat_name])
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def add_box(name: str, size: tuple[float, float, float], loc: tuple[float, float, float], mat_name: str, parent=None, bevel=0.008, rot=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.22), segments=2, affect="EDGES", clamp_overlap=True)
    obj = make_obj(name, bm, mat_name, parent=parent)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_cyl(name: str, r: float, h: float, loc: tuple[float, float, float], mat_name: str, parent=None, segs=20, rot=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r, radius2=r, depth=h)
    obj = make_obj(name, bm, mat_name, parent=parent, smooth=True)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_lathe(name: str, profile: list[tuple[float, float]], mat_name: str, parent=None, segs=24, loc=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        ring = []
        for i in range(segs):
            a = 2.0 * math.pi * i / segs
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        r0, r1 = rings[k], rings[k + 1]
        for i in range(segs):
            j = (i + 1) % segs
            bm.faces.new((r0[i], r0[j], r1[j], r1[i]))
    # Cap bottom
    if profile[0][0] > 0.0005:
        bm.faces.new(rings[0][::-1])
    obj = make_obj(name, bm, mat_name, parent=parent, smooth=True)
    obj.location = loc
    return obj


def add_quad_image(name: str, w: float, h: float, loc: tuple[float, float, float], rot: tuple[float, float, float], mat_name: str, parent=None) -> bpy.types.Object:
    bm = bmesh.new()
    hw, hh = w * 0.5, h * 0.5
    v0 = bm.verts.new((-hw, 0.0, -hh))
    v1 = bm.verts.new((hw, 0.0, -hh))
    v2 = bm.verts.new((hw, 0.0, hh))
    v3 = bm.verts.new((-hw, 0.0, hh))
    f = bm.faces.new((v0, v1, v2, v3))
    uv_layer = bm.loops.layers.uv.new("UVMap")
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for loop, uv in zip(f.loops, uvs):
        loop[uv_layer].uv = uv
    obj = make_obj(name, bm, mat_name, parent=parent)
    obj.location = loc
    obj.rotation_euler = rot
    return obj


def add_empty(name: str, loc=(0.0, 0.0, 0.0), rot=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    emp = bpy.data.objects.new(name, None)
    emp.location = loc
    emp.rotation_euler = rot
    bpy.context.collection.objects.link(emp)
    return emp


def add_tube(name: str, points: list[tuple[float, float, float]], radius: float, mat_name: str, parent=None, bevel_res=5) -> bpy.types.Object:
    curve_data = bpy.data.curves.new(name=name, type="CURVE")
    curve_data.dimensions = "3D"
    curve_data.resolution_u = 10
    curve_data.bevel_depth = radius
    curve_data.bevel_resolution = bevel_res
    spline = curve_data.splines.new("NURBS")
    spline.points.add(len(points) - 1)
    for idx, (x, y, z) in enumerate(points):
        spline.points[idx].co = (x, y, z, 1.0)
    spline.use_endpoint_u = True
    obj = bpy.data.objects.new(name, curve_data)
    obj.data.materials.append(MATERIALS[mat_name])
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


# --- ROOM SHELL ---
def build_room_shell() -> None:
    root = add_empty("RoomShell")
    hw, hd = ROOM_W * 0.5, ROOM_D * 0.5
    # Floor (UV mapped 1:1 to room footprint)
    bm = bmesh.new()
    v0 = bm.verts.new((-hw, -hd, 0.0))
    v1 = bm.verts.new((hw, -hd, 0.0))
    v2 = bm.verts.new((hw, hd, 0.0))
    v3 = bm.verts.new((-hw, hd, 0.0))
    f = bm.faces.new((v0, v1, v2, v3))
    uv = bm.loops.layers.uv.new("UVMap")
    for loop, coords in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        loop[uv].uv = coords
    make_obj("Floor_Terracotta", bm, "Mat_Terracotta", parent=root)
    MODEL_REGISTRY.add("room_shell_floor")

    # Ceiling
    bm = bmesh.new()
    v0 = bm.verts.new((-hw, hd, ROOM_H))
    v1 = bm.verts.new((hw, hd, ROOM_H))
    v2 = bm.verts.new((hw, -hd, ROOM_H))
    v3 = bm.verts.new((-hw, -hd, ROOM_H))
    f = bm.faces.new((v0, v1, v2, v3))
    uv = bm.loops.layers.uv.new("UVMap")
    for loop, coords in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        loop[uv].uv = coords
    make_obj("Ceiling_Grid", bm, "Mat_CeilingGrid", parent=root)
    MODEL_REGISTRY.add("room_shell_ceiling")

    # 4 pale-blue walls (slightly thick so zero light leaks)
    t = 0.16
    add_box("Wall_Back", (ROOM_W + t * 2, t, ROOM_H), (0.0, -hd - t * 0.5, ROOM_H * 0.5), "Mat_WallPaleBlue", root, bevel=0.0)
    add_box("Wall_Entry", (ROOM_W + t * 2, t, ROOM_H), (0.0, hd + t * 0.5, ROOM_H * 0.5), "Mat_WallPaleBlue", root, bevel=0.0)
    add_box("Wall_Right", (t, ROOM_D + t * 2, ROOM_H), (-hw - t * 0.5, 0.0, ROOM_H * 0.5), "Mat_WallPaleBlue", root, bevel=0.0)
    add_box("Wall_Left", (t, ROOM_D + t * 2, ROOM_H), (hw + t * 0.5, 0.0, ROOM_H * 0.5), "Mat_WallPaleBlue", root, bevel=0.0)
    MODEL_REGISTRY.add("room_shell_walls")

    # Dark baseboard trim around perimeter
    bh, bt = 0.10, 0.025
    add_box("Base_Back", (ROOM_W, bt, bh), (0.0, -hd + bt * 0.5, bh * 0.5), "Mat_Baseboard", root, bevel=0.004)
    add_box("Base_Entry", (ROOM_W, bt, bh), (0.0, hd - bt * 0.5, bh * 0.5), "Mat_Baseboard", root, bevel=0.004)
    add_box("Base_Right", (bt, ROOM_D, bh), (-hw + bt * 0.5, 0.0, bh * 0.5), "Mat_Baseboard", root, bevel=0.004)
    add_box("Base_Left", (bt, ROOM_D, bh), (hw - bt * 0.5, 0.0, bh * 0.5), "Mat_Baseboard", root, bevel=0.004)

    # Recessed LED ceiling panels (2x3 grid + 2 flanking)
    for ix, px in enumerate([-2.1, 0.0, 2.1]):
        for iy, py in enumerate([-2.2, 0.3, 2.6]):
            pname = f"CeilingPanel_{ix}_{iy}"
            p = add_empty(pname, (px, py, ROOM_H - 0.01))
            p.parent = root
            add_box(f"{pname}_Frame", (1.28, 0.64, 0.03), (0.0, 0.0, 0.0), "Mat_DarkSteel", p, bevel=0.005)
            add_box(f"{pname}_Diff", (1.18, 0.54, 0.035), (0.0, 0.0, -0.005), "Mat_LightPanelEmit", p, bevel=0.002)
            register_prop("ceiling_light_panel", pname, (px, py, ROOM_H))

    # Galvanized overhead ventilation ducts
    d_root = add_empty("OverheadDucts")
    d_root.parent = root
    add_box("Duct_BackMain", (8.2, 0.48, 0.36), (0.0, -3.95, 2.86), "Mat_GalvMetal", d_root, bevel=0.025)
    for fx in [-3.2, -1.6, 0.0, 1.6, 3.2]:
        add_box(f"DuctFlange_{fx}", (0.04, 0.54, 0.42), (fx, -3.95, 2.86), "Mat_DarkSteel", d_root, bevel=0.006)
    register_prop("ventilation_duct_rect", "Duct_BackMain", (0.0, -3.95, 2.86))

    # Round exhaust duct running along left wall (over hero bench)
    add_cyl("Duct_LeftRound", 0.16, 7.6, (3.45, 0.0, 2.74), "Mat_GalvMetal", d_root, segs=24, rot=(math.pi * 0.5, 0.0, 0.0))
    for fy in [-2.8, -1.2, 0.4, 2.0]:
        add_cyl(f"DuctRing_{fy}", 0.18, 0.04, (3.45, fy, 2.74), "Mat_DarkSteel", d_root, segs=24, rot=(math.pi * 0.5, 0.0, 0.0))
    register_prop("ventilation_duct_round", "Duct_LeftRound", (3.45, 0.0, 2.74))

    # Angled exhaust snorkel hood on right wall above chalkboard bench
    hood = add_empty("ExhaustHood_Right", (-3.55, -0.35, 2.66))
    hood.parent = root
    add_box("Hood_Trunk", (0.78, 0.72, 0.46), (0.0, 0.0, 0.24), "Mat_GalvMetal", hood, bevel=0.02)
    add_box("Hood_Skirt", (0.96, 0.90, 0.12), (0.0, 0.0, -0.02), "Mat_GalvMetal", hood, bevel=0.015)
    add_box("Hood_Lip", (0.86, 0.80, 0.05), (0.0, 0.0, -0.09), "Mat_DarkSteel", hood, bevel=0.008)
    register_prop("exhaust_snorkel_hood", "ExhaustHood_Right", (-3.55, -0.35, 2.66))

    # Vertical conduit pipes on back wall
    for i, cx in enumerate([-2.8, -2.55, 2.75, 2.95]):
        add_cyl(f"Conduit_Back_{i}", 0.018, ROOM_H - 0.1, (cx, -hd + 0.028, ROOM_H * 0.5), "Mat_BenchBodyGrey", root, segs=12)
        register_prop("wall_conduit_pipe", f"Conduit_Back_{i}", (cx, -hd + 0.03, 1.5))

    # Double wall outlets along back wall & right wall
    for i, ox in enumerate([-1.95, -0.65, 1.85]):
        add_wall_outlet(f"Outlet_Back_{i}", (ox, -hd + 0.02, 0.45), (0.0, 0.0, 0.0), root)
    for i, oy in enumerate([-1.8, 0.6, 2.4]):
        add_wall_outlet(f"Outlet_Left_{i}", (hw - 0.02, oy, 1.18), (0.0, 0.0, -math.pi * 0.5), root)


def add_wall_outlet(name: str, loc, rot, parent) -> None:
    o = add_empty(name, loc, rot)
    o.parent = parent
    add_box(f"{name}_Plate", (0.18, 0.032, 0.095), (0.0, 0.0, 0.0), "Mat_OutletCream", o, bevel=0.005)
    add_cyl(f"{name}_SockL", 0.024, 0.016, (-0.042, 0.014, 0.0), "Mat_BenchDrawerDark", o, segs=14, rot=(math.pi * 0.5, 0.0, 0.0))
    add_cyl(f"{name}_SockR", 0.024, 0.016, (0.042, 0.014, 0.0), "Mat_BenchDrawerDark", o, segs=14, rot=(math.pi * 0.5, 0.0, 0.0))
    register_prop("wall_power_outlet", name, loc)


# --- FURNITURE & BENCHES ---
def build_lab_bench(name: str, loc, rot_z=0.0, width=2.2, depth=0.82, has_riser=True, blue_top=False, red_cab=False) -> bpy.types.Object:
    b = add_empty(name, loc, (0.0, 0.0, rot_z))
    top_mat = "Mat_BenchTopBlue" if blue_top else "Mat_BenchTopGrey"
    add_box(f"{name}_Top", (width, depth, 0.045), (0.0, 0.0, BENCH_H - 0.0225), top_mat, b, bevel=0.006)
    # Four steel legs
    lx, ly = width * 0.5 - 0.06, depth * 0.5 - 0.06
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(f"{name}_Leg_{sx}_{sy}", (0.05, 0.05, BENCH_H - 0.045), (sx * lx, sy * ly, (BENCH_H - 0.045) * 0.5), "Mat_BenchBodyGrey", b, bevel=0.004)
    # Side crossbars
    add_box(f"{name}_Rail", (width - 0.14, 0.04, 0.04), (0.0, ly * 0.5, 0.22), "Mat_DarkSteel", b, bevel=0.004)
    # Under-bench drawer cabinet on left side
    cab_mat = "Mat_CabinetRed" if red_cab else "Mat_BenchDrawerDark"
    cab_w = min(0.68, width * 0.42)
    cab_x = -width * 0.5 + cab_w * 0.5 + 0.09
    add_box(f"{name}_Cab", (cab_w, depth - 0.10, 0.68), (cab_x, 0.0, 0.42), cab_mat, b, bevel=0.008)
    for k, dz in enumerate([0.19, 0.37, 0.55, 0.69]):
        add_box(f"{name}_Drawer_{k}", (cab_w - 0.06, 0.025, 0.13), (cab_x, depth * 0.5 - 0.04, dz), "Mat_BenchBodyGrey" if not red_cab else "Mat_CabinetRed", b, bevel=0.005)
        add_box(f"{name}_Pull_{k}", (0.16, 0.022, 0.018), (cab_x, depth * 0.5 - 0.02, dz + 0.01), "Mat_Chrome", b, bevel=0.003)

    if has_riser:
        # Backsplash & overhead two-tier grey shelving riser
        ry = -depth * 0.5 + 0.09
        add_box(f"{name}_BackRail", (width, 0.08, 0.26), (0.0, ry, BENCH_H + 0.13), "Mat_BenchBodyGrey", b, bevel=0.005)
        for sx in (-1, 1):
            add_box(f"{name}_Post_{sx}", (0.055, 0.055, 0.96), (sx * (width * 0.5 - 0.09), ry, BENCH_H + 0.48), "Mat_DarkSteel", b, bevel=0.004)
        add_box(f"{name}_Shelf1", (width - 0.04, 0.28, 0.032), (0.0, ry + 0.09, BENCH_H + 0.46), "Mat_ShelfWhite", b, bevel=0.005)
        add_box(f"{name}_Shelf2", (width - 0.04, 0.28, 0.032), (0.0, ry + 0.09, BENCH_H + 0.86), "Mat_ShelfWhite", b, bevel=0.005)
        # Integrated power outlets along riser rail
        for ox in (-width * 0.28, width * 0.28):
            add_box(f"{name}_ROut_{ox:.2f}", (0.12, 0.024, 0.07), (ox, ry + 0.05, BENCH_H + 0.15), "Mat_OutletCream", b, bevel=0.004)
        register_prop("lab_bench_shelving_riser", f"{name}_Riser", loc)

    mtype = "lab_bench_blue_top" if blue_top else ("lab_bench_red_cabinet" if red_cab else "lab_bench_drawer")
    register_prop(mtype, name, loc)
    return b


def build_sink_unit(name: str, loc, rot_z=0.0) -> None:
    s = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Body", (1.28, 0.72, 0.82), (0.0, 0.0, 0.41), "Mat_ShelfWhite", s, bevel=0.01)
    add_box(f"{name}_BasinL", (0.48, 0.46, 0.08), (-0.28, 0.02, 0.82), "Mat_GalvMetal", s, bevel=0.008)
    add_box(f"{name}_BasinR", (0.48, 0.46, 0.08), (0.28, 0.02, 0.82), "Mat_GalvMetal", s, bevel=0.008)
    add_box(f"{name}_Splash", (1.28, 0.06, 0.24), (0.0, -0.33, 0.94), "Mat_ShelfWhite", s, bevel=0.006)
    add_tube(f"{name}_Faucet", [(0.0, -0.26, 0.84), (0.0, -0.24, 1.12), (0.0, -0.06, 1.16), (0.0, 0.0, 1.06)], 0.016, "Mat_Chrome", s)
    add_box(f"{name}_Toe", (1.24, 0.64, 0.08), (0.0, 0.02, 0.04), "Mat_RubberBlack", s, bevel=0.004)
    register_prop("lab_sink_unit", name, loc)


def build_tall_cabinet(name: str, loc, rot_z=0.0) -> None:
    c = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Body", (1.06, 0.56, 2.02), (0.0, 0.0, 1.01), "Mat_BenchBodyGrey", c, bevel=0.01)
    add_box(f"{name}_DoorL", (0.50, 0.025, 1.92), (-0.26, 0.285, 1.01), "Mat_BenchDrawerDark", c, bevel=0.005)
    add_box(f"{name}_DoorR", (0.50, 0.025, 1.92), (0.26, 0.285, 1.01), "Mat_BenchDrawerDark", c, bevel=0.005)
    add_box(f"{name}_HndL", (0.022, 0.025, 0.16), (-0.06, 0.305, 1.08), "Mat_Chrome", c, bevel=0.003)
    add_box(f"{name}_HndR", (0.022, 0.025, 0.16), (0.06, 0.305, 1.08), "Mat_Chrome", c, bevel=0.003)
    register_prop("tall_storage_cabinet", name, loc)


def build_wall_cabinet(name: str, loc, rot_z=0.0) -> None:
    c = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Back", (1.65, 0.03, 0.62), (0.0, -0.17, 0.0), "Mat_ShelfWhite", c, bevel=0.005)
    add_box(f"{name}_Top", (1.65, 0.36, 0.035), (0.0, 0.0, 0.29), "Mat_ShelfWhite", c, bevel=0.005)
    add_box(f"{name}_Bot", (1.65, 0.36, 0.035), (0.0, 0.0, -0.29), "Mat_ShelfWhite", c, bevel=0.005)
    add_box(f"{name}_Mid", (1.65, 0.34, 0.028), (0.0, 0.0, 0.0), "Mat_ShelfWhite", c, bevel=0.004)
    for sx in (-0.81, -0.27, 0.27, 0.81):
        add_box(f"{name}_Div_{sx:.2f}", (0.03, 0.36, 0.62), (sx, 0.0, 0.0), "Mat_ShelfWhite", c, bevel=0.004)
    register_prop("wall_mounted_cabinet", name, loc)


def build_open_rack(name: str, loc, rot_z=0.0) -> None:
    r = add_empty(name, loc, (0.0, 0.0, rot_z))
    w, d, h = 1.05, 0.42, 1.85
    for sx in (-1, 1):
        for sy in (-1, 1):
            add_box(f"{name}_Post_{sx}_{sy}", (0.04, 0.04, h), (sx * (w * 0.5 - 0.02), sy * (d * 0.5 - 0.02), h * 0.5), "Mat_ShelfWhite", r, bevel=0.004)
    for k, sz in enumerate([0.14, 0.62, 1.10, 1.56]):
        add_box(f"{name}_Sh_{k}", (w, d, 0.032), (0.0, 0.0, sz), "Mat_ShelfWhite", r, bevel=0.004)
    register_prop("freestanding_shelf_rack", name, loc)


# --- CHAIRS & STOOLS ---
def build_folding_chair(name: str, loc, rot_z=0.0) -> None:
    c = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Seat", (0.44, 0.42, 0.04), (0.0, 0.0, 0.46), "Mat_ChairSlate", c, bevel=0.014)
    add_box(f"{name}_Back", (0.44, 0.04, 0.30), (0.0, -0.20, 0.74), "Mat_ChairSlate", c, bevel=0.014, rot=(0.14, 0.0, 0.0))
    for sx in (-0.19, 0.19):
        add_cyl(f"{name}_FLeg_{sx:.2f}", 0.013, 0.52, (sx, 0.14, 0.24), "Mat_DarkSteel", c, segs=10, rot=(-0.22, 0.0, 0.0))
        add_cyl(f"{name}_BLeg_{sx:.2f}", 0.013, 0.86, (sx, -0.14, 0.40), "Mat_DarkSteel", c, segs=10, rot=(0.18, 0.0, 0.0))
    register_prop("lab_folding_chair", name, loc)


def build_swivel_stool(name: str, loc) -> None:
    s = add_empty(name, loc)
    add_cyl(f"{name}_Seat", 0.19, 0.065, (0.0, 0.0, 0.56), "Mat_InstrumentBlue", s, segs=22)
    add_cyl(f"{name}_Col", 0.026, 0.46, (0.0, 0.0, 0.31), "Mat_DarkSteel", s, segs=14)
    add_cyl(f"{name}_Foot", 0.18, 0.018, (0.0, 0.0, 0.20), "Mat_Chrome", s, segs=20)
    for i in range(5):
        a = i * 2.0 * math.pi / 5.0
        add_box(f"{name}_Leg_{i}", (0.28, 0.032, 0.028), (math.cos(a) * 0.14, math.sin(a) * 0.14, 0.065), "Mat_DarkSteel", s, bevel=0.005, rot=(0.0, 0.0, a))
        add_cyl(f"{name}_Wheel_{i}", 0.026, 0.026, (math.cos(a) * 0.27, math.sin(a) * 0.27, 0.026), "Mat_RubberBlack", s, segs=12, rot=(math.pi * 0.5, 0.0, a))
    register_prop("lab_swivel_stool", name, loc)


def build_wood_chair(name: str, loc, rot_z=0.0) -> None:
    c = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Seat", (0.42, 0.40, 0.03), (0.0, 0.0, 0.45), "Mat_Wood", c, bevel=0.008)
    add_box(f"{name}_Back", (0.42, 0.026, 0.24), (0.0, -0.19, 0.72), "Mat_Wood", c, bevel=0.008, rot=(0.10, 0.0, 0.0))
    for sx in (-0.18, 0.18):
        for sy in (-0.17, 0.17):
            add_cyl(f"{name}_Leg_{sx:.2f}_{sy:.2f}", 0.013, 0.45, (sx, sy, 0.225), "Mat_DarkSteel", c, segs=10)
        add_cyl(f"{name}_Post_{sx:.2f}", 0.012, 0.36, (sx, -0.18, 0.62), "Mat_DarkSteel", c, segs=10, rot=(0.10, 0.0, 0.0))
    register_prop("wooden_student_chair", name, loc)


# --- GLASSWARE & INSTRUMENTS ---
def build_rbf(name: str, loc, radius=0.085, neck_h=0.11, liq_mat="Mat_LiquidPurple", parent=None, scale=1.0) -> bpy.types.Object:
    f = add_empty(name, loc)
    if parent:
        f.parent = parent
    r = radius * scale
    nh = neck_h * scale
    prof = [(r * 0.38, 0.0)]
    for i in range(1, 12):
        ang = -math.pi * 0.42 + (i / 11.0) * math.pi * 0.84
        pr = max(r * 0.30, math.cos(ang) * r)
        pz = r + math.sin(ang) * r
        prof.append((pr, pz))
    nr = r * 0.28
    prof += [(nr, r * 1.92), (nr, r * 1.92 + nh), (nr * 1.24, r * 1.92 + nh + 0.012)]
    add_lathe(f"{name}_Glass", prof, "Mat_Glass", f, segs=22)

    # Liquid inner sphere slice
    if liq_mat:
        lprof = [(r * 0.32, 0.008)]
        for i in range(1, 8):
            ang = -math.pi * 0.40 + (i / 7.0) * math.pi * 0.46
            lprof.append((max(r * 0.25, math.cos(ang) * r * 0.89), r + math.sin(ang) * r * 0.89))
        lprof.append((0.002, r * 1.15))
        add_lathe(f"{name}_Liquid", lprof, liq_mat, f, segs=18)
    register_prop("round_bottom_flask", name, loc)
    return f


def build_erlenmeyer(name: str, loc, liq_mat="Mat_LiquidMint", parent=None, scale=1.0) -> None:
    f = add_empty(name, loc)
    if parent:
        f.parent = parent
    prof = [
        (0.068 * scale, 0.0), (0.072 * scale, 0.015 * scale),
        (0.025 * scale, 0.14 * scale), (0.024 * scale, 0.21 * scale),
        (0.030 * scale, 0.22 * scale),
    ]
    add_lathe(f"{name}_Glass", prof, "Mat_Glass", f, segs=20)
    if liq_mat:
        lprof = [(0.062 * scale, 0.006 * scale), (0.042 * scale, 0.075 * scale), (0.002, 0.075 * scale)]
        add_lathe(f"{name}_Liquid", lprof, liq_mat, f, segs=16)
    register_prop("erlenmeyer_flask", name, loc)


def build_reagent_bottle(name: str, loc, amber=False, cap_mat="Mat_TrayBlue", parent=None, scale=1.0) -> None:
    b = add_empty(name, loc)
    if parent:
        b.parent = parent
    mat = "Mat_AmberGlass" if amber else "Mat_Glass"
    prof = [
        (0.045 * scale, 0.0), (0.048 * scale, 0.01 * scale),
        (0.048 * scale, 0.14 * scale), (0.024 * scale, 0.18 * scale),
        (0.024 * scale, 0.21 * scale),
    ]
    add_lathe(f"{name}_Body", prof, mat, b, segs=18)
    add_cyl(f"{name}_Cap", 0.027 * scale, 0.028 * scale, (0.0, 0.0, 0.215 * scale), cap_mat, b, segs=16)
    if not amber:
        add_cyl(f"{name}_Liq", 0.040 * scale, 0.09 * scale, (0.0, 0.0, 0.055 * scale), "Mat_LiquidMint", b, segs=14)
    register_prop("reagent_bottle_amber" if amber else "reagent_bottle_clear", name, loc)


def build_wash_bottle(name: str, loc, parent=None) -> None:
    w = add_empty(name, loc)
    if parent:
        w.parent = parent
    add_cyl(f"{name}_Body", 0.042, 0.15, (0.0, 0.0, 0.075), "Mat_PlasticTranslucent", w, segs=16)
    add_cyl(f"{name}_Cap", 0.022, 0.026, (0.0, 0.0, 0.16), "Mat_TrayRed", w, segs=14)
    add_tube(f"{name}_Straw", [(0.0, 0.0, 0.17), (0.0, 0.0, 0.23), (0.045, 0.0, 0.25), (0.075, 0.0, 0.22)], 0.005, "Mat_PlasticWhite", w)
    register_prop("wash_bottle", name, loc)


def build_beaker(name: str, loc, liq_mat="Mat_LiquidBlue", parent=None) -> None:
    b = add_empty(name, loc)
    if parent:
        b.parent = parent
    prof = [(0.052, 0.0), (0.054, 0.01), (0.054, 0.14), (0.058, 0.148)]
    add_lathe(f"{name}_Glass", prof, "Mat_Glass", b, segs=20)
    if liq_mat:
        add_cyl(f"{name}_Liq", 0.047, 0.085, (0.0, 0.0, 0.048), liq_mat, b, segs=16)
    register_prop("glass_beaker_grad", name, loc)


def build_hotplate(name: str, loc, rot_z=0.0, wide=True, parent=None) -> bpy.types.Object:
    h = add_empty(name, loc, (0.0, 0.0, rot_z))
    if parent:
        h.parent = parent
    w = 0.56 if wide else 0.34
    d = 0.38 if wide else 0.30
    add_box(f"{name}_Base", (w, d, 0.095), (0.0, 0.0, 0.0475), "Mat_InstrumentBlue", h, bevel=0.012)
    add_box(f"{name}_Plate", (w - 0.08, d - 0.08, 0.016), (0.0, -0.02, 0.102), "Mat_PlasticWhite", h, bevel=0.004)
    # Angled front panel with LCD readout
    add_box(f"{name}_Front", (w - 0.04, 0.02, 0.065), (0.0, d * 0.5 - 0.004, 0.045), "Mat_InstrumentLightBlue", h, bevel=0.004, rot=(0.35, 0.0, 0.0))
    add_quad_image(f"{name}_LCD", 0.14, 0.052, (-0.02, d * 0.5 + 0.011, 0.048), (0.35, 0.0, math.pi), "Mat_InstrumentLCD", h)
    # Red power switch & rotary knob
    add_box(f"{name}_Switch", (0.032, 0.018, 0.022), (-w * 0.34, d * 0.5 + 0.008, 0.045), "Mat_SwitchRed", h, bevel=0.003, rot=(0.35, 0.0, 0.0))
    add_cyl(f"{name}_Knob", 0.024, 0.022, (w * 0.30, d * 0.5 + 0.012, 0.045), "Mat_DarkSteel", h, segs=16, rot=(math.pi * 0.5 + 0.35, 0.0, 0.0))
    add_cyl(f"{name}_LED", 0.009, 0.012, (w * 0.18, d * 0.5 + 0.009, 0.045), "Mat_LedGreen", h, segs=10, rot=(math.pi * 0.5 + 0.35, 0.0, 0.0))
    register_prop("deep_blue_hotplate", name, loc)
    return h


def build_keypad(name: str, loc, rot_z=0.0, parent=None) -> None:
    k = add_empty(name, loc, (0.0, 0.0, rot_z))
    if parent:
        k.parent = parent
    add_box(f"{name}_Body", (0.14, 0.16, 0.095), (0.0, 0.0, 0.048), "Mat_InstrumentBlue", k, bevel=0.01)
    for r in range(4):
        for c in range(3):
            add_box(f"{name}_Key_{r}_{c}", (0.028, 0.026, 0.014), (-0.036 + c * 0.036, -0.04 + r * 0.032, 0.098), "Mat_PlasticWhite", k, bevel=0.003, rot=(0.24, 0.0, 0.0))
    register_prop("blue_numeric_keypad", name, loc)


def build_clamp_stand(name: str, loc, height=0.58, parent=None) -> bpy.types.Object:
    s = add_empty(name, loc)
    if parent:
        s.parent = parent
    add_box(f"{name}_Base", (0.18, 0.24, 0.02), (0.0, 0.0, 0.01), "Mat_DarkSteel", s, bevel=0.004)
    add_cyl(f"{name}_Rod", 0.008, height, (0.0, -0.07, height * 0.5 + 0.01), "Mat_Chrome", s, segs=12)
    add_box(f"{name}_Clamp", (0.035, 0.14, 0.024), (0.0, 0.0, height * 0.68), "Mat_DarkSteel", s, bevel=0.004)
    register_prop("retort_clamp_stand", name, loc)
    return s


def build_test_tube_rack(name: str, loc, rot_z=0.0, parent=None) -> None:
    t = add_empty(name, loc, (0.0, 0.0, rot_z))
    if parent:
        t.parent = parent
    add_box(f"{name}_Bot", (0.28, 0.085, 0.016), (0.0, 0.0, 0.008), "Mat_InstrumentBlue", t, bevel=0.004)
    add_box(f"{name}_Top", (0.28, 0.085, 0.016), (0.0, 0.0, 0.10), "Mat_InstrumentBlue", t, bevel=0.004)
    for sx in (-0.125, 0.125):
        add_box(f"{name}_Side_{sx:.2f}", (0.016, 0.085, 0.10), (sx, 0.0, 0.055), "Mat_InstrumentBlue", t, bevel=0.003)
    liqs = ["Mat_LiquidPurple", "Mat_LiquidPink", "Mat_LiquidBlue", "Mat_LiquidMint", "Mat_LiquidPurple"]
    for i, lx in enumerate([-0.088, -0.044, 0.0, 0.044, 0.088]):
        add_cyl(f"{name}_Tube_{i}", 0.011, 0.16, (lx, 0.0, 0.092), "Mat_Glass", t, segs=12)
        add_cyl(f"{name}_Liq_{i}", 0.0085, 0.075, (lx, 0.0, 0.056), liqs[i], t, segs=10)
    register_prop("test_tube_rack", name, loc)


def build_microscope(name: str, loc, rot_z=0.0) -> None:
    m = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Base", (0.18, 0.24, 0.045), (0.0, 0.0, 0.0225), "Mat_PlasticWhite", m, bevel=0.008)
    add_box(f"{name}_Arm", (0.048, 0.07, 0.26), (0.0, -0.08, 0.17), "Mat_PlasticWhite", m, bevel=0.008, rot=(-0.22, 0.0, 0.0))
    add_box(f"{name}_Stage", (0.14, 0.14, 0.018), (0.0, 0.03, 0.13), "Mat_DarkSteel", m, bevel=0.004)
    add_cyl(f"{name}_Turret", 0.035, 0.04, (0.0, 0.02, 0.22), "Mat_Chrome", m, segs=16)
    add_cyl(f"{name}_EyeL", 0.018, 0.11, (-0.026, 0.03, 0.34), "Mat_DarkSteel", m, segs=14, rot=(0.55, 0.0, 0.0))
    add_cyl(f"{name}_EyeR", 0.018, 0.11, (0.026, 0.03, 0.34), "Mat_DarkSteel", m, segs=14, rot=(0.55, 0.0, 0.0))
    register_prop("compound_microscope", name, loc)


def build_tray(name: str, loc, mat_name="Mat_TrayRed", rot_z=0.0) -> None:
    t = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Tray", (0.28, 0.22, 0.09), (0.0, 0.0, 0.045), mat_name, t, bevel=0.008)
    register_prop("storage_tray_bin", name, loc)


def build_box_prop(name: str, size, loc, rot_z=0.0) -> None:
    add_box(name, size, (loc[0], loc[1], loc[2] + size[2] * 0.5), "Mat_Cardboard", bevel=0.008, rot=(0.0, 0.0, rot_z))
    register_prop("cardboard_shipping_box", name, loc)


def build_jerrycan(name: str, loc, rot_z=0.0) -> None:
    j = add_empty(name, loc, (0.0, 0.0, rot_z))
    add_box(f"{name}_Body", (0.22, 0.15, 0.32), (0.0, 0.0, 0.16), "Mat_PlasticTranslucent", j, bevel=0.025)
    add_cyl(f"{name}_Cap", 0.028, 0.032, (0.06, 0.0, 0.33), "Mat_TrayRed", j, segs=14)
    register_prop("chemical_jerrycan", name, loc)


def build_trash_bin(name: str, loc) -> None:
    t = add_empty(name, loc)
    add_cyl(f"{name}_Bin", 0.18, 0.42, (0.0, 0.0, 0.21), "Mat_DarkSteel", t, segs=18)
    add_cyl(f"{name}_Bag", 0.19, 0.10, (0.0, 0.0, 0.40), "Mat_TrashBlue", t, segs=18)
    register_prop("trash_bin_bag", name, loc)


def build_hero_apparatus(bench_loc: tuple[float, float, float]) -> None:
    """Rich multi-flask deep-blue reaction setup facing the center of the room."""
    bx, by, bz = bench_loc
    # Rotate +pi/2 so local +Y (hotplate LCDs/buttons) faces -X (room center)!
    root = add_empty("HeroGlasswareCluster", (bx, by, BENCH_H), (0.0, 0.0, math.pi * 0.5))
    build_hotplate("HeroHotplate_Left", (-0.52, 0.08, 0.0), rot_z=0.0, wide=False, parent=root)
    build_hotplate("HeroHotplate_Right", (0.22, 0.08, 0.0), rot_z=0.0, wide=True, parent=root)
    build_keypad("HeroKeypad", (0.72, 0.14, 0.0), rot_z=-0.18, parent=root)

    # Swirling purple, pink, and blue round-bottom flasks
    build_rbf("HeroFlask_Purple", (-0.52, 0.08, 0.11), radius=0.105, neck_h=0.13, liq_mat="Mat_LiquidPurple", parent=root)
    build_rbf("HeroFlask_PinkA", (0.02, 0.07, 0.11), radius=0.090, neck_h=0.11, liq_mat="Mat_LiquidPink", parent=root)
    build_rbf("HeroFlask_PinkB", (0.36, 0.08, 0.11), radius=0.090, neck_h=0.11, liq_mat="Mat_LiquidPink", parent=root)
    build_rbf("HeroFlask_Blue", (0.64, -0.06, 0.0), radius=0.074, neck_h=0.09, liq_mat="Mat_LiquidBlue", parent=root)
    build_rbf("HeroFlask_SmallPurple", (0.84, -0.02, 0.0), radius=0.064, neck_h=0.08, liq_mat="Mat_LiquidPurple", parent=root)

    # Support clamp stand + funnel + curved translucent tubing
    build_clamp_stand("HeroClampStand", (0.18, -0.14, 0.0), height=0.66, parent=root)
    add_lathe("HeroFunnel", [(0.012, 0.0), (0.012, 0.06), (0.062, 0.14), (0.066, 0.15)], "Mat_FunnelYellow", root, segs=18, loc=(0.44, -0.12, 0.34))
    register_prop("glass_funnel", "HeroFunnel", (bx, by, BENCH_H + 0.34))

    add_tube("HeroTube_A", [(-0.52, 0.08, 0.44), (-0.42, 0.04, 0.58), (-0.12, -0.02, 0.54), (0.02, 0.07, 0.39)], 0.012, "Mat_GlassTubing", root)
    add_tube("HeroTube_B", [(0.02, 0.07, 0.39), (0.14, -0.04, 0.52), (0.28, -0.04, 0.50), (0.36, 0.08, 0.39)], 0.011, "Mat_GlassTubing", root)
    add_tube("HeroTube_C", [(0.36, 0.08, 0.39), (0.44, -0.06, 0.52), (0.44, -0.12, 0.48)], 0.010, "Mat_GlassTubing", root)
    register_prop("curved_glass_tubing", "HeroTube_A", (bx, by, BENCH_H + 0.5))
    register_prop("curved_glass_tubing", "HeroTube_B", (bx, by, BENCH_H + 0.5))
    register_prop("curved_glass_tubing", "HeroTube_C", (bx, by, BENCH_H + 0.5))


def build_wall_graphics() -> None:
    hw, hd = ROOM_W * 0.5, ROOM_D * 0.5
    # 1. Periodic Table on Back Wall (Y = -4.4 -> Godot Z = +4.4, raised clear of shock tube)
    pt = add_empty("PeriodicTableBoard", (0.2, -hd + 0.04, 2.08))
    add_box("PeriodicTable_Frame", (2.68, 0.05, 1.38), (0.0, 0.0, 0.0), "Mat_DarkSteel", pt, bevel=0.008)
    add_quad_image("PeriodicTable_Face", 2.58, 1.29, (0.0, 0.028, 0.0), (0.0, 0.0, math.pi), "Mat_PeriodicTable", pt)
    register_prop("periodic_table_board", "PeriodicTableBoard", (0.2, -hd + 0.04, 1.98))

    # 2. Green Chalkboard on Right Wall (X = -4.4 -> Godot X = -4.4, faces +X)
    cb = add_empty("ChalkboardPanel", (-hw + 0.04, -0.25, 1.62), (0.0, 0.0, -math.pi * 0.5))
    add_box("Chalkboard_Frame", (2.34, 0.05, 1.34), (0.0, 0.0, 0.0), "Mat_Wood", cb, bevel=0.01)
    add_quad_image("Chalkboard_Face", 2.20, 1.22, (0.0, 0.028, 0.0), (0.0, 0.0, math.pi), "Mat_Chalkboard", cb)
    add_box("Chalkboard_Tray", (2.10, 0.09, 0.03), (0.0, 0.055, -0.66), "Mat_Wood", cb, bevel=0.005)
    add_cyl("Chalk_A", 0.007, 0.075, (-0.35, 0.06, -0.635), "Mat_PlasticWhite", cb, segs=8, rot=(0.0, math.pi * 0.5, 0.1))
    add_cyl("Chalk_B", 0.007, 0.065, (-0.22, 0.06, -0.635), "Mat_TrayYellow", cb, segs=8, rot=(0.0, math.pi * 0.5, -0.2))
    register_prop("chalkboard_panel", "ChalkboardPanel", (-hw + 0.04, -0.25, 1.62))

    # 3. Yellow Caution Poster beside chalkboard on Right Wall
    p1 = add_empty("SafetyPoster_Caution", (-hw + 0.035, -1.92, 1.66), (0.0, 0.0, -math.pi * 0.5))
    add_quad_image("Caution_Face", 0.56, 0.75, (0.0, 0.01, 0.0), (0.0, 0.0, math.pi), "Mat_PosterCaution", p1)
    register_prop("safety_poster_caution", "SafetyPoster_Caution", (-hw + 0.04, -1.92, 1.66))

    # 4. Wafting Poster & Framed Schematic Poster on Left Wall (X = +4.4)
    p2 = add_empty("SafetyPoster_Waft", (hw - 0.035, 0.25, 1.72), (0.0, 0.0, math.pi * 0.5))
    add_quad_image("Waft_Face", 0.62, 0.82, (0.0, 0.01, 0.0), (0.0, 0.0, math.pi), "Mat_PosterWaft", p2)
    register_prop("safety_poster_waft", "SafetyPoster_Waft", (hw - 0.04, 0.25, 1.72))

    p3 = add_empty("SafetyPoster_Schematic", (hw - 0.035, -0.78, 1.72), (0.0, 0.0, math.pi * 0.5))
    add_quad_image("Schematic_Face", 0.64, 0.85, (0.0, 0.01, 0.0), (0.0, 0.0, math.pi), "Mat_PosterSchematic", p3)
    register_prop("safety_poster_schematic", "SafetyPoster_Schematic", (hw - 0.04, -0.78, 1.72))

    # 5. Analog wall clock on Right upper wall (clear above UpperWallCabinet_Right top at Z=2.36)
    clk = add_empty("WallClock_Lab", (-hw + 0.05, 2.05, 2.74), (0.0, 0.0, -math.pi * 0.5))
    add_cyl("Clock_Rim", 0.20, 0.045, (0.0, 0.0, 0.0), "Mat_DarkSteel", clk, segs=24, rot=(math.pi * 0.5, 0.0, 0.0))
    add_cyl("Clock_Face", 0.175, 0.048, (0.0, 0.004, 0.0), "Mat_PlasticWhite", clk, segs=24, rot=(math.pi * 0.5, 0.0, 0.0))
    add_box("Clock_Hr", (0.012, 0.012, 0.095), (0.0, 0.032, 0.035), "Mat_RubberBlack", clk, bevel=0.002, rot=(0.0, 0.6, 0.0))
    add_box("Clock_Min", (0.009, 0.012, 0.13), (0.0, 0.035, 0.045), "Mat_RubberBlack", clk, bevel=0.002, rot=(0.0, -0.9, 0.0))
    register_prop("wall_clock_lab", "WallClock_Lab", (-hw + 0.05, 2.05, 2.74))


def build_furniture_and_clutter() -> None:
    # === HERO BENCH (foreground-left from entry, rotated +pi/2 so open front faces room center!) ===
    build_lab_bench("HeroBench_Main", (2.25, 0.55, 0.0), rot_z=math.pi * 0.5, width=2.40, depth=0.88, has_riser=True)
    build_hero_apparatus((2.25, 0.55, 0.0))

    # === CENTRAL ISLAND (Shock-tube bench area — centered directly under ShockTubeReactionVessel!) ===
    build_lab_bench("CentralIsland_Bench", (0.0, 0.0, 0.0), rot_z=0.0, width=2.40, depth=0.96, has_riser=False)

    # === BACK WALL BENCHES (Y = -3.88 -> Godot Z = +3.88) ===
    build_lab_bench("BackBench_Left", (1.65, -3.86, 0.0), rot_z=0.0, width=2.0, depth=0.78, has_riser=True)
    build_lab_bench("BackBench_Right", (-0.85, -3.86, 0.0), rot_z=0.0, width=2.0, depth=0.78, has_riser=True, red_cab=True)

    # === RIGHT WALL BENCH (blue chemical-resistant top under chalkboard, Godot X = -3.86) ===
    build_lab_bench("RightBench_Blue", (-3.86, -0.25, 0.0), rot_z=math.pi * 0.5, width=2.40, depth=0.78, has_riser=False, blue_top=True)
    # Sink unit beside blue bench
    build_sink_unit("RightSink_Unit", (-3.86, 1.85, 0.0), rot_z=math.pi * 0.5)

    # === SIDE BENCH (behind hero bench for microscope & reagents) ===
    build_lab_bench("LeftBackBench_Red", (3.86, -2.05, 0.0), rot_z=-math.pi * 0.5, width=1.95, depth=0.76, has_riser=False, red_cab=True)

    # === TALL STORAGE CABINET & OPEN SHELVING RACK ===
    build_tall_cabinet("TallCabinet_BackRight", (-2.65, -3.96, 0.0), rot_z=0.0)
    build_open_rack("OpenRack_BackLeft", (3.45, -3.96, 0.0), rot_z=0.0)
    build_wall_cabinet("UpperWallCabinet_Right", (-4.18, 2.05, 2.05), rot_z=math.pi * 0.5)

    # === CHAIRS & STOOLS ===
    build_folding_chair("Chair_Hero", (1.18, 0.95, 0.0), rot_z=-0.95)
    build_folding_chair("Chair_Right", (-2.85, -0.55, 0.0), rot_z=1.35)
    build_wood_chair("WoodChair_Back", (2.82, -2.35, 0.0), rot_z=-2.1)
    build_swivel_stool("Stool_IslandL", (0.72, 0.25, 0.0))
    build_swivel_stool("Stool_IslandR", (-0.75, 0.25, 0.0))
    build_swivel_stool("Stool_Back", (-0.85, -2.95, 0.0))

    # === LEANING WOOD PLANK (classic subtle studio detail near back corner) ===
    add_box("WoodPlank_Leaning", (0.19, 0.032, 1.62), (-1.92, -4.18, 0.80), "Mat_Wood", bevel=0.006, rot=(-0.10, 0.0, 0.06))
    register_prop("wood_plank_leaning", "WoodPlank_Leaning", (-1.92, -4.18, 0.80))

    # === CARDBOARD BOXES, JERRYCANS & TRASH BIN ===
    build_box_prop("CardboardBox_BackA", (0.48, 0.36, 0.38), (-2.65, -3.88, 2.02), rot_z=0.05)  # on top of tall cabinet
    build_box_prop("CardboardBox_FloorA", (0.46, 0.38, 0.34), (-1.58, -3.55, 0.0), rot_z=0.14)
    build_box_prop("CardboardBox_FloorB", (0.42, 0.34, 0.30), (3.62, -3.15, 0.0), rot_z=-0.22)
    build_box_prop("CardboardBox_FloorC", (0.38, 0.36, 0.28), (3.72, 2.45, 0.0), rot_z=0.08)
    build_jerrycan("Jerrycan_A", (3.65, -3.12, 0.30), rot_z=0.35)
    build_jerrycan("Jerrycan_B", (-3.78, 1.15, 0.0), rot_z=-0.4)
    build_trash_bin("TrashBin_Right", (-3.55, 2.82, 0.0))

    # === MICROSCOPE, CLIPBOARD, BLUE-TOP BENCH GLASSWARE ===
    build_microscope("Microscope_Side", (3.82, -1.78, BENCH_H), rot_z=-1.35)
    build_wash_bottle("WashBottle_Micro", (3.88, -2.55, BENCH_H))
    add_box("Clipboard_Base", (0.24, 0.32, 0.012), (-3.72, -0.82, BENCH_H + 0.006), "Mat_DarkSteel", bevel=0.003, rot=(0.0, 0.0, 0.22))
    add_quad_image("Clipboard_Sheet", 0.21, 0.28, (-3.72, -0.82, BENCH_H + 0.0125), (math.pi * 0.5, 0.0, 0.22), "Mat_Notepad")
    register_prop("clipboard_notepad", "Clipboard_Base", (-3.72, -0.82, BENCH_H))

    # Blue-top right bench apparatus
    build_hotplate("RightBench_Hotplate", (-3.84, 0.25, BENCH_H), rot_z=math.pi * 0.5, wide=False)
    build_rbf("RightBench_BlueFlask", (-3.84, 0.25, BENCH_H + 0.11), radius=0.082, neck_h=0.10, liq_mat="Mat_LiquidBlue")
    build_reagent_bottle("RightReagent_A", (-3.92, -0.20, BENCH_H), amber=False, cap_mat="Mat_TrayBlue")
    build_reagent_bottle("RightReagent_B", (-3.78, -0.34, BENCH_H), amber=True, cap_mat="Mat_TrayRed")
    build_test_tube_rack("RightBench_TubeRack", (-3.78, 0.62, BENCH_H), rot_z=math.pi * 0.5)

    # Sink glassware
    build_rbf("SinkFlask_Mint", (-3.84, 1.65, 0.86), radius=0.072, neck_h=0.09, liq_mat="Mat_LiquidMint")
    build_wash_bottle("WashBottle_Sink", (-3.92, 2.18, 0.82))

    # === OPEN SHELVING RACK TRAYS & BOTTLES ===
    tray_specs = [
        ((3.22, -3.96, 1.576), "Mat_TrayRed"), ((3.68, -3.96, 1.576), "Mat_TrayRed"),
        ((3.22, -3.96, 1.116), "Mat_TrayBlue"), ((3.68, -3.96, 1.116), "Mat_TrayYellow"),
        ((3.22, -3.96, 0.636), "Mat_TrayYellow"), ((3.68, -3.96, 0.636), "Mat_TrayRed"),
        ((3.45, -3.96, 0.156), "Mat_TrayBlue"),
    ]
    for i, (pos, mat) in enumerate(tray_specs):
        build_tray(f"RackTray_{i}", pos, mat_name=mat)

    # === BACK BENCH SHELVES & WORKTOP GLASSWARE ===
    for i, bx in enumerate([1.05, 1.35, 1.68, 2.02, 2.32]):
        build_reagent_bottle(f"BackL_Bot_{i}", (bx, -3.96, BENCH_H + 0.48), amber=(i % 2 == 0), cap_mat="Mat_TrayBlue" if i % 2 else "Mat_TrayRed")
    for i, bx in enumerate([-1.42, -1.08, -0.72, -0.35]):
        build_reagent_bottle(f"BackR_Bot_{i}", (bx, -3.96, BENCH_H + 0.48), amber=(i % 2 == 1), cap_mat="Mat_TrayYellow" if i % 2 else "Mat_TrayBlue")
    build_erlenmeyer("BackL_Erl_A", (1.28, -3.72, BENCH_H), liq_mat="Mat_LiquidPurple")
    build_erlenmeyer("BackL_Erl_B", (1.56, -3.68, BENCH_H), liq_mat="Mat_LiquidPink", scale=0.85)
    build_beaker("BackL_Beaker", (1.92, -3.74, BENCH_H), liq_mat="Mat_LiquidBlue")
    build_test_tube_rack("BackL_TubeRack", (2.25, -3.72, BENCH_H))
    build_hotplate("BackR_Hotplate", (-0.85, -3.78, BENCH_H), wide=False)
    build_rbf("BackR_Flask", (-0.85, -3.78, BENCH_H + 0.11), radius=0.075, neck_h=0.09, liq_mat="Mat_LiquidPink")
    build_wash_bottle("BackR_Wash", (-0.28, -3.74, BENCH_H))
    build_beaker("BackR_Beaker", (-1.38, -3.72, BENCH_H), liq_mat="Mat_LiquidMint")

    # Hero bench overhead shelf clutter (cleanly seated on shelves at BENCH_H+0.476 and +0.876, X=2.25+0.26=2.51)
    build_reagent_bottle("HeroShelf_BotA", (2.51, 0.12, BENCH_H + 0.476), amber=False, cap_mat="Mat_TrayRed", scale=0.92)
    build_reagent_bottle("HeroShelf_BotB", (2.51, 0.34, BENCH_H + 0.476), amber=True, cap_mat="Mat_TrayBlue", scale=0.92)
    build_erlenmeyer("HeroShelf_Erl", (2.51, 0.85, BENCH_H + 0.476), liq_mat="Mat_LiquidBlue", scale=0.9)
    build_tray("HeroShelf_TrayA", (2.51, 1.25, BENCH_H + 0.476), mat_name="Mat_TrayBlue", rot_z=math.pi * 0.5)
    build_tray("HeroShelf_TrayB", (2.51, 0.25, BENCH_H + 0.876), mat_name="Mat_TrayYellow", rot_z=math.pi * 0.5)
    build_tray("HeroShelf_TrayC", (2.51, 0.82, BENCH_H + 0.876), mat_name="Mat_TrayRed", rot_z=math.pi * 0.5)

    # Upper wall cabinet contents on right wall
    build_tray("WallCab_TrayA", (-4.18, 1.52, 1.78), mat_name="Mat_TrayYellow", rot_z=math.pi * 0.5)
    build_tray("WallCab_TrayB", (-4.18, 2.05, 1.78), mat_name="Mat_TrayBlue", rot_z=math.pi * 0.5)
    build_reagent_bottle("WallCab_Bot", (-4.18, 2.55, 2.064), amber=False, cap_mat="Mat_TrayRed")

    # Small corner accent props on central island ends (leaving middle clean for shock tube!)
    build_beaker("Island_BeakerA", (-0.98, -0.22, BENCH_H), liq_mat="Mat_LiquidBlue")
    build_erlenmeyer("Island_ErlB", (0.98, -0.22, BENCH_H), liq_mat="Mat_LiquidPink", scale=0.88)
    build_wash_bottle("Island_Wash", (-0.98, 0.14, BENCH_H))


def export_glb_and_manifest() -> None:
    os.makedirs(SCRIPT_DIR, exist_ok=True)
    # Convert curve objects to meshes so glTF exports clean geometry
    bpy.ops.object.select_all(action="DESELECT")
    for obj in list(bpy.data.objects):
        if obj.type == "CURVE":
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.convert(target="MESH")
            obj.select_set(False)

    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
    )

    mesh_count = sum(1 for o in bpy.data.objects if o.type == "MESH")
    manifest = {
        "schema": "rigor-xr.antigravity-lab-manifest",
        "room_dimensions_m": {"width": ROOM_W, "depth": ROOM_D, "height": ROOM_H},
        "unique_model_types": len(MODEL_REGISTRY),
        "model_types": sorted(MODEL_REGISTRY),
        "placed_prop_count": len(PLACEMENTS),
        "exported_mesh_objects": mesh_count,
        "output_glb": os.path.relpath(OUT_GLB, REPO_ROOT).replace("\\", "/"),
        "placements": PLACEMENTS,
    }
    with open(OUT_MANIFEST, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2)
    print(f"EXPORTED {OUT_GLB} | unique_models={len(MODEL_REGISTRY)} placed_props={len(PLACEMENTS)} meshes={mesh_count}")
    if len(MODEL_REGISTRY) < 30:
        raise RuntimeError(f"Need >= 30 unique models, got {len(MODEL_REGISTRY)}")
    if len(PLACEMENTS) < 80:
        raise RuntimeError(f"Need >= 80 placed props, got {len(PLACEMENTS)}")


def main() -> None:
    reset_scene()
    init_materials()
    build_room_shell()
    build_wall_graphics()
    build_furniture_and_clutter()
    export_glb_and_manifest()


if __name__ == "__main__":
    main()
