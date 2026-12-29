#!/usr/bin/env python3
"""Build the furnished, original RIGOR: Afterhours Reaction Kinetics laboratory.

Run:
  blender --background --factory-startup --python-use-system-env \
    --python tools/blender/build_reaction_kinetics_lab.py -- \
    --output assets/models/reaction_kinetics/reaction_kinetics_lab.glb \
    --manifest assets/models/reaction_kinetics/reaction_kinetics_lab_manifest.json

The file is generated from original Blender Python geometry. No game screenshots,
third-party meshes, ripped assets or unclear-licence textures are used.
"""

from __future__ import annotations

import json
import math
import sys
from collections import Counter
from pathlib import Path

import bpy
from mathutils import Vector


ROOM_X = 12.0
ROOM_Y = 10.0
ROOM_Z = 4.0
ASSET_PREFIX = "RIGOR_"
ROOM_OBJECTS = []
MODEL_LIBRARY = {}
PLACEMENT_COUNTS = Counter()
MATERIALS = {}


def parse_args():
    raw = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    values = {"output": "reaction_kinetics_lab.glb", "manifest": "reaction_kinetics_lab_manifest.json"}
    index = 0
    while index < len(raw):
        if raw[index] in ("--output", "--manifest") and index + 1 < len(raw):
            values[raw[index][2:]] = raw[index + 1]
            index += 2
        else:
            index += 1
    return values


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for material in list(bpy.data.materials):
        bpy.data.materials.remove(material)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def make_material(name, color, metallic=0.0, roughness=0.55, transmission=0.0, alpha=1.0, emission=0.0):
    material = bpy.data.materials.new(name=ASSET_PREFIX + "MAT_" + name)
    material.diffuse_color = (*color, alpha)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, alpha)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    if "Transmission" in shader.inputs:
        shader.inputs["Transmission"].default_value = transmission
    if "Alpha" in shader.inputs:
        shader.inputs["Alpha"].default_value = alpha
    if "IOR" in shader.inputs:
        shader.inputs["IOR"].default_value = 1.46
    if emission > 0.0:
        if "Emission Color" in shader.inputs:
            shader.inputs["Emission Color"].default_value = (*color, 1.0)
        elif "Emission" in shader.inputs:
            shader.inputs["Emission"].default_value = (*color, 1.0)
        if "Emission Strength" in shader.inputs:
            shader.inputs["Emission Strength"].default_value = emission
    if alpha < 0.99:
        if hasattr(material, "surface_render_method"):
            material.surface_render_method = "DITHERED"
        elif hasattr(material, "blend_method"):
            material.blend_method = "BLEND"
    MATERIALS[name] = material
    return material


def build_materials():
    make_material("WallIce", (0.70, 0.81, 0.86), roughness=0.82)
    make_material("WallWhite", (0.88, 0.91, 0.90), roughness=0.78)
    make_material("CeilingWhite", (0.83, 0.87, 0.87), roughness=0.86)
    make_material("Tile", (0.52, 0.24, 0.14), roughness=0.78)
    make_material("Grout", (0.25, 0.16, 0.13), roughness=0.95)
    make_material("CounterBlue", (0.035, 0.12, 0.34), metallic=0.15, roughness=0.35)
    make_material("CounterEdge", (0.12, 0.22, 0.34), metallic=0.55, roughness=0.36)
    make_material("BenchSurface", (0.78, 0.82, 0.83), metallic=0.04, roughness=0.48)
    make_material("CabinetRed", (0.55, 0.035, 0.045), metallic=0.12, roughness=0.42)
    make_material("CabinetWhite", (0.76, 0.81, 0.82), metallic=0.08, roughness=0.55)
    make_material("Steel", (0.36, 0.43, 0.45), metallic=0.82, roughness=0.3)
    make_material("SteelDark", (0.10, 0.15, 0.18), metallic=0.72, roughness=0.38)
    make_material("BlackRubber", (0.035, 0.045, 0.05), roughness=0.88)
    make_material("WhitePlastic", (0.84, 0.88, 0.87), roughness=0.42)
    make_material("BluePlastic", (0.035, 0.16, 0.62), metallic=0.08, roughness=0.32)
    make_material("Amber", (0.72, 0.31, 0.055), roughness=0.34)
    make_material("Yellow", (0.96, 0.68, 0.035), roughness=0.48)
    make_material("GreenSafety", (0.08, 0.53, 0.30), roughness=0.43)
    make_material("Glass", (0.76, 0.90, 0.96), roughness=0.12, transmission=0.18, alpha=0.52)
    make_material("GlassBlue", (0.25, 0.66, 0.84), roughness=0.14, transmission=0.10, alpha=0.58)
    make_material("LiquidPurple", (0.36, 0.08, 0.82), roughness=0.18, transmission=0.16)
    make_material("LiquidPink", (0.94, 0.10, 0.40), roughness=0.2, transmission=0.12)
    make_material("LiquidGreen", (0.12, 0.72, 0.43), roughness=0.2, transmission=0.12)
    make_material("Paper", (0.91, 0.91, 0.85), roughness=0.95)
    make_material("PosterBlue", (0.035, 0.19, 0.42), roughness=0.72)
    make_material("LightPanel", (0.93, 0.98, 1.0), roughness=0.25, emission=1.6)


def apply_bevel(obj, amount=0.018, segments=3):
    if amount <= 0:
        return
    bevel = obj.modifiers.new("Manufactured edge radius", "BEVEL")
    bevel.width = amount
    bevel.segments = segments
    bevel.profile = 0.5
    bevel.limit_method = "ANGLE"
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=bevel.name)


def apply_uv(obj):
    if obj.type != "MESH":
        return
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(island_margin=0.015)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def box(name, location, dimensions, material, bevel=0.018):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.object
    obj.name = ASSET_PREFIX + name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if material is not None:
        obj.data.materials.append(material)
    apply_bevel(obj, bevel)
    return obj


def cylinder(name, location, radius, depth, material, vertices=32, bevel=0.008):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    obj = bpy.context.object
    obj.name = ASSET_PREFIX + name
    if material is not None:
        obj.data.materials.append(material)
    if vertices >= 24:
        for polygon in obj.data.polygons:
            polygon.use_smooth = True
    apply_bevel(obj, bevel, 2)
    return obj


def sphere(name, location, radius, material, segments=20, rings=12):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius, location=location)
    obj = bpy.context.object
    obj.name = ASSET_PREFIX + name
    if material is not None:
        obj.data.materials.append(material)
    for polygon in obj.data.polygons:
        polygon.use_smooth = True
    return obj


def lathe(name, profile, material, segments=32):
    vertices = []
    faces = []
    for radius, height in profile:
        for index in range(segments):
            angle = 2.0 * math.pi * index / segments
            vertices.append((radius * math.cos(angle), radius * math.sin(angle), height))
    for ring in range(len(profile) - 1):
        for index in range(segments):
            a = ring * segments + index
            b = ring * segments + (index + 1) % segments
            c = (ring + 1) * segments + (index + 1) % segments
            d = (ring + 1) * segments + index
            faces.append((a, b, c, d))
    mesh = bpy.data.meshes.new(ASSET_PREFIX + name + "_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(ASSET_PREFIX + name, mesh)
    bpy.context.collection.objects.link(obj)
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def tube_between(name, start, end, radius, material, vertices=16):
    a = Vector(start)
    b = Vector(end)
    delta = b - a
    obj = cylinder(name, (a + b) * 0.5, radius, delta.length, material, vertices, radius * 0.25)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = delta.to_track_quat("Z", "Y")
    return obj


def join_new_meshes(before, model_name):
    added = [obj for obj in bpy.context.scene.objects if obj not in before and obj.type == "MESH"]
    if not added:
        raise RuntimeError("Model builder created no meshes: " + model_name)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in added:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = added[0]
    if len(added) > 1:
        bpy.ops.object.join()
    model = bpy.context.object
    model.name = ASSET_PREFIX + "MODEL_" + model_name
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR", center="MEDIAN")
    model.data.name = ASSET_PREFIX + "MESH_" + model_name
    apply_uv(model)
    model.location = (0.0, 0.0, -1000.0)
    model.hide_render = True
    MODEL_LIBRARY[model_name] = model
    return model


def register_model(name, builder):
    before = set(bpy.context.scene.objects)
    builder()
    return join_new_meshes(before, name)


def place(model_name, location, rotation_z=0.0, label=None):
    if model_name not in MODEL_LIBRARY:
        raise KeyError("Unknown chemistry model: " + model_name)
    prototype = MODEL_LIBRARY[model_name]
    instance = prototype.copy()
    instance.data = prototype.data
    instance.name = ASSET_PREFIX + "PROP_" + (label or model_name + "_" + str(PLACEMENT_COUNTS[model_name] + 1).zfill(2))
    instance.hide_render = False
    instance.hide_viewport = False
    bpy.context.scene.collection.objects.link(instance)
    instance.location = location
    instance.rotation_euler[2] = math.radians(rotation_z)
    if model_name == "PatchRepairRobot":
        instance.scale = (0.78, 0.78, 0.78)
    instance.select_set(False)
    ROOM_OBJECTS.append(instance)
    PLACEMENT_COUNTS[model_name] += 1
    return instance


def add_room_box(name, location, dimensions, material, bevel=0.012):
    obj = box(name, location, dimensions, material, bevel)
    ROOM_OBJECTS.append(obj)
    return obj


def add_architecture():
    wall_ice = MATERIALS["WallIce"]
    wall_white = MATERIALS["WallWhite"]
    ceiling = MATERIALS["CeilingWhite"]
    tile = MATERIALS["Tile"]
    grout = MATERIALS["Grout"]
    steel = MATERIALS["Steel"]
    dark = MATERIALS["SteelDark"]
    light = MATERIALS["LightPanel"]

    # Room envelope, finished floor and a visible tiled grid.
    add_room_box("LabFloor", (0, 0, -0.13), (ROOM_X, ROOM_Y, 0.26), tile, 0.01)
    for x in [(-5.7 + index * 0.6) for index in range(20)]:
        add_room_box("FloorGroutX", (x, 0, 0.004), (0.012, ROOM_Y - 0.12, 0.008), grout, 0.0)
    for y in [(-4.7 + index * 0.6) for index in range(16)]:
        add_room_box("FloorGroutY", (0, y, 0.005), (ROOM_X - 0.12, 0.012, 0.008), grout, 0.0)

    add_room_box("BackWall", (0, -4.94, 2.0), (ROOM_X, 0.18, 4.0), wall_ice, 0.035)
    add_room_box("LeftWall", (-5.94, 0, 2.0), (0.18, ROOM_Y, 4.0), wall_white, 0.035)
    add_room_box("RightWall", (5.94, 0, 2.0), (0.18, ROOM_Y, 4.0), wall_ice, 0.035)
    # A normal-width entry portal; do not leave a six-metre black opening
    # behind a narrow leaf. The door is a deliberate readable focal point.
    add_room_box("FrontWallLeft", (-3.55, 4.94, 2.0), (4.7, 0.18, 4.0), wall_ice, 0.035)
    add_room_box("FrontWallRight", (3.55, 4.94, 2.0), (4.7, 0.18, 4.0), wall_ice, 0.035)
    add_room_box("FrontHeader", (0, 4.94, 3.42), (2.4, 0.18, 1.16), wall_ice, 0.035)
    add_room_box("DoorFrameLeft", (-1.02, 4.84, 1.46), (0.10, 0.22, 2.92), steel, 0.018)
    add_room_box("DoorFrameRight", (1.02, 4.84, 1.46), (0.10, 0.22, 2.92), steel, 0.018)
    add_room_box("Ceiling", (0, 0, 4.04), (ROOM_X, ROOM_Y, 0.12), ceiling, 0.025)

    # Ceiling grid, recessed light panels and service duct runs.
    for x in range(-5, 6, 1):
        add_room_box("CeilingGridX", (float(x), 0, 3.96), (0.018, ROOM_Y, 0.025), steel, 0.004)
    for y in range(-4, 5, 1):
        add_room_box("CeilingGridY", (0, float(y), 3.96), (ROOM_X, 0.018, 0.025), steel, 0.004)
    for x in (-3.6, 0.0, 3.6):
        for y in (-2.7, 1.6):
            add_room_box("RecessedLightHousing", (x, y, 3.91), (2.0, 0.75, 0.10), dark, 0.035)
            add_room_box("RecessedLightPanel", (x, y, 3.84), (1.82, 0.58, 0.035), light, 0.025)
    add_room_box("MainVentDuct", (0, -4.48, 3.45), (9.8, 0.34, 0.34), steel, 0.035)
    add_room_box("SideVentDuct", (-4.65, -0.8, 3.48), (0.34, 7.2, 0.34), steel, 0.035)
    for x in (-4.2, -1.4, 1.4, 4.2):
        add_room_box("DuctDrop", (x, -4.48, 3.14), (0.12, 0.12, 0.48), dark, 0.02)

    # Back-wall windows, electrical sockets and service panels.
    for x in (-3.9, 0.0, 3.9):
        add_room_box("WindowFrame", (x, -4.83, 2.45), (2.65, 0.035, 1.25), steel, 0.025)
        add_room_box("WindowGlass", (x, -4.80, 2.45), (2.48, 0.02, 1.08), MATERIALS["GlassBlue"], 0.006)
    for x in (-4.8, -1.8, 1.8, 4.8):
        add_room_box("ElectricalPanel", (x, -4.79, 1.15), (0.42, 0.06, 0.52), MATERIALS["CabinetWhite"], 0.025)
        for socket in (-0.09, 0.09):
            cylinder("Socket", (x + socket, -4.745, 1.16), 0.035, 0.025, dark, 16, 0.004)

    # Door and safety lane; keeps clear circulation around the central island.
    add_room_box("DoorLeaf", (0, 4.83, 1.40), (1.82, 0.06, 2.80), MATERIALS["CabinetWhite"], 0.035)
    add_room_box("DoorWindow", (0, 4.78, 1.98), (1.15, 0.025, 0.72), MATERIALS["GlassBlue"], 0.018)
    add_room_box("DoorPushBar", (0, 4.72, 1.02), (1.20, 0.035, 0.04), steel, 0.012)
    add_room_box("SafetyLaneMark", (0, 3.75, 0.015), (2.0, 0.06, 0.012), MATERIALS["Yellow"], 0.002)


def build_workbench():
    box("WorkbenchTop", (0, 0, 0.92), (2.4, 0.82, 0.10), MATERIALS["BenchSurface"], 0.04)
    box("WorkbenchSteelApron", (0, 0, 0.82), (2.2, 0.68, 0.10), MATERIALS["SteelDark"], 0.025)
    for x in (-1.05, 1.05):
        for y in (-0.30, 0.30):
            box("WorkbenchLeg", (x, y, 0.42), (0.065, 0.065, 0.84), MATERIALS["Steel"], 0.012)
    for y in (-0.30, 0.30):
        box("WorkbenchBrace", (0, y, 0.24), (2.12, 0.045, 0.06), MATERIALS["SteelDark"], 0.008)


def build_drawer_unit():
    box("DrawerCabinetBody", (0, 0, 0.43), (0.72, 0.70, 0.84), MATERIALS["CabinetRed"], 0.035)
    for index in range(3):
        z = 0.17 + index * 0.26
        box("DrawerFront", (0, 0.365, z), (0.65, 0.045, 0.22), MATERIALS["CabinetRed"], 0.018)
        box("DrawerPull", (0, 0.397, z), (0.22, 0.035, 0.035), MATERIALS["Steel"], 0.012)


def build_shelf():
    for x in (-0.58, 0.58):
        box("ShelfUpright", (x, 0, 1.05), (0.06, 0.42, 2.1), MATERIALS["Steel"], 0.012)
    for z in (0.28, 0.95, 1.62, 2.08):
        box("ShelfBoard", (0, 0, z), (1.25, 0.46, 0.065), MATERIALS["CounterBlue"], 0.018)
    box("ShelfBack", (0, -0.19, 1.15), (1.2, 0.025, 1.8), MATERIALS["CabinetWhite"], 0.012)


def build_stool():
    cylinder("StoolSeat", (0, 0, 0.76), 0.25, 0.09, MATERIALS["BluePlastic"], 32, 0.025)
    cylinder("StoolPost", (0, 0, 0.40), 0.055, 0.68, MATERIALS["Steel"], 24, 0.01)
    cylinder("StoolBaseHub", (0, 0, 0.10), 0.12, 0.10, MATERIALS["SteelDark"], 24, 0.015)
    for index in range(5):
        angle = index * math.tau / 5.0
        end = (0.30 * math.cos(angle), 0.30 * math.sin(angle), 0.06)
        tube_between("StoolFoot", (0, 0, 0.10), end, 0.028, MATERIALS["Steel"], 12)
        cylinder("StoolCaster", (end[0], end[1], 0.035), 0.045, 0.06, MATERIALS["BlackRubber"], 16, 0.006)


def build_sink():
    box("SinkCabinet", (0, 0, 0.42), (1.0, 0.68, 0.82), MATERIALS["CabinetWhite"], 0.03)
    box("SinkTop", (0, 0, 0.88), (1.12, 0.82, 0.10), MATERIALS["Steel"], 0.035)
    box("SinkBowl", (0, 0.02, 0.95), (0.54, 0.42, 0.04), MATERIALS["SteelDark"], 0.08)
    tube_between("SinkFaucetStem", (0, -0.28, 0.93), (0, -0.28, 1.24), 0.026, MATERIALS["Steel"], 16)
    tube_between("SinkFaucetSpout", (0, -0.28, 1.24), (0, 0.02, 1.24), 0.026, MATERIALS["Steel"], 16)


def build_fume_hood():
    box("FumeHoodBase", (0, 0, 0.50), (1.65, 0.9, 1.0), MATERIALS["CabinetWhite"], 0.035)
    box("FumeHoodWorktop", (0, 0, 1.03), (1.8, 1.0, 0.10), MATERIALS["CounterBlue"], 0.035)
    for x in (-0.80, 0.80):
        box("FumeHoodSide", (x, 0, 2.05), (0.10, 0.95, 2.0), MATERIALS["CabinetWhite"], 0.03)
    box("FumeHoodTop", (0, 0, 3.05), (1.75, 1.0, 0.12), MATERIALS["SteelDark"], 0.03)
    box("FumeHoodGlass", (0, -0.42, 2.2), (1.5, 0.035, 1.45), MATERIALS["GlassBlue"], 0.008)
    box("FumeHoodSash", (0, -0.45, 1.42), (1.6, 0.07, 0.06), MATERIALS["Steel"], 0.012)


def build_hotplate():
    box("HotplateBase", (0, 0, 0.16), (0.54, 0.44, 0.30), MATERIALS["BluePlastic"], 0.055)
    box("HotplateTop", (0, 0, 0.335), (0.48, 0.38, 0.05), MATERIALS["SteelDark"], 0.025)
    cylinder("HotplateDial", (0.17, 0.225, 0.15), 0.055, 0.045, MATERIALS["WhitePlastic"], 24, 0.008)
    box("HotplateDisplay", (-0.13, 0.225, 0.19), (0.12, 0.025, 0.06), MATERIALS["LightPanel"], 0.008)


def build_balance():
    box("BalanceBase", (0, 0, 0.16), (0.48, 0.40, 0.30), MATERIALS["BluePlastic"], 0.045)
    box("BalanceDisplay", (0, 0.22, 0.19), (0.24, 0.025, 0.10), MATERIALS["LightPanel"], 0.01)
    cylinder("BalancePan", (0, -0.02, 0.34), 0.17, 0.025, MATERIALS["Steel"], 32, 0.006)
    for x in (-0.19, 0.19):
        box("BalanceDraftShield", (x, -0.02, 0.55), (0.025, 0.34, 0.40), MATERIALS["Glass"], 0.004)
    box("BalanceDraftTop", (0, -0.02, 0.75), (0.40, 0.34, 0.025), MATERIALS["Glass"], 0.004)


def build_beaker_250():
    profile = [(0.0, 0.012), (0.13, 0.012), (0.145, 0.025), (0.145, 0.48), (0.152, 0.50),
               (0.134, 0.50), (0.128, 0.47), (0.128, 0.035), (0.0, 0.035)]
    lathe("Beaker250Glass", profile, MATERIALS["Glass"], 36)
    cylinder("Beaker250PurpleLiquid", (0, 0, 0.155), 0.116, 0.20, MATERIALS["LiquidPurple"], 36, 0.003)
    for index in range(5):
        box("BeakerGraduation", (0.115, -0.018, 0.11 + index * 0.065), (0.025, 0.008, 0.006), MATERIALS["Steel"], 0.001)
    for index in range(3):
        sphere("BeakerBubble", (-0.035 + index * 0.035, -0.025, 0.12 + (index % 2) * 0.05), 0.012, MATERIALS["GlassBlue"], 12, 8)


def build_beaker_500():
    profile = [(0.0, 0.012), (0.19, 0.012), (0.205, 0.025), (0.205, 0.58), (0.214, 0.60),
               (0.192, 0.60), (0.186, 0.57), (0.186, 0.035), (0.0, 0.035)]
    lathe("Beaker500Glass", profile, MATERIALS["Glass"], 40)
    cylinder("Beaker500PinkLiquid", (0, 0, 0.19), 0.172, 0.28, MATERIALS["LiquidPink"], 40, 0.003)
    for index in range(6):
        box("BeakerGraduation", (0.165, -0.02, 0.12 + index * 0.075), (0.035, 0.008, 0.006), MATERIALS["Steel"], 0.001)


def build_erlenmeyer():
    profile = [(0.0, 0.012), (0.15, 0.012), (0.23, 0.06), (0.27, 0.18), (0.20, 0.45),
               (0.075, 0.69), (0.062, 0.72), (0.052, 0.72), (0.052, 0.68),
               (0.19, 0.42), (0.25, 0.17), (0.21, 0.08), (0.0, 0.035)]
    lathe("ErlenmeyerGlass", profile, MATERIALS["Glass"], 40)
    cylinder("ErlenmeyerGreenLiquid", (0, 0, 0.17), 0.175, 0.20, MATERIALS["LiquidGreen"], 36, 0.003)
    cylinder("ErlenmeyerRim", (0, 0, 0.715), 0.063, 0.018, MATERIALS["GlassBlue"], 32, 0.004)


def build_volumetric_flask():
    profile = [(0.0, 0.012), (0.19, 0.012), (0.25, 0.08), (0.28, 0.24), (0.22, 0.42),
               (0.075, 0.56), (0.052, 0.58), (0.045, 0.90), (0.055, 0.92),
               (0.042, 0.92), (0.034, 0.89), (0.034, 0.60), (0.06, 0.55),
               (0.20, 0.40), (0.25, 0.23), (0.21, 0.08), (0.0, 0.035)]
    lathe("VolumetricFlaskGlass", profile, MATERIALS["GlassBlue"], 40)
    sphere("VolumetricFlaskPurpleLiquid", (0, 0, 0.20), 0.17, MATERIALS["LiquidPurple"], 24, 14)


def build_graduated_cylinder():
    profile = [(0.0, 0.012), (0.095, 0.012), (0.095, 0.04), (0.05, 0.07),
               (0.045, 0.86), (0.052, 0.88), (0.041, 0.88), (0.038, 0.84),
               (0.038, 0.075), (0.0, 0.075)]
    lathe("GraduatedCylinder", profile, MATERIALS["Glass"], 32)
    cylinder("CylinderBase", (0, 0, 0.035), 0.12, 0.05, MATERIALS["BluePlastic"], 32, 0.008)


def build_reagent_bottle():
    profile = [(0, 0.012), (0.10, 0.012), (0.11, 0.04), (0.11, 0.33), (0.075, 0.40),
               (0.05, 0.40), (0.05, 0.48), (0.042, 0.49), (0.0, 0.49)]
    lathe("ReagentBottleGlass", profile, MATERIALS["GlassBlue"], 32)
    cylinder("ReagentBottlePinkLiquid", (0, 0, 0.14), 0.082, 0.18, MATERIALS["LiquidPink"], 28, 0.003)
    cylinder("ReagentBottleCap", (0, 0, 0.50), 0.052, 0.07, MATERIALS["Amber"], 24, 0.008)
    box("ReagentBottleLabel", (0, -0.105, 0.20), (0.105, 0.012, 0.11), MATERIALS["Paper"], 0.004)


def build_wash_bottle():
    lathe("WashBottleBody", [(0, 0.01), (0.11, 0.01), (0.13, 0.05), (0.13, 0.32), (0.08, 0.39),
          (0.065, 0.39), (0.065, 0.49), (0.0, 0.49)], MATERIALS["WhitePlastic"], 28)
    tube_between("WashBottleSpout", (0.04, 0, 0.46), (0.22, 0, 0.68), 0.018, MATERIALS["WhitePlastic"], 12)
    tube_between("WashBottleTip", (0.22, 0, 0.68), (0.30, 0, 0.68), 0.012, MATERIALS["WhitePlastic"], 12)


def build_test_tube_rack():
    # Low-profile, two-tier laboratory rack: the tubes remain visible rather
    # than being hidden inside oversized rectangular guard frames.
    box("RackBase", (0, 0, 0.055), (0.74, 0.30, 0.07), MATERIALS["BluePlastic"], 0.018)
    for x in (-0.32, 0.32):
        box("RackSupport", (x, 0, 0.17), (0.055, 0.28, 0.22), MATERIALS["BluePlastic"], 0.014)
    box("RackTop", (0, 0, 0.285), (0.74, 0.30, 0.055), MATERIALS["BluePlastic"], 0.016)
    for x in (-0.27, -0.09, 0.09, 0.27):
        cylinder("RackHole", (x, 0, 0.316), 0.047, 0.012, MATERIALS["SteelDark"], 20, 0.002)


def build_test_tube():
    profile = [(0, 0.01), (0.035, 0.01), (0.04, 0.03), (0.04, 0.35), (0.036, 0.37),
               (0.029, 0.37), (0.029, 0.08), (0, 0.05)]
    lathe("TestTubeGlass", profile, MATERIALS["Glass"], 24)
    cylinder("TestTubeLiquid", (0, 0, 0.105), 0.028, 0.13, MATERIALS["LiquidGreen"], 20, 0.002)


def build_retort_stand():
    box("RetortBase", (0, 0, 0.06), (0.48, 0.32, 0.12), MATERIALS["SteelDark"], 0.025)
    cylinder("RetortRod", (0, 0, 0.95), 0.025, 1.78, MATERIALS["Steel"], 24, 0.006)
    tube_between("RetortClampArm", (0, 0, 1.32), (0.45, 0, 1.32), 0.018, MATERIALS["Steel"], 12)
    cylinder("RetortBossHead", (0.18, 0, 1.32), 0.07, 0.09, MATERIALS["BlackRubber"], 24, 0.008)
    tube_between("RetortRing", (0.39, 0, 1.32), (0.52, 0, 1.32), 0.015, MATERIALS["Steel"], 12)


def build_pipette():
    tube_between("PipetteTube", (0, 0, 0.02), (0, 0, 0.46), 0.012, MATERIALS["Glass"], 16)
    sphere("PipetteBulb", (0, 0, 0.31), 0.055, MATERIALS["GlassBlue"], 16, 10)


def build_burette():
    tube_between("BuretteTube", (0, 0, 0.02), (0, 0, 1.12), 0.025, MATERIALS["Glass"], 20)
    for index in range(10):
        box("BuretteMark", (0.026, 0, 0.12 + index * 0.095), (0.018, 0.007, 0.004), MATERIALS["Steel"], 0.001)
    cylinder("BuretteStopcock", (0, 0, 0.10), 0.045, 0.08, MATERIALS["Amber"], 20, 0.006)
    tube_between("BuretteTip", (0, 0, 0.02), (0, 0, -0.12), 0.008, MATERIALS["Glass"], 12)


def build_thermometer():
    tube_between("ThermometerGlass", (0, 0, 0.05), (0, 0, 0.78), 0.022, MATERIALS["Glass"], 16)
    sphere("ThermometerBulb", (0, 0, 0.06), 0.055, MATERIALS["LiquidPink"], 16, 10)
    cylinder("ThermometerScale", (0.026, 0, 0.42), 0.006, 0.56, MATERIALS["Paper"], 8, 0.001)


def build_microscope():
    box("MicroscopeBase", (0, 0, 0.08), (0.62, 0.36, 0.16), MATERIALS["SteelDark"], 0.035)
    tube_between("MicroscopeArm", (-0.18, 0, 0.16), (0.12, 0, 0.85), 0.09, MATERIALS["Steel"], 24)
    box("MicroscopeStage", (0.04, 0, 0.48), (0.45, 0.32, 0.055), MATERIALS["SteelDark"], 0.018)
    tube_between("MicroscopeTube", (0.12, 0, 0.82), (0.12, 0, 1.05), 0.055, MATERIALS["Steel"], 20)
    cylinder("MicroscopeEyepiece", (0.12, 0, 1.08), 0.07, 0.08, MATERIALS["BlackRubber"], 24, 0.01)
    cylinder("MicroscopeObjective", (0.02, 0, 0.78), 0.05, 0.16, MATERIALS["SteelDark"], 24, 0.01)


def build_fire_extinguisher():
    cylinder("ExtinguisherBody", (0, 0, 0.42), 0.15, 0.74, MATERIALS["CabinetRed"], 32, 0.025)
    cylinder("ExtinguisherNeck", (0, 0, 0.84), 0.075, 0.10, MATERIALS["Steel"], 24, 0.008)
    tube_between("ExtinguisherHose", (0.1, 0, 0.77), (0.22, 0, 0.98), 0.018, MATERIALS["BlackRubber"], 12)
    box("ExtinguisherLabel", (0, -0.151, 0.45), (0.14, 0.012, 0.22), MATERIALS["Paper"], 0.006)


def build_eyewash():
    cylinder("EyewashColumn", (0, 0, 0.68), 0.05, 1.36, MATERIALS["GreenSafety"], 20, 0.008)
    tube_between("EyewashCrossbar", (-0.38, 0, 1.22), (0.38, 0, 1.22), 0.03, MATERIALS["GreenSafety"], 16)
    for x in (-0.34, 0.34):
        cylinder("EyewashBowl", (x, 0, 1.18), 0.11, 0.045, MATERIALS["Steel"], 24, 0.008)
        tube_between("EyewashNozzle", (x, 0, 1.20), (x, 0, 1.34), 0.018, MATERIALS["GreenSafety"], 12)
    box("EyewashSign", (0, -0.04, 1.58), (0.35, 0.04, 0.22), MATERIALS["GreenSafety"], 0.015)


def build_safety_poster():
    box("PosterFrame", (0, 0, 0.45), (0.82, 0.045, 0.95), MATERIALS["Steel"], 0.025)
    box("PosterPaper", (0, 0.03, 0.45), (0.74, 0.018, 0.87), MATERIALS["Paper"], 0.006)
    for z in (0.72, 0.55, 0.38, 0.21):
        box("PosterLine", (0, 0.045, z), (0.55, 0.008, 0.018), MATERIALS["PosterBlue"], 0.003)
    sphere("PosterWarning", (0, 0.048, 0.84), 0.075, MATERIALS["Yellow"], 16, 10)


def build_periodic_table():
    box("PeriodicTableBoard", (0, 0, 0.62), (1.75, 0.05, 1.15), MATERIALS["PosterBlue"], 0.025)
    colors = [MATERIALS["Amber"], MATERIALS["GreenSafety"], MATERIALS["Yellow"], MATERIALS["BluePlastic"]]
    for row in range(4):
        for column in range(8):
            x = -0.72 + column * 0.205
            z = 0.23 + row * 0.22
            box("PeriodicElementCell", (x, 0.035, z), (0.17, 0.018, 0.18), colors[(row + column) % len(colors)], 0.004)


def build_clock():
    cylinder("ClockBody", (0, 0, 0.0), 0.32, 0.08, MATERIALS["SteelDark"], 40, 0.012)
    cylinder("ClockFace", (0, -0.045, 0.0), 0.275, 0.018, MATERIALS["Paper"], 40, 0.005)
    tube_between("ClockHourHand", (0, -0.06, 0), (0.0, -0.06, 0.15), 0.012, MATERIALS["SteelDark"], 8)
    tube_between("ClockMinuteHand", (0, -0.065, 0), (0.16, -0.065, 0.0), 0.008, MATERIALS["CabinetRed"], 8)


def build_gas_burner():
    cylinder("BurnerBase", (0, 0, 0.07), 0.15, 0.14, MATERIALS["SteelDark"], 24, 0.012)
    cylinder("BurnerTube", (0, 0, 0.34), 0.055, 0.46, MATERIALS["Steel"], 24, 0.008)
    cylinder("BurnerCollar", (0, 0, 0.56), 0.085, 0.06, MATERIALS["SteelDark"], 24, 0.008)
    sphere("BurnerFlame", (0, 0, 0.68), 0.045, MATERIALS["BluePlastic"], 12, 8)


def build_tubing_loop():
    points = [(-0.32, 0, 0.05), (-0.32, 0, 0.28), (-0.10, 0, 0.43), (0.16, 0, 0.43), (0.34, 0, 0.24), (0.34, 0, 0.05)]
    for index in range(len(points) - 1):
        tube_between("GlassTubingSegment", points[index], points[index + 1], 0.018, MATERIALS["GlassBlue"], 12)


def build_tray():
    box("TrayBase", (0, 0, 0.07), (0.72, 0.52, 0.08), MATERIALS["Steel"], 0.025)
    for x in (-0.34, 0.34):
        box("TraySide", (x, 0, 0.15), (0.035, 0.52, 0.12), MATERIALS["Steel"], 0.012)
    for y in (-0.24, 0.24):
        box("TrayEnd", (0, y, 0.15), (0.68, 0.035, 0.12), MATERIALS["Steel"], 0.012)


def build_patch_robot():
    # Original school-safe maintenance helper. It is an environmental
    # character and an offline hint station, not a hostile chase character.
    box("PatchRobotLowerBody", (0, 0, 0.22), (0.34, 0.30, 0.30), MATERIALS["SteelDark"], 0.055)
    box("PatchRobotTorso", (0, 0, 0.54), (0.36, 0.29, 0.40), MATERIALS["WhitePlastic"], 0.065)
    box("PatchRobotChestPlate", (0, -0.151, 0.55), (0.25, 0.025, 0.22), MATERIALS["BluePlastic"], 0.025)
    box("PatchRobotStatusScreen", (0, -0.169, 0.61), (0.16, 0.018, 0.075), MATERIALS["LightPanel"], 0.012)
    sphere("PatchRobotStatusLamp", (0, -0.18, 0.46), 0.028, MATERIALS["GreenSafety"], 16, 10)
    cylinder("PatchRobotNeck", (0, 0, 0.79), 0.072, 0.12, MATERIALS["Steel"], 20, 0.012)
    sphere("PatchRobotHead", (0, -0.005, 0.98), 0.19, MATERIALS["WhitePlastic"], 24, 16)
    box("PatchRobotFaceScreen", (0, -0.173, 0.99), (0.23, 0.026, 0.105), MATERIALS["PosterBlue"], 0.035)
    for x in (-0.052, 0.052):
        sphere("PatchRobotEye", (x, -0.194, 1.005), 0.025, MATERIALS["LightPanel"], 12, 8)
    tube_between("PatchRobotAntenna", (0, 0, 1.15), (0, 0, 1.29), 0.012, MATERIALS["Steel"], 10)
    sphere("PatchRobotAntennaTip", (0, 0, 1.31), 0.03, MATERIALS["Amber"], 12, 8)
    for x, side in ((-0.245, -1.0), (0.245, 1.0)):
        sphere("PatchRobotShoulder", (x, 0, 0.68), 0.075, MATERIALS["BluePlastic"], 16, 10)
        tube_between("PatchRobotUpperArm", (x, 0, 0.68), (x + side * 0.04, -0.015, 0.48), 0.045, MATERIALS["Steel"], 12)
        sphere("PatchRobotHand", (x + side * 0.04, -0.015, 0.45), 0.055, MATERIALS["BluePlastic"], 16, 10)
    for x in (-0.13, 0.13):
        cylinder("PatchRobotWheel", (x, 0.02, 0.11), 0.11, 0.07, MATERIALS["BlackRubber"], 20, 0.012)
        cylinder("PatchRobotWheelHub", (x, -0.018, 0.11), 0.055, 0.018, MATERIALS["Steel"], 16, 0.006)
    box("PatchRobotNameplate", (0, -0.168, 0.35), (0.19, 0.016, 0.045), MATERIALS["Paper"], 0.006)


def build_safety_glasses():
    for x in (-0.12, 0.12):
        cylinder("SafetyLens", (x, 0, 0.08), 0.095, 0.025, MATERIALS["GlassBlue"], 24, 0.006)
    tube_between("SafetyBridge", (-0.03, 0, 0.08), (0.03, 0, 0.08), 0.012, MATERIALS["SteelDark"], 10)
    tube_between("SafetyTempleL", (-0.20, 0, 0.08), (-0.32, 0, 0.03), 0.012, MATERIALS["SteelDark"], 10)
    tube_between("SafetyTempleR", (0.20, 0, 0.08), (0.32, 0, 0.03), 0.012, MATERIALS["SteelDark"], 10)


def build_models():
    builders = {
        "Workbench": build_workbench,
        "DrawerCabinet": build_drawer_unit,
        "ShelfUnit": build_shelf,
        "LabStool": build_stool,
        "SinkUnit": build_sink,
        "FumeHood": build_fume_hood,
        "HotplateStirrer": build_hotplate,
        "AnalyticalBalance": build_balance,
        "Beaker250": build_beaker_250,
        "Beaker500": build_beaker_500,
        "ErlenmeyerFlask": build_erlenmeyer,
        "VolumetricFlask": build_volumetric_flask,
        "GraduatedCylinder": build_graduated_cylinder,
        "ReagentBottle": build_reagent_bottle,
        "WashBottle": build_wash_bottle,
        "TestTubeRack": build_test_tube_rack,
        "TestTube": build_test_tube,
        "RetortStand": build_retort_stand,
        "Pipette": build_pipette,
        "Burette": build_burette,
        "Thermometer": build_thermometer,
        "Microscope": build_microscope,
        "FireExtinguisher": build_fire_extinguisher,
        "EyewashStation": build_eyewash,
        "SafetyPoster": build_safety_poster,
        "PeriodicTable": build_periodic_table,
        "WallClock": build_clock,
        "GasBurner": build_gas_burner,
        "TubingLoop": build_tubing_loop,
        "Tray": build_tray,
        "SafetyGlasses": build_safety_glasses,
        "PatchRepairRobot": build_patch_robot,
    }
    for name, builder in builders.items():
        register_model(name, builder)


def place_all_props():
    # Work zones: rear analytical bench, central island and right-side wet bench.
    place("Workbench", (-2.95, -3.05, 0.0), label="RearBench_Left")
    place("Workbench", (0.0, -3.05, 0.0), label="RearBench_Centre")
    place("Workbench", (2.95, -3.05, 0.0), label="RearBench_Right")
    place("Workbench", (0.0, 0.30, 0.0), label="CentralIsland")
    place("Workbench", (4.75, 0.0, 0.0), rotation_z=90, label="WetBench")

    for x in (-4.0, -2.4, -0.8, 0.8, 2.4, 4.0):
        place("DrawerCabinet", (x, -3.0, 0.0))
    for x in (-4.5, -1.5, 1.5, 4.5):
        place("ShelfUnit", (x, -4.25, 0.95))
    for x, y in ((-4.2, -1.0), (-1.8, 1.5), (2.0, 1.5), (4.2, -1.2)):
        place("LabStool", (x, y, 0.0))
    place("SinkUnit", (4.75, 3.1, 0.0), rotation_z=90)
    place("FumeHood", (-4.55, 1.95, 0.0), rotation_z=90)

    # Instrument cluster and balances.
    for x, y in ((-0.85, 0.15), (0.65, 0.15), (-2.8, -2.8), (2.8, -2.8)):
        place("HotplateStirrer", (x, y, 0.99))
    place("AnalyticalBalance", (-3.7, -2.8, 0.99))
    place("AnalyticalBalance", (3.7, -2.8, 0.99))
    place("Microscope", (-4.3, 2.0, 1.0))

    # Glassware cluster: visible, deliberately spaced, not random filler.
    glassware = [
        ("Beaker250", (-0.25, -0.1, 1.0), 0),
        ("Beaker250", (0.35, -0.12, 1.0), 0),
        ("Beaker500", (1.0, -0.1, 1.0), 0),
        ("ErlenmeyerFlask", (-1.0, -0.12, 1.0), 0),
        ("VolumetricFlask", (-1.55, -0.12, 1.0), 0),
        ("GraduatedCylinder", (1.55, -0.1, 1.0), 0),
        ("Beaker500", (-3.8, -2.8, 1.0), 0),
        ("ErlenmeyerFlask", (-2.9, -2.8, 1.0), 0),
        ("VolumetricFlask", (2.8, -2.8, 1.0), 0),
        ("GraduatedCylinder", (3.8, -2.8, 1.0), 0),
    ]
    for name, loc, rotation in glassware:
        place(name, loc, rotation)

    for i, x in enumerate((-4.4, -3.4, -2.4, -1.4, -0.4, 0.6, 1.6, 2.6, 3.6, 4.6)):
        place("ReagentBottle", (x, -4.17, 1.45 + (i % 2) * 0.62))
    for x in (-3.8, -1.9, 0.0, 1.9, 3.8):
        place("WashBottle", (x, -2.75, 1.0))
    for x in (-1.4, 0.0, 1.4, 3.0):
        place("TestTubeRack", (x, 0.80, 1.0))
    for index in range(12):
        x = -1.2 + (index % 6) * 0.40
        y = 0.8 + (index // 6) * 0.02
        place("TestTube", (x, y, 1.28), label="TestTube_%02d" % index)

    for x, y in ((-1.8, -0.7), (0.0, -0.7), (1.8, -0.7)):
        place("RetortStand", (x, y, 1.0))
    place("Pipette", (-2.0, 0.55, 1.0), rotation_z=90)
    place("Pipette", (-1.5, 0.55, 1.0), rotation_z=90)
    place("Pipette", (2.0, 0.55, 1.0), rotation_z=90)
    place("Burette", (-1.8, -0.7, 2.32))
    place("Burette", (0.0, -0.7, 2.32))
    place("Thermometer", (1.8, -0.7, 1.0))
    place("Thermometer", (2.25, -0.7, 1.0))
    place("GasBurner", (3.8, 0.85, 1.0))
    place("GasBurner", (4.5, 0.85, 1.0))
    place("TubingLoop", (0.0, -0.9, 1.0))
    place("TubingLoop", (0.9, -0.9, 1.0))
    place("TubingLoop", (-0.9, -0.9, 1.0))
    place("Tray", (-2.8, 0.8, 1.0))
    place("Tray", (2.8, 0.8, 1.0))
    place("Tray", (0.0, 1.8, 1.0))
    place("SafetyGlasses", (-2.2, 0.8, 1.0))
    place("PatchRepairRobot", (1.0, 0.30, 0.95), label="PATCH_RepairUnit")
    place("FireExtinguisher", (5.35, 3.65, 0.0))
    place("EyewashStation", (-5.15, 3.15, 0.0))
    place("SafetyPoster", (-4.65, 4.77, 1.0), rotation_z=180)
    place("SafetyPoster", (4.65, 4.77, 1.0), rotation_z=180)
    place("PeriodicTable", (0.0, 4.77, 1.25), rotation_z=180)
    place("WallClock", (-5.4, 4.74, 3.0), rotation_z=180)


def verify_scene():
    unique_models = sorted(MODEL_LIBRARY.keys())
    placement_total = sum(PLACEMENT_COUNTS.values())
    if len(unique_models) < 25:
        raise RuntimeError("Chemistry room needs at least 25 unique models; got %d" % len(unique_models))
    if placement_total < 60:
        raise RuntimeError("Chemistry room needs at least 60 placed props; got %d" % placement_total)
    if len(ROOM_OBJECTS) < placement_total:
        raise RuntimeError("Room object count is inconsistent with placement counter.")
    return {
        "schema_version": 1,
        "generator": "tools/blender/build_reaction_kinetics_lab.py",
        "room_dimensions_m": {"x": ROOM_X, "y": ROOM_Y, "z": ROOM_Z},
        "unique_model_count": len(unique_models),
        "placed_prop_count": placement_total,
        "unique_models": unique_models,
        "placements_by_model": dict(sorted(PLACEMENT_COUNTS.items())),
        "room_mesh_object_count": len(ROOM_OBJECTS),
        "lighting": "baked lighting not included; runtime key/fill fixtures are authored separately",
        "licence": "Original geometry authored for RIGOR XR; root repository MIT licence."
    }


def export_scene(output_path):
    output = Path(output_path).resolve()
    output.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in ROOM_OBJECTS:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = ROOM_OBJECTS[0]
    bpy.ops.export_scene.gltf(
        filepath=str(output),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_materials="EXPORT",
        export_cameras=False,
        export_lights=False
    )
    return output


def main():
    args = parse_args()
    clear_scene()
    build_materials()
    add_architecture()
    build_models()
    place_all_props()
    manifest = verify_scene()
    manifest_path = Path(args["manifest"]).resolve()
    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    manifest_path.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    output = export_scene(args["output"])
    print("RIGOR Afterhours chemistry room built:")
    print("  models:", manifest["unique_model_count"])
    print("  placements:", manifest["placed_prop_count"])
    print("  mesh objects:", manifest["room_mesh_object_count"])
    print("  GLB:", output)
    print("  manifest:", manifest_path)


if __name__ == "__main__":
    main()
