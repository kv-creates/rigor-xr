"""Prepare optimized, real-scale GLB props from temps/ for RIGOR XR.

Originals in temps/ are never modified.
Produces:
  assets/models/props/microscope.glb
  assets/models/props/safety_glasses.glb
  assets/models/props/rubber_gloves_pair.glb
  assets/models/props/rubber_glove_left.glb
  assets/models/props/rubber_glove_right.glb
"""

from __future__ import annotations

import os
import bpy
import mathutils

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
REPO_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", "..", ".."))
TEMPS_DIR = os.path.join(REPO_ROOT, "temps")


def downscale_images(max_dim: int = 1024) -> None:
    for img in bpy.data.images:
        if img.type != "IMAGE" or img.size[0] == 0 or img.size[1] == 0:
            continue
        w, h = img.size[0], img.size[1]
        if w > max_dim or h > max_dim:
            scale = max_dim / float(max(w, h))
            nw, nh = max(64, int(round(w * scale))), max(64, int(round(h * scale)))
            try:
                img.scale(nw, nh)
                img.pack()
                print(f"  downscaled {img.name}: {w}x{h} -> {nw}x{nh}")
            except Exception as exc:
                print(f"  skip downscale {img.name}: {exc}")


def apply_modifiers(objs: list[bpy.types.Object]) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        if o.type != "MESH" or not o.modifiers:
            continue
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        for mod in list(o.modifiers):
            try:
                bpy.ops.object.modifier_apply(modifier=mod.name)
            except Exception:
                try:
                    o.modifiers.remove(mod)
                except Exception:
                    pass
        o.select_set(False)


def decimate_objs(objs: list[bpy.types.Object], ratio: float) -> None:
    if ratio >= 0.99:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        if o.type != "MESH":
            continue
        tris = sum(max(0, len(p.vertices) - 2) for p in o.data.polygons)
        if tris < 600:
            continue
        mod = o.modifiers.new(name="OptDecimate", type="DECIMATE")
        mod.ratio = ratio
        mod.use_collapse_triangulate = True
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier=mod.name)
        o.select_set(False)


def world_bbox(objs: list[bpy.types.Object]) -> tuple[mathutils.Vector, mathutils.Vector]:
    mn = mathutils.Vector((1e9, 1e9, 1e9))
    mx = mathutils.Vector((-1e9, -1e9, -1e9))
    for o in objs:
        if o.type != "MESH":
            continue
        for c in o.bound_box:
            w = o.matrix_world @ mathutils.Vector(c)
            mn.x = min(mn.x, w.x); mn.y = min(mn.y, w.y); mn.z = min(mn.z, w.z)
            mx.x = max(mx.x, w.x); mx.y = max(mx.y, w.y); mx.z = max(mx.z, w.z)
    return mn, mx


def normalize_root(objs: list[bpy.types.Object], target_dim: float, axis_idx: int, min_z_zero: bool = True) -> bpy.types.Object:
    bpy.ops.object.select_all(action="DESELECT")
    # Remove parenting while preserving world transform
    for o in objs:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    bpy.context.view_layer.update()
    mn, mx = world_bbox(objs)
    dims = mx - mn
    cur = max(dims[axis_idx], 1e-6)
    s = target_dim / cur
    center = mathutils.Vector(((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, mn.z if min_z_zero else (mn.z + mx.z) * 0.5))

    root = bpy.data.objects.new("PropRoot", None)
    bpy.context.collection.objects.link(root)
    for o in objs:
        o.parent = root
    root.scale = (s, s, s)
    root.location = -center * s
    bpy.context.view_layer.update()
    return root


def tri_count(objs: list[bpy.types.Object]) -> int:
    return sum(sum(max(0, len(p.vertices) - 2) for p in o.data.polygons) for o in objs if o.type == "MESH")


def export_selected(out_path: str) -> None:
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_materials="EXPORT",
        export_texcoords=True,
        export_normals=True,
        use_selection=False,
    )
    print(f"EXPORTED {out_path} ({os.path.getsize(out_path) // 1024} KB)")


def prepare_microscope() -> None:
    print("=== PREPARING MICROSCOPE ===")
    bpy.ops.wm.open_mainfile(filepath=os.path.join(TEMPS_DIR, "microscope.blend"))
    # Remove non-mesh helper objects (cameras/lights/etc.)
    for o in list(bpy.data.objects):
        if o.type not in ("MESH", "EMPTY"):
            bpy.data.objects.remove(o, do_unlink=True)
    # Remove huge HDR images so export stays compact
    for img in list(bpy.data.images):
        if img.name.endswith(".hdr") or img.name.endswith(".exr") or img.name == "Render Result":
            bpy.data.images.remove(img)
    # Remove stray default Cube / hidden helper meshes / boolean cutters from the source blend.
    keep_names = {"base", "body", "holder", "holder.001", "lenses", "light", "scope", "screw", "screw.001", "setscrew", "slider"}
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.lower() not in keep_names:
            bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    apply_modifiers(meshes)
    # Optimize high-poly subdivided meshes for Android OpenXR / real-time rendering.
    decimate_objs(meshes, ratio=0.26)
    downscale_images(1024)
    # Ensure materials have Principled BSDF compatible defaults
    normalize_root(meshes, target_dim=0.38, axis_idx=2, min_z_zero=True)
    mn, mx = world_bbox(meshes)
    print(f"  microscope tris={tri_count(meshes)} dims={tuple(round(v,3) for v in (mx-mn))} minZ={mn.z:.4f}")
    export_selected(os.path.join(SCRIPT_DIR, "microscope.glb"))


def prepare_safety_glasses() -> None:
    print("=== PREPARING SAFETY GLASSES ===")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(TEMPS_DIR, "eye_protection_glasses_cc_by_vinigor.glb"))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    decimate_objs(meshes, ratio=0.32)
    downscale_images(1024)
    # Width (X) = 0.155 m (real safety glasses width)
    normalize_root(meshes, target_dim=0.155, axis_idx=0, min_z_zero=True)
    mn, mx = world_bbox(meshes)
    print(f"  glasses tris={tri_count(meshes)} dims={tuple(round(v,3) for v in (mx-mn))} minZ={mn.z:.4f}")
    export_selected(os.path.join(SCRIPT_DIR, "safety_glasses.glb"))


def prepare_gloves() -> None:
    print("=== PREPARING RUBBER GLOVES (PAIR + LEFT + RIGHT) ===")
    source = os.path.join(TEMPS_DIR, "rubber_med_gloves_free_to_download_cc_by_KOMODOZ.glb")

    # 1. Pair pickup model
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=source)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    decimate_objs(meshes, ratio=0.45)
    downscale_images(1024)
    # Pair span along Y is ~35.93; single glove length is ~24.9 -> target pair max Y ≈ 0.34 m
    normalize_root(meshes, target_dim=0.34, axis_idx=1, min_z_zero=True)
    mn, mx = world_bbox(meshes)
    print(f"  gloves_pair tris={tri_count(meshes)} dims={tuple(round(v,3) for v in (mx-mn))} minZ={mn.z:.4f}")
    export_selected(os.path.join(SCRIPT_DIR, "rubber_gloves_pair.glb"))

    # 2. Individual Left & Right glove models (wrist/cuff centered at origin, length = 0.24 m)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=source)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    meshes.sort(key=lambda o: (o.matrix_world @ mathutils.Vector(o.bound_box[0])).x)
    print(f"  glove order (X): {[o.name for o in meshes]}")

    for idx, (side_name, out_name) in enumerate([("left", "rubber_glove_left.glb"), ("right", "rubber_glove_right.glb")]):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=source)
        all_m = [o for o in bpy.data.objects if o.type == "MESH"]
        all_m.sort(key=lambda o: (o.matrix_world @ mathutils.Vector(o.bound_box[0])).x)
        keep = all_m[idx]
        for o in all_m:
            if o != keep:
                bpy.data.objects.remove(o, do_unlink=True)
        decimate_objs([keep], ratio=0.45)
        downscale_images(1024)
        normalize_root([keep], target_dim=0.24, axis_idx=1, min_z_zero=False)
        mn, mx = world_bbox([keep])
        print(f"  glove_{side_name} tris={tri_count([keep])} dims={tuple(round(v,3) for v in (mx-mn))}")
        export_selected(os.path.join(SCRIPT_DIR, out_name))


def main() -> None:
    os.makedirs(SCRIPT_DIR, exist_ok=True)
    prepare_microscope()
    prepare_safety_glasses()
    prepare_gloves()


if __name__ == "__main__":
    main()
