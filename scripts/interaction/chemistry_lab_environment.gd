extends "res://scripts/lab/lab_environment.gd"
class_name RigorAntigravityChemistryLab
## Antigravity-owned Chemistry Lab runtime.
## Inherits RigorLabEnvironment to preserve every GPT/test contract while
## loading the high-detail Blender GLB, live glass/liquid/vapour shaders,
## lighting, SSAO, reflection probes, vapour particles, and Android preset.

const ANTIGRAVITY_LAB_GLB := "res://assets/models/chemistry_lab/rigor_chemistry_lab.glb"
const GLASS_SHADER := preload("res://shaders/lab_glass.gdshader")
const LIQUID_SHADER := preload("res://shaders/lab_liquid.gdshader")
const VAPOUR_SHADER := preload("res://shaders/lab_vapour.gdshader")
const TitrationEnhancer := preload("res://scripts/interaction/titration_visual_enhancer.gd")

const ROOM_HALF_W := 4.4
const ROOM_HALF_D := 4.4
const ROOM_HEIGHT := 3.2
const BENCH_TOP_Y := 0.86

var _ag_liquid_materials: Array[ShaderMaterial] = []
var _ag_vapour_nodes: Array[Node3D] = []
var _ag_snap_stations: Array[Dictionary] = []
var _ag_mobile_preset := false
var _ag_power_lights: Array[OmniLight3D] = []
var _ag_titration_fx: Dictionary = {}
var _ag_transient_pink := 0.0
var _ag_last_delivered_ml := 0.0
var _ag_hands_enhanced := false
var _ag_goggles_equipping := false
var _ag_goggles_equipped := false
var _ag_gloves_equipping := false
var _ag_gloves_equipped := false


func _build_afterhours_chemistry_room() -> void:
    if _room_shell == null:
        push_error("Antigravity Chemistry room missing _room_shell.")
        return
    if not ResourceLoader.exists(ANTIGRAVITY_LAB_GLB):
        push_warning("Antigravity GLB missing, falling back to legacy room builder.")
        super._build_afterhours_chemistry_room()
        return

    var packed := load(ANTIGRAVITY_LAB_GLB) as PackedScene
    if packed == null:
        push_warning("Could not load Antigravity GLB, falling back.")
        super._build_afterhours_chemistry_room()
        return

    for child in _room_shell.get_children():
        _room_shell.remove_child(child)
        child.free()

    var room_model := packed.instantiate() as Node3D
    if room_model == null:
        super._build_afterhours_chemistry_room()
        return
    room_model.name = "AfterhoursFurnishedChemistryRoom"
    _room_shell.add_child(room_model)

    for light_name in ["LargeSoftboxKey", "CoolSoftboxFill", "StageRimLight", "AmberPracticalLight", "ApparatusFrontFill"]:
        var old_light := get_node_or_null(NodePath(light_name))
        if old_light != null:
            old_light.queue_free()

    _ag_mobile_preset = OS.has_feature("android") or OS.has_feature("mobile")
    _apply_live_shaders(room_model)
    _setup_environment_and_quality()
    _add_antigravity_collisions()
    _add_antigravity_lighting()
    _add_reflection_probe()
    _add_hero_vapour_and_sparks()
    _add_fixed_reference_cameras()
    _build_chemistry_power_relay()
    _reposition_relay_to_room()
    set_wing_powered(_mission.mission_id, false)
    _register_snap_stations()

    if GameSignals != null and not GameSignals.visual_cue_requested.is_connected(_on_visual_cue_requested):
        GameSignals.visual_cue_requested.connect(_on_visual_cue_requested)

    _room_shell.set_meta("rigor_room_theme", "afterhours_chemistry")
    _room_shell.set_meta("antigravity_quality_preset", "mobile" if _ag_mobile_preset else "desktop")
    print("Antigravity Chemistry lab loaded from ", ANTIGRAVITY_LAB_GLB, " | preset=", _room_shell.get_meta("antigravity_quality_preset"))


func _reposition_relay_to_room() -> void:
    var relay := _room_shell.get_node_or_null("ChemistryPowerRelay") as Node3D
    if relay != null:
        # Place cleanly on the inner right wall clear of the Caution poster
        relay.position = Vector3(1.24, -0.05, -2.55)
    # Seat the interactive sample beaker cleanly on the central island bench (not the floor!)
    if is_instance_valid(_chemistry_beaker):
        _chemistry_beaker.global_position = Vector3(-0.82, BENCH_TOP_Y + 0.14, 0.18)
        _chemistry_beaker.linear_velocity = Vector3.ZERO
        _chemistry_beaker.angular_velocity = Vector3.ZERO
    # Hide stray distant floor props if any sit outside the 8.8 m room
    var apparatus := get_node_or_null("ExperimentApparatus")
    if apparatus != null:
        var crate := apparatus.get_node_or_null("MovableSpecimenCrate") as RigidBody3D
        if crate != null and (absf(crate.global_position.x) > 4.0 or absf(crate.global_position.z) > 4.0):
            crate.global_position = Vector3(1.45, 0.30, 1.95)
            crate.linear_velocity = Vector3.ZERO
        var bottle := apparatus.get_node_or_null("BreakableSampleBottle") as RigidBody3D
        if bottle != null:
            bottle.global_position = Vector3(0.88, BENCH_TOP_Y + 0.14, 0.18)
            bottle.linear_velocity = Vector3.ZERO


func _apply_live_shaders(root: Node) -> void:
    _ag_liquid_materials.clear()
    var stack: Array[Node] = [root]
    while not stack.is_empty():
        var n: Node = stack.pop_back()
        for ch in n.get_children():
            stack.append(ch)
        if not (n is MeshInstance3D):
            continue
        var mi := n as MeshInstance3D
        var nm := String(mi.name)

        if nm.ends_with("_Glass") or (nm.contains("Beaker") and nm.ends_with("Glass")) or nm.contains("Tube_"):
            var gmat := ShaderMaterial.new()
            gmat.shader = GLASS_SHADER
            gmat.set_shader_parameter("tint_color", Color(0.84, 0.93, 1.0, 0.14))
            gmat.set_shader_parameter("fresnel_color", Color(0.95, 0.98, 1.0, 0.86))
            gmat.set_shader_parameter("fresnel_power", 2.4)
            gmat.set_shader_parameter("rim_boost", 0.92)
            mi.material_override = gmat
            mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        elif nm.ends_with("_Liquid") or nm.contains("_Liq"):
            var lmat := ShaderMaterial.new()
            lmat.shader = LIQUID_SHADER
            var col_deep := Color(0.28, 0.08, 0.72)
            var col_swirl := Color(0.84, 0.28, 1.0)
            var fill := 0.68
            if nm.contains("Pink"):
                col_deep = Color(0.68, 0.08, 0.42)
                col_swirl = Color(1.0, 0.42, 0.78)
                fill = 0.66
            elif nm.contains("Blue"):
                col_deep = Color(0.10, 0.18, 0.74)
                col_swirl = Color(0.32, 0.62, 1.0)
                fill = 0.64
            elif nm.contains("Mint"):
                col_deep = Color(0.08, 0.50, 0.42)
                col_swirl = Color(0.34, 0.94, 0.74)
                fill = 0.62
            lmat.set_shader_parameter("color_deep", col_deep)
            lmat.set_shader_parameter("color_swirl", col_swirl)
            lmat.set_shader_parameter("foam_color", Color(0.96, 0.93, 1.0))
            lmat.set_shader_parameter("fill_level", fill)
            lmat.set_shader_parameter("container_bottom", 0.0)
            lmat.set_shader_parameter("container_height", 0.18)
            lmat.set_shader_parameter("glow_strength", 0.56 if not _ag_mobile_preset else 0.42)
            lmat.set_shader_parameter("swirl_speed", 0.95)
            lmat.set_shader_parameter("reaction_intensity", 0.55)
            mi.material_override = lmat
            _ag_liquid_materials.append(lmat)
        elif nm == "Floor_Terracotta":
            var fmat := mi.get_active_material(0)
            if fmat is StandardMaterial3D:
                var fm := (fmat as StandardMaterial3D).duplicate() as StandardMaterial3D
                fm.albedo_color = Color(1.04, 0.89, 0.80, 1.0)
                fm.roughness = 0.62
                mi.material_override = fm
        elif nm.contains("Wall_"):
            var wmat := mi.get_active_material(0)
            if wmat is StandardMaterial3D:
                var wm := (wmat as StandardMaterial3D).duplicate() as StandardMaterial3D
                wm.albedo_color = Color(0.62, 0.77, 0.90, 1.0)
                wm.roughness = 0.86
                mi.material_override = wm
        elif nm == "Ceiling_Grid":
            var cmat := mi.get_active_material(0)
            if cmat is StandardMaterial3D:
                var cm := (cmat as StandardMaterial3D).duplicate() as StandardMaterial3D
                cm.albedo_color = Color(0.82, 0.85, 0.88, 1.0)
                cm.roughness = 0.90
                mi.material_override = cm
        elif nm.ends_with("_Diff") and nm.contains("CeilingPanel"):
            var lmat_p := mi.get_active_material(0)
            if lmat_p is StandardMaterial3D:
                var lp := (lmat_p as StandardMaterial3D).duplicate() as StandardMaterial3D
                lp.emission_energy_multiplier = 1.05
                mi.material_override = lp
        elif nm.contains("Duct") or nm.contains("Hood"):
            var dmat := mi.get_active_material(0)
            if dmat is StandardMaterial3D:
                var dm := (dmat as StandardMaterial3D).duplicate() as StandardMaterial3D
                dm.albedo_color = Color(0.70, 0.74, 0.78, 1.0)
                dm.metallic = 0.34
                dm.roughness = 0.44
                mi.material_override = dm


func _setup_environment_and_quality() -> void:
    var env := Environment.new()
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.70, 0.82, 0.93)
    sky_mat.sky_horizon_color = Color(0.78, 0.86, 0.94)
    sky_mat.ground_bottom_color = Color(0.42, 0.34, 0.32)
    sky_mat.ground_horizon_color = Color(0.58, 0.64, 0.70)
    sky.sky_material = sky_mat
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.80, 0.86, 0.94)
    env.ambient_light_energy = 0.42

    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = 0.90
    env.tonemap_white = 4.2

    # Restrained glow for emissive ceiling panels and glowing chemical flasks
    env.glow_enabled = true
    env.glow_normalized = true
    env.glow_intensity = 0.14 if not _ag_mobile_preset else 0.10
    env.glow_strength = 0.52
    env.glow_bloom = 0.03
    env.glow_hdr_threshold = 1.28

    # Fast crisp AA & SSAO tuned for smooth real-time GPU framerate
    if not _ag_mobile_preset:
        env.ssao_enabled = true
        env.ssao_radius = 0.55
        env.ssao_intensity = 1.55
        env.ssao_power = 1.40
        env.ssil_enabled = false
        get_viewport().msaa_3d = Viewport.MSAA_DISABLED
        get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
    else:
        env.ssao_enabled = false
        get_viewport().msaa_3d = Viewport.MSAA_DISABLED

    var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
    if we == null:
        we = WorldEnvironment.new()
        we.name = "WorldEnvironment"
        _room_shell.add_child(we)
    we.environment = env


func _add_antigravity_collisions() -> void:
    var body := StaticBody3D.new()
    body.name = "WalkableLearningFloor"
    body.collision_layer = 1
    body.collision_mask = 5
    body.add_to_group("rigor_teleportable")
    _room_shell.add_child(body)

    # Exact room floor & walls matching build_antigravity_lab.py (oversized seams keep corners airtight)
    _add_chemistry_collision_box(body, "FloorCollision", Vector3(ROOM_HALF_W * 2.0 + 0.8, 0.24, ROOM_HALF_D * 2.0 + 0.8), Vector3(0.0, -0.12, 0.0))
    _add_chemistry_collision_box(body, "LabBackWall", Vector3(ROOM_HALF_W * 2.0 + 0.8, ROOM_HEIGHT + 0.48, 0.20), Vector3(0.0, ROOM_HEIGHT * 0.5, ROOM_HALF_D + 0.10))
    _add_chemistry_collision_box(body, "LabEntryWall", Vector3(ROOM_HALF_W * 2.0 + 0.8, ROOM_HEIGHT + 0.48, 0.20), Vector3(0.0, ROOM_HEIGHT * 0.5, -ROOM_HALF_D - 0.10))
    _add_chemistry_collision_box(body, "LabRightWall", Vector3(0.20, ROOM_HEIGHT + 0.48, ROOM_HALF_D * 2.0 + 0.8), Vector3(-ROOM_HALF_W - 0.10, ROOM_HEIGHT * 0.5, 0.0))
    _add_chemistry_collision_box(body, "LabLeftWall", Vector3(0.20, ROOM_HEIGHT + 0.48, ROOM_HALF_D * 2.0 + 0.8), Vector3(ROOM_HALF_W + 0.10, ROOM_HEIGHT * 0.5, 0.0))

    # Separate non-teleportable ceiling collider prevents jumping above the lab while keeping XR floor teleport safe.
    var ceiling_body := StaticBody3D.new()
    ceiling_body.name = "RoomCeilingBoundary"
    ceiling_body.collision_layer = 1
    ceiling_body.collision_mask = 5
    _room_shell.add_child(ceiling_body)
    _add_chemistry_collision_box(ceiling_body, "CeilingCollision", Vector3(ROOM_HALF_W * 2.0 + 0.8, 0.24, ROOM_HALF_D * 2.0 + 0.8), Vector3(0.0, ROOM_HEIGHT + 0.12, 0.0))

    # Grounded bench top colliders (converted from Blender Z-up -> Godot Y-up: (x, z, -y))
    _add_chemistry_collision_box(body, "HeroBenchTop", Vector3(0.88, BENCH_TOP_Y, 2.40), Vector3(2.25, BENCH_TOP_Y * 0.5, -0.55))
    _add_chemistry_collision_box(body, "CentralIslandTop", Vector3(2.40, BENCH_TOP_Y, 0.96), Vector3(0.0, BENCH_TOP_Y * 0.5, 0.0))
    _add_chemistry_collision_box(body, "BackBenchLeftTop", Vector3(2.00, BENCH_TOP_Y, 0.78), Vector3(1.65, BENCH_TOP_Y * 0.5, 3.86))
    _add_chemistry_collision_box(body, "BackBenchRightTop", Vector3(2.00, BENCH_TOP_Y, 0.78), Vector3(-0.85, BENCH_TOP_Y * 0.5, 3.86))
    _add_chemistry_collision_box(body, "RightBenchBlueTop", Vector3(0.78, BENCH_TOP_Y, 2.40), Vector3(-3.86, BENCH_TOP_Y * 0.5, 0.25))
    _add_chemistry_collision_box(body, "RightSinkTop", Vector3(0.72, 0.82, 1.28), Vector3(-3.86, 0.41, -1.85))
    _add_chemistry_collision_box(body, "LeftBackBenchTop", Vector3(0.76, BENCH_TOP_Y, 1.95), Vector3(3.86, BENCH_TOP_Y * 0.5, 2.05))


func _add_antigravity_lighting() -> void:
    _ag_power_lights.clear()
    # Clean overhead soft directional light for crisp grounded shadows across benches & floor
    var key := DirectionalLight3D.new()
    key.name = "LabCeilingKey"
    key.rotation_degrees = Vector3(-58.0, -34.0, 0.0)
    key.light_color = Color(0.98, 0.98, 1.0)
    key.light_energy = 0.62
    key.shadow_enabled = true
    key.shadow_blur = 1.2
    key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
    key.directional_shadow_max_distance = 13.0
    _room_shell.add_child(key)

    # 3 balanced ceiling fill lights (higher FPS on MX110 + richer contrast!)
    var panel_positions: Array[Vector3] = [
        Vector3(0.0, 2.86, 2.2),
        Vector3(0.0, 2.86, -0.35),
        Vector3(-1.85, 2.86, -2.1),
    ]
    for i in range(panel_positions.size()):
        var omni := OmniLight3D.new()
        omni.name = "CeilingFill_" + str(i)
        omni.position = panel_positions[i]
        omni.light_color = Color(0.95, 0.97, 1.0)
        omni.light_energy = 1.05 if not _ag_mobile_preset else 1.20
        omni.omni_range = 8.2
        omni.omni_attenuation = 1.38
        omni.shadow_enabled = false
        _room_shell.add_child(omni)
        _ag_power_lights.append(omni)

    # Subtle practical purple-pink bounce light near Hero bench flasks
    var hero_glow := OmniLight3D.new()
    hero_glow.name = "HeroFlaskBounce"
    hero_glow.position = Vector3(1.88, 1.42, -0.15)
    hero_glow.light_color = Color(0.84, 0.34, 1.0)
    hero_glow.light_energy = 0.62
    hero_glow.omni_range = 2.2
    hero_glow.omni_attenuation = 1.85
    hero_glow.shadow_enabled = false
    _room_shell.add_child(hero_glow)


func _add_reflection_probe() -> void:
    var probe := ReflectionProbe.new()
    probe.name = "LabReflectionProbe"
    probe.position = Vector3(0.0, 1.55, 0.0)
    probe.size = Vector3(ROOM_HALF_W * 2.0, ROOM_HEIGHT, ROOM_HALF_D * 2.0)
    probe.update_mode = ReflectionProbe.UPDATE_ONCE
    probe.box_projection = true
    probe.intensity = 0.85
    probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
    probe.ambient_color = Color(0.80, 0.89, 0.97)
    probe.ambient_color_energy = 0.5
    _room_shell.add_child(probe)


func _add_hero_vapour_and_sparks() -> void:
    _ag_vapour_nodes.clear()
    # Swirling magenta/purple vapour billboards rising from the Hero bench purple flask
    var hero_origin := Vector3(2.15, 1.38, -0.04)  # Blender (2.15, 0.55 - 0.52 = 0.03) -> Godot Z ≈ -0.04
    for i in range(4):
        var quad := MeshInstance3D.new()
        quad.name = "HeroVapourRibbon_" + str(i)
        var qm := QuadMesh.new()
        qm.size = Vector2(0.55 + i * 0.14, 0.55 + i * 0.12)
        quad.mesh = qm
        quad.position = hero_origin + Vector3(0.0, 0.08 + i * 0.09, -0.02 * i)
        quad.rotation_degrees = Vector3(0.0, 35.0 + i * 42.0, 0.0)
        var vmat := ShaderMaterial.new()
        vmat.shader = VAPOUR_SHADER
        vmat.set_shader_parameter("vapour_color", Color(0.88, 0.34, 1.0, 0.34 if i < 2 else 0.22))
        vmat.set_shader_parameter("speed", 0.55 + i * 0.12)
        quad.material_override = vmat
        quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _room_shell.add_child(quad)
        _ag_vapour_nodes.append(quad)

    # Spark / bubble vapour particles rising around hero flask
    var particles := CPUParticles3D.new()
    particles.name = "HeroReactionParticles"
    particles.position = hero_origin
    particles.amount = 38 if not _ag_mobile_preset else 16
    particles.lifetime = 1.65
    particles.explosiveness = 0.0
    particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    particles.emission_sphere_radius = 0.22
    particles.direction = Vector3(0.0, 1.0, 0.0)
    particles.spread = 38.0
    particles.initial_velocity_min = 0.16
    particles.initial_velocity_max = 0.42
    particles.gravity = Vector3(0.0, 0.08, 0.0)
    var pm := SphereMesh.new()
    pm.radius = 0.011
    pm.height = 0.022
    pm.radial_segments = 6
    pm.rings = 4
    particles.mesh = pm
    var pmat := StandardMaterial3D.new()
    pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    pmat.albedo_color = Color(0.95, 0.38, 1.0, 0.92)
    pmat.emission_enabled = true
    pmat.emission = Color(0.95, 0.38, 1.0)
    pmat.emission_energy_multiplier = 2.0
    particles.material_override = pmat
    _room_shell.add_child(particles)


func _add_fixed_reference_cameras() -> void:
    # Saved fixed cameras resembling the 3 target reference viewpoints + eye-level burette
    var cam_specs := [
        ["CAM_A_EntryWide", Vector3(0.0, 1.62, -3.45), Vector3(0.0, 1.18, 0.85), 58.0],
        ["CAM_B_HeroBench", Vector3(-0.78, 1.62, -0.76), Vector3(-0.52, 1.48, 0.12), 46.0],
        ["CAM_C_OppositeCorner", Vector3(-2.75, 1.72, 2.75), Vector3(0.45, 1.05, -0.25), 58.0],
    ]
    for spec in cam_specs:
        var cam := Camera3D.new()
        cam.name = spec[0]
        cam.position = spec[1]
        cam.fov = float(spec[3])
        cam.current = false
        _room_shell.add_child(cam)
        cam.look_at(spec[2], Vector3.UP)


func _register_snap_stations() -> void:
    _ag_snap_stations = [
        {"name": "HeroLeftPlate", "position": Vector3(2.15, BENCH_TOP_Y + 0.12, -0.03), "radius": 0.24},
        {"name": "IslandSamplePad", "position": Vector3(-0.62, BENCH_TOP_Y + 0.12, 0.65), "radius": 0.24},
        {"name": "RightBluePlate", "position": Vector3(-3.84, BENCH_TOP_Y + 0.12, -0.25), "radius": 0.24},
    ]


func get_nearest_snap_station(world_pos: Vector3) -> Dictionary:
    var best: Dictionary = {}
    var best_d := 999.0
    for s in _ag_snap_stations:
        var d := world_pos.distance_to(s["position"] as Vector3)
        if d <= float(s["radius"]) and d < best_d:
            best_d = d
            best = s
    return best


func set_wing_powered(mission_id: StringName, powered: bool) -> void:
    super.set_wing_powered(mission_id, powered)
    for omni in _ag_power_lights:
        if is_instance_valid(omni):
            omni.light_energy = (1.35 if powered else 1.05)


func _on_visual_cue_requested(cue_id: StringName, payload: Dictionary) -> void:
    var intensity := clampf(float(payload.get("intensity", 0.7)), 0.0, 1.0)
    if cue_id == &"reaction_rate" or cue_id == &"reaction_pulse":
        for lmat in _ag_liquid_materials:
            lmat.set_shader_parameter("reaction_intensity", intensity)
            lmat.set_shader_parameter("swirl_speed", 0.75 + intensity * 1.65)


func _process(delta: float) -> void:
    super._process(delta)
    if _ag_titration_fx.is_empty():
        var apparatus := get_node_or_null("ExperimentApparatus") as Node3D
        if apparatus != null and apparatus.get_node_or_null("BuretteAssembly") != null:
            _ag_titration_fx = TitrationEnhancer.enhance_apparatus(apparatus, _ag_mobile_preset)
            # The visual upgrade mounts detailed GLBs after the mission is configured.
            # Re-apply the active glow so it follows the real model, not the hidden proxy.
            if not _tutorial_target_path.is_empty():
                var active_target := _tutorial_target_path
                set_tutorial_target("")
                set_tutorial_target(active_target)
    if not _ag_hands_enhanced:
        var game_root := get_parent()
        var player := game_root.get_node_or_null("Player") if game_root != null else null
        if player != null and player.get("_left_hand") != null:
            TitrationEnhancer.enhance_player_hands(player)
            _ag_hands_enhanced = true

    _update_titration_visuals(delta)

    # Drive subtle reaction intensity pulse onto liquid shaders
    var r := clampf(_reaction_rate_visual, 0.15, 1.0)
    for lmat in _ag_liquid_materials:
        lmat.set_shader_parameter("reaction_intensity", r)
        lmat.set_shader_parameter("swirl_speed", 0.75 + r * 1.35)
    for i in range(_ag_vapour_nodes.size()):
        var vn := _ag_vapour_nodes[i]
        if is_instance_valid(vn):
            vn.rotation.y += delta * (0.28 + i * 0.09)


func _update_titration_visuals(delta: float) -> void:
    var mission := get_node_or_null("TitrationMission")
    if mission == null:
        return
    var stopcock_pos := int(mission.get("_stopcock_position"))
    var state: Dictionary = mission.get("_state")
    var delivered_ml := float(state.get("trial_actual_base_ml", 0.0))
    var indicator_added := bool(state.get("indicator_present", false))
    var swirled := int(state.get("swirl_count", 0)) > 0
    var sample_in_flask := bool(state.get("sample_in_flask", false))

    # 1. Meniscus cap tracks top of BuretteLiquid
    var liq := _ag_titration_fx.get("burette_liquid") as MeshInstance3D
    var cap := _ag_titration_fx.get("meniscus_cap") as MeshInstance3D
    if is_instance_valid(liq) and is_instance_valid(cap):
        var cyl := liq.mesh as CylinderMesh
        var h := cyl.height * liq.scale.y if cyl != null else 1.2 * liq.scale.y
        cap.visible = liq.visible and h > 0.02
        cap.position = Vector3(0.0, liq.position.y + h * 0.5, 0.0)

    # 2. Burette drops / stream & flask splash particles
    var drops := _ag_titration_fx.get("burette_drops") as CPUParticles3D
    var splash := _ag_titration_fx.get("flask_splash") as CPUParticles3D
    var flowing := stopcock_pos > 0 and not bool(state.get("trial_complete", false)) and indicator_added and sample_in_flask
    if is_instance_valid(drops):
        drops.emitting = flowing
        drops.amount = 18 if stopcock_pos == 1 else 4
    if is_instance_valid(splash):
        splash.emitting = flowing

    # 3. Transient local pink swirl that fades on swirling before the endpoint
    if delivered_ml > _ag_last_delivered_ml + 0.001 and indicator_added:
        _ag_transient_pink = clampf(_ag_transient_pink + 0.45, 0.0, 1.0)
    _ag_last_delivered_ml = delivered_ml
    if swirled:
        _ag_transient_pink = maxf(0.0, _ag_transient_pink - delta * 1.45)
    else:
        _ag_transient_pink = maxf(0.0, _ag_transient_pink - delta * 0.35)


func interact_with(target: Object) -> void:
    if not (target is Node):
        return
    var action := str((target as Node).get_meta("rigor_station_action", ""))
    if action == "wear_goggles":
        _play_wear_goggles(target as Node3D)
        return
    if action == "wear_gloves":
        _play_wear_gloves(target as Node3D)
        return
    super.interact_with(target)


func _play_wear_goggles(station: Node3D) -> void:
    if _ag_goggles_equipping or _ag_goggles_equipped:
        return
    var camera := get_viewport().get_camera_3d()
    var prop := TitrationEnhancer.load_glb_scene(TitrationEnhancer.SAFETY_GLASSES_SCENE)
    if camera == null or prop == null:
        _ag_goggles_equipped = true
        if is_instance_valid(_hud) and _hud.has_method("set_goggles_worn"):
            _hud.call("set_goggles_worn", true)
        super.interact_with(station)
        return

    _ag_goggles_equipping = true
    var pickup := station.get_node_or_null("SafetyGlassesGLB") as Node3D
    var start_pos := pickup.global_position if is_instance_valid(pickup) else station.global_position
    var start_rot := (pickup.global_basis if is_instance_valid(pickup) else Basis.IDENTITY).orthonormalized()
    if is_instance_valid(pickup):
        pickup.visible = false

    prop.name = "SafetyGlassesEquipAnim"
    prop.scale = Vector3(1.65, 1.65, 1.65)
    add_child(prop)
    prop.global_transform = Transform3D(start_rot, start_pos)

    var tween := create_tween()
    tween.tween_method(func(t: float) -> void:
        if not is_instance_valid(prop) or not is_instance_valid(camera):
            return
        var eased := 1.0 - pow(1.0 - t, 3.0)
        var target_pos := camera.to_global(Vector3(0.0, -0.02, -0.14))
        var target_basis := camera.global_basis.orthonormalized()
        prop.global_position = start_pos.lerp(target_pos, eased)
        prop.global_basis = start_rot.slerp(target_basis, eased)
        var sc := lerpf(1.65, 1.05, eased)
        prop.scale = Vector3(sc, sc, sc)
    , 0.0, 1.0, 0.65)
    tween.tween_callback(func() -> void:
        if is_instance_valid(prop):
            prop.queue_free()
        _ag_goggles_equipping = false
        _ag_goggles_equipped = true
        if is_instance_valid(_hud) and _hud.has_method("set_goggles_worn"):
            _hud.call("set_goggles_worn", true)
        super.interact_with(station)
    )


func _play_wear_gloves(station: Node3D) -> void:
    if _ag_gloves_equipping or _ag_gloves_equipped:
        return
    var game_root := get_parent()
    var player := game_root.get_node_or_null("Player") if game_root != null else null
    var left_hand := player.get("_left_hand") as Node3D if player != null else null
    var right_hand := player.get("_right_hand") as Node3D if player != null else null
    if left_hand == null or right_hand == null:
        _ag_gloves_equipped = true
        super.interact_with(station)
        return

    _ag_gloves_equipping = true
    var pickup := station.get_node_or_null("LabGlovesGLB") as Node3D
    var start_pos := pickup.global_position if is_instance_valid(pickup) else station.global_position
    if is_instance_valid(pickup):
        pickup.visible = false

    var left_anim := TitrationEnhancer.load_glb_scene(TitrationEnhancer.RUBBER_GLOVE_LEFT_SCENE)
    var right_anim := TitrationEnhancer.load_glb_scene(TitrationEnhancer.RUBBER_GLOVE_RIGHT_SCENE)
    if left_anim == null or right_anim == null:
        _ag_gloves_equipping = false
        _ag_gloves_equipped = true
        super.interact_with(station)
        return
    var left_basis := TitrationEnhancer.get_glove_local_basis(false)
    var right_basis := TitrationEnhancer.get_glove_local_basis(true)
    var glove_scale := TitrationEnhancer.GLOVE_LOCAL_SCALE
    var glove_offset := TitrationEnhancer.GLOVE_LOCAL_POS
    left_anim.name = "LeftGloveEquipAnim"
    right_anim.name = "RightGloveEquipAnim"
    left_anim.global_transform = Transform3D(left_basis.scaled(glove_scale), start_pos)
    right_anim.global_transform = Transform3D(right_basis.scaled(glove_scale), start_pos + Vector3(0.08, 0.0, 0.0))
    add_child(left_anim)
    add_child(right_anim)
    right_anim.visible = false

    var tween := create_tween()
    # Phase 1: equip left glove onto LeftReachHand
    tween.tween_method(func(t: float) -> void:
        if not is_instance_valid(left_anim) or not is_instance_valid(left_hand):
            return
        var eased := 1.0 - pow(1.0 - t, 3.0)
        var target_pos := left_hand.to_global(glove_offset)
        var target_basis := (left_hand.global_basis.orthonormalized() * left_basis).orthonormalized()
        left_anim.global_transform = Transform3D(target_basis.scaled(glove_scale), start_pos.lerp(target_pos, eased))
    , 0.0, 1.0, 0.50)
    tween.tween_callback(func() -> void:
        if is_instance_valid(left_anim):
            left_anim.queue_free()
        TitrationEnhancer.apply_rubber_glove_to_hand(left_hand, false)
        if is_instance_valid(right_anim):
            right_anim.visible = true
    )
    # Phase 2: equip right glove onto RightReachHand
    tween.tween_method(func(t: float) -> void:
        if not is_instance_valid(right_anim) or not is_instance_valid(right_hand):
            return
        var eased := 1.0 - pow(1.0 - t, 3.0)
        var target_pos := right_hand.to_global(glove_offset)
        var target_basis := (right_hand.global_basis.orthonormalized() * right_basis).orthonormalized()
        right_anim.global_transform = Transform3D(target_basis.scaled(glove_scale), start_pos.lerp(target_pos, eased))
    , 0.0, 1.0, 0.50)
    tween.tween_callback(func() -> void:
        if is_instance_valid(right_anim):
            right_anim.queue_free()
        TitrationEnhancer.apply_rubber_glove_to_hand(right_hand, true)
        _ag_gloves_equipping = false
        _ag_gloves_equipped = true
        super.interact_with(station)
    )


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mb := event as InputEventMouseButton
        if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
            var game_root := get_parent()
            var player := game_root.get_node_or_null("Player") if game_root != null else null
            var target: Object = player.get("_look_target") if player != null else null
            if target is Node and (String((target as Node).name) == "StopcockHandle" or String((target as Node).name) == "BuretteAssembly"):
                var mission := get_node_or_null("TitrationMission")
                var stopcock := get_node_or_null("ExperimentApparatus/StopcockHandle")
                if mission != null and stopcock != null:
                    mission.call("interact_with", stopcock)
                    get_viewport().set_input_as_handled()
