extends Node3D
class_name RigorCampusWorld

signal mission_requested(mission_id: StringName)

const CatalogScript = preload("res://scripts/catalog/mission_catalog.gd")

const FLOOR := Color("#111C2A")
const WALL := Color("#1B2A3B")
const WALL_LIGHT := Color("#26394B")
const METAL := Color("#637D93")
const GLASS := Color(0.30, 0.67, 0.82, 0.18)

var _mission_spawns: Dictionary = {}
var _mission_room_transforms: Dictionary = {}
var _return_spawns: Dictionary = {}
var _door_areas: Dictionary = {}
var _visited: Dictionary = {}
var _mission_definitions: Array = []


func _ready() -> void:
    _mission_definitions = CatalogScript.get_all()
    _build_campus()


func get_mission_spawn(mission_id: StringName) -> Transform3D:
    return _mission_spawns.get(mission_id, Transform3D(Basis.IDENTITY, Vector3.ZERO))


func get_return_spawn(mission_id: StringName) -> Transform3D:
    return _return_spawns.get(mission_id, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 2.0)))


func get_room_transform(mission_id: StringName) -> Transform3D:
    return _mission_room_transforms.get(mission_id, Transform3D.IDENTITY)


func set_facility_enabled(enabled: bool) -> void:
    var static_bodies := find_children("*", "StaticBody3D", true, false)
    for node: Node in static_bodies:
        var body := node as StaticBody3D
        body.collision_layer = 1 if enabled else 0
        body.collision_mask = 1 if enabled else 0

    var interaction_areas := find_children("*", "Area3D", true, false)
    for node: Node in interaction_areas:
        var area := node as Area3D
        area.collision_layer = 2 if enabled else 0
        area.collision_mask = 0
        area.monitoring = enabled
        area.monitorable = enabled


func get_visited_count() -> int:
    return _visited.size()


func get_mission_for_interactable(target: Object) -> StringName:
    if target is Node and (target as Node).has_meta("rigor_mission_id"):
        return StringName(str((target as Node).get_meta("rigor_mission_id")))
    return &""


func get_prompt_for_interactable(target: Object) -> String:
    if target is Node and (target as Node).has_meta("rigor_prompt"):
        return str((target as Node).get_meta("rigor_prompt"))
    return "INTERACT"


func enter_interactable(target: Object) -> void:
    var mission_id := get_mission_for_interactable(target)
    if mission_id == &"":
        return
    _visited[mission_id] = true
    mission_requested.emit(mission_id)


func _build_campus() -> void:
    _build_atrium()
    _build_corridor()
    var room_order := [
        &"pendulum", &"beam", &"reaction_landscape", &"diffusion",
        &"climate_co2", &"earthquake_catalog", &"openflume_piv",
        &"exoplanet_population", &"battery_ocv", &"monsoon_city"
    ]
    var row_positions := [-5.0, -15.0, -25.0, -35.0, -45.0]
    for index in range(room_order.size()):
        var mission_id: StringName = room_order[index]
        var row := int(index / 2)
        var side := -1.0 if index % 2 == 0 else 1.0
        var room_center := Vector3(side * 9.2, 0.0, row_positions[row])
        var definition := CatalogScript.get_by_id(mission_id)
        if definition == null:
            continue
        _build_lab_module(definition, room_center, side, index + 1)
        var facing_into_room := Vector3(side, 0.0, 0.0)
        var room_yaw := atan2(-facing_into_room.x, -facing_into_room.z)
        var room_basis := Basis(Vector3.UP, room_yaw)
        var room_transform := Transform3D(room_basis, room_center)
        _mission_room_transforms[mission_id] = room_transform
        _mission_spawns[mission_id] = room_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 2.7))
        _return_spawns[mission_id] = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, room_center.z + 3.1))


func _build_atrium() -> void:
    _add_static_box(Vector3(20.0, 0.24, 13.0), Vector3(0.0, -0.18, 3.0), FLOOR)
    _add_static_box(Vector3(20.0, 0.3, 0.5), Vector3(0.0, 3.4, 10.0), WALL)
    _add_static_box(Vector3(0.5, 3.7, 8.5), Vector3(-10.0, 1.65, 5.75), WALL)
    _add_static_box(Vector3(0.5, 3.7, 8.5), Vector3(10.0, 1.65, 5.75), WALL)

    _add_box(Vector3(0.35, 0.25, 12.0), Vector3(-8.5, 3.35, 3.0), Color("#2F5368"), true, 0.45)
    _add_box(Vector3(0.35, 0.25, 12.0), Vector3(8.5, 3.35, 3.0), Color("#2F5368"), true, 0.45)
    _add_box(Vector3(18.0, 0.08, 0.12), Vector3(0.0, 3.05, 2.6), Color("#5CCBD7"), true, 1.1)

    _add_wall_text("RIGOR XR", Vector3(0.0, 2.92, 7.8), 0.018, Color("#E9F2FA"))
    _add_wall_text("SCIENTIFIC DISCOVERY CAMPUS  /  FIELD LABORATORIES", Vector3(0.0, 2.36, 7.78), 0.0055, Color("#92B1C6"))
    _add_box(Vector3(6.4, 0.18, 1.8), Vector3(0.0, 0.98, 5.2), Color("#263D52"), true, 0.45)
    _add_box(Vector3(5.9, 0.06, 1.4), Vector3(0.0, 1.1, 5.2), Color("#0B1624"), true, 0.0)
    _add_wall_text("EXPEDITION DIRECTORY", Vector3(0.0, 1.78, 4.2), 0.0085, Color("#69D9E6"))
    _add_wall_text("10 INVESTIGATIONS   /   OPEN DATA   /   BLIND REPLICATION", Vector3(0.0, 1.34, 4.2), 0.0048, Color("#A9BBC9"))

    # Restrained architectural lighting frames the atrium instead of leaving
    # the welcome wall as a floating title in a dark void.
    _add_box(Vector3(0.035, 2.75, 0.045), Vector3(-7.3, 1.85, 9.72), Color("#3D7184"), false, 0.55)
    _add_box(Vector3(0.035, 2.75, 0.045), Vector3(7.3, 1.85, 9.72), Color("#3D7184"), false, 0.55)
    _add_box(Vector3(14.65, 0.035, 0.045), Vector3(0.0, 3.25, 9.72), Color("#3D7184"), false, 0.55)
    _add_box(Vector3(14.65, 0.025, 0.045), Vector3(0.0, 0.48, 9.72), Color("#294B60"), false, 0.28)
    for display_x in [-5.2, 5.2]:
        _add_box(Vector3(2.25, 1.05, 0.14), Vector3(display_x, 1.88, 9.68), Color("#102337"), false, 0.08)
        _add_box(Vector3(1.82, 0.035, 0.035), Vector3(display_x, 2.25, 9.58), Color("#4E9DA5"), false, 0.65)
        _add_box(Vector3(1.82, 0.022, 0.035), Vector3(display_x, 1.48, 9.58), Color("#36566A"), false, 0.16)
    _add_wall_text("OBSERVED  /  MODELLED  /  REPRODUCIBLE", Vector3(-5.2, 1.95, 9.55), 0.0055, Color("#A8CBD4"))
    _add_wall_text("TEN INVESTIGATIONS  /  NINE DISCIPLINES", Vector3(5.2, 1.95, 9.55), 0.0055, Color("#A8CBD4"))

    for index in range(12):
        var x := -7.5 + float(index) * 1.36
        _add_box(Vector3(0.64, 0.025, 0.64), Vector3(x, -0.045, -2.0), Color("#21374A"))
        _add_box(Vector3(0.08, 0.012, 0.08), Vector3(x, -0.025, -2.0), Color("#5CCBD7"), false, 1.0)

    for pillar_x in [-8.7, 8.7]:
        for pillar_z in [2.4, 8.0]:
            _add_static_box(Vector3(0.42, 3.45, 0.42), Vector3(pillar_x, 1.55, pillar_z), WALL_LIGHT)


func _build_corridor() -> void:
    _add_static_box(Vector3(10.8, 0.24, 52.0), Vector3(0.0, -0.18, -24.0), FLOOR, true)
    _add_static_box(Vector3(0.28, 3.6, 52.0), Vector3(-13.6, 1.6, -24.0), WALL)
    _add_static_box(Vector3(0.28, 3.6, 52.0), Vector3(13.6, 1.6, -24.0), WALL)
    _add_box(Vector3(0.16, 0.08, 50.0), Vector3(-4.6, 3.12, -24.0), Color("#3D667A"), true, 0.65)
    _add_box(Vector3(0.16, 0.08, 50.0), Vector3(4.6, 3.12, -24.0), Color("#3D667A"), true, 0.65)

    for row in range(5):
        var z := -5.0 - float(row) * 10.0
        _add_box(Vector3(0.12, 0.02, 8.2), Vector3(0.0, -0.025, z), Color("#304B61"))
        _add_box(Vector3(0.08, 0.012, 0.7), Vector3(0.0, -0.005, z), Color("#65D9E6"), false, 1.0)
        _add_box(Vector3(1.2, 0.07, 0.12), Vector3(0.0, 3.1, z), Color("#4F7188"))
        var light := OmniLight3D.new()
        light.position = Vector3(0.0, 2.95, z)
        light.light_color = Color("#B5DDEB")
        light.light_energy = 0.32
        light.omni_range = 5.5
        add_child(light)




func _build_lab_module(mission: RigorMissionDefinition, center: Vector3, side: float, index: int) -> void:
    var accent := _accent_for(mission.mission_id)
    var half := 4.2
    _add_static_box(Vector3(8.4, 0.22, 8.4), center + Vector3(0.0, -0.16, 0.0), Color("#182638"), true)
    _add_static_box(Vector3(8.4, 3.65, 0.24), center + Vector3(0.0, 1.72, -half), WALL)
    _add_static_box(Vector3(8.4, 3.65, 0.24), center + Vector3(0.0, 1.72, half), WALL)
    _add_static_box(Vector3(8.4, 0.18, 8.4), center + Vector3(0.0, 3.55, 0.0), Color("#1A2B3C"))

    var entrance_x := center.x - side * half
    var opposite_x := center.x + side * half
    _add_static_box(Vector3(0.24, 3.65, 8.4), Vector3(opposite_x, 1.72, center.z), WALL)
    for z_sign in [-1.0, 1.0]:
        _add_static_box(Vector3(0.24, 3.65, 2.55), Vector3(entrance_x, 1.72, center.z + z_sign * 2.93), WALL)
    _add_static_box(Vector3(0.28, 0.32, 8.4), Vector3(entrance_x, 3.38, center.z), WALL_LIGHT)

    for z_sign in [-1.0, 1.0]:
        _add_box(Vector3(0.035, 2.8, 0.035), Vector3(entrance_x, 1.45, center.z + z_sign * 1.63), accent, false, 1.5)
    _add_box(Vector3(0.06, 0.07, 3.25), Vector3(entrance_x, 3.0, center.z), accent, false, 0.9)

    var door := Area3D.new()
    door.name = "Door_" + String(mission.mission_id)
    door.collision_layer = 2
    door.collision_mask = 0
    door.add_to_group("rigor_interactable")
    door.set_meta("rigor_mission_id", String(mission.mission_id))
    door.set_meta("rigor_prompt", "ENTER  /  " + mission.title.to_upper())
    var door_shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(2.1, 2.3, 3.0)
    door_shape.shape = box
    door_shape.position = Vector3(entrance_x, 1.2, center.z)
    door.add_child(door_shape)
    add_child(door)
    _door_areas[mission.mission_id] = door

    _add_door_sign(mission, entrance_x, center.z, side, accent, index)

    var bench_x := center.x - side * 1.7
    _add_box(Vector3(2.8, 0.14, 1.0), Vector3(bench_x, 0.92, center.z - 1.7), Color("#263C50"), true, 0.1)
    for x_offset in [-1.2, 1.2]:
        _add_static_box(Vector3(0.12, 0.9, 0.12), Vector3(bench_x + x_offset, 0.42, center.z - 1.7), Color("#4B6278"))
    _add_box(Vector3(2.4, 0.06, 0.72), Vector3(bench_x, 1.04, center.z - 1.7), Color("#0A1623"), true, 0.05)
    _add_box(Vector3(1.3, 0.025, 0.05), Vector3(bench_x, 1.10, center.z - 2.04), accent, false, 1.4)

    _add_box(Vector3(0.13, 1.5, 0.18), Vector3(center.x + side * 2.9, 0.78, center.z - 2.9), Color("#385268"), true, 0.12)
    for shelf_index in range(3):
        _add_box(Vector3(1.1, 0.07, 0.8), Vector3(center.x + side * 2.25, 0.5 + shelf_index * 0.45, center.z + 0.2), Color("#33495D"), true, 0.0)
    _add_box(Vector3(1.2, 0.04, 1.2), Vector3(center.x, 3.25, center.z - 2.0), accent, false, 0.8)


func _add_door_sign(mission: RigorMissionDefinition, entrance_x: float, room_z: float, side: float, accent: Color, index: int) -> void:
    var label_rotation := -PI * 0.5 if side > 0.0 else PI * 0.5
    var discipline := Label3D.new()
    discipline.text = "%02d  /  %s" % [index, mission.discipline]
    discipline.position = Vector3(entrance_x - side * 0.03, 3.38, room_z)
    discipline.rotation.y = label_rotation
    discipline.font_size = 22
    discipline.pixel_size = 0.014
    discipline.modulate = accent
    discipline.outline_size = 4
    discipline.outline_modulate = Color("#07121D")
    discipline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(discipline)

    var title := Label3D.new()
    title.text = mission.title.to_upper()
    title.position = Vector3(entrance_x - side * 0.04, 3.08, room_z)
    title.rotation.y = label_rotation
    title.font_size = 19
    title.pixel_size = 0.012
    title.modulate = Color("#E1EDF5")
    title.outline_size = 4
    title.outline_modulate = Color("#07121D")
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(title)

    var prompt := Label3D.new()
    prompt.text = "E  /  ENTER LAB"
    prompt.position = Vector3(entrance_x - side * 0.04, 2.81, room_z)
    prompt.rotation.y = label_rotation
    prompt.font_size = 16
    prompt.pixel_size = 0.01
    prompt.modulate = accent
    prompt.outline_size = 3
    prompt.outline_modulate = Color("#07121D")
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(prompt)


func _accent_for(mission_id: StringName) -> Color:
    match mission_id:
        &"pendulum": return Color("#63D7E4")
        &"beam": return Color("#D2A76F")
        &"reaction_landscape": return Color("#E58D71")
        &"diffusion": return Color("#83CDA8")
        &"climate_co2": return Color("#75A9D8")
        &"earthquake_catalog": return Color("#E47C78")
        &"openflume_piv": return Color("#5DA7E8")
        &"exoplanet_population": return Color("#A997E5")
        &"battery_ocv": return Color("#A7C86D")
        &"monsoon_city": return Color("#69C5A6")
    return Color("#64C9D8")


func _add_wall_text(value: String, position: Vector3, pixel_size: float, color: Color) -> void:
    var label := Label3D.new()
    label.text = value
    label.position = position
    label.font_size = 32 if pixel_size > 0.02 else 20
    label.pixel_size = pixel_size
    label.rotation.y = PI
    label.modulate = color
    label.outline_size = 2
    label.outline_modulate = Color("#07121D")
    add_child(label)


func _add_static_box(size: Vector3, position: Vector3, color: Color, teleportable: bool = false) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.position = position
    body.collision_layer = 1
    body.collision_mask = 1
    if teleportable:
        body.add_to_group("rigor_teleportable")
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _material(color)
    body.add_child(mesh_instance)
    var collision := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = size
    collision.shape = box
    body.add_child(collision)
    add_child(body)
    return body


func _add_box(size: Vector3, position: Vector3, color: Color, collision: bool = false, emission: float = 0.0) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.material_override = _material(color, emission)
    instance.position = position
    add_child(instance)
    if collision:
        var body := StaticBody3D.new()
        body.position = position
        var collider := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        collider.shape = shape
        body.add_child(collider)
        add_child(body)


func _material(color: Color, emission_energy: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.76
    material.metallic = 0.18
    if color.a < 1.0:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
        material.cull_mode = BaseMaterial3D.CULL_DISABLED
    if emission_energy > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission_energy
    return material
