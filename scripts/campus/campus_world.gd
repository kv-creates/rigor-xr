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
var _door_power_rings: Dictionary = {}
var _door_power_labels: Dictionary = {}
var _door_power_lights: Dictionary = {}
var _powered_missions: Dictionary = {}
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


func set_mission_powered(mission_id: StringName, powered: bool) -> void:
    _powered_missions[mission_id] = powered
    var ring := _door_power_rings.get(mission_id) as MeshInstance3D
    var label := _door_power_labels.get(mission_id) as Label3D
    var light := _door_power_lights.get(mission_id) as OmniLight3D
    var door := _door_areas.get(mission_id) as Area3D
    var colour := Color("#55D6A2") if powered else Color("#E4A85F")
    if is_instance_valid(ring):
        var material := ring.material_override as StandardMaterial3D
        if material != null:
            material.albedo_color = colour
            material.emission = colour
            material.emission_energy_multiplier = 0.72 if powered else 0.12
    if is_instance_valid(label):
        label.text = "POWER RESTORED" if powered else "POWER OFFLINE"
        label.modulate = colour
    if is_instance_valid(light):
        light.light_color = colour
        light.light_energy = 0.72 if powered else 0.12
    if is_instance_valid(door):
        door.set_meta("rigor_powered", powered)


func is_mission_powered(mission_id: StringName) -> bool:
    return bool(_powered_missions.get(mission_id, false))


func get_powered_count() -> int:
    var count := 0
    for value: Variant in _powered_missions.values():
        if bool(value):
            count += 1
    return count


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
    var room_order: Array[StringName] = []
    for definition: RigorMissionDefinition in _mission_definitions:
        room_order.append(definition.mission_id)
    for index in range(room_order.size()):
        var mission_id: StringName = room_order[index]
        var row := int(index / 2)
        var side := -1.0 if index % 2 == 0 else 1.0
        var room_center := Vector3(side * 9.2, 0.0, -5.0 - float(row) * 10.0)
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
    _add_wall_text("SPATIAL LEARNING STUDIO  /  LEARN BY DOING", Vector3(0.0, 2.36, 7.78), 0.0055, Color("#92B1C6"))
    # A compact physical welcome plinth keeps the atrium open instead of
    # throwing a giant hard-edged shadow across the learner's approach.
    _add_box(Vector3(4.6, 0.14, 0.88), Vector3(0.0, 0.56, 5.2), Color("#34464D"), true, 0.22)
    _add_box(Vector3(4.25, 0.055, 0.72), Vector3(0.0, 0.66, 5.2), Color("#17262D"), true, 0.0)
    _add_wall_text("TEN SCIENCE LABS", Vector3(0.0, 1.52, 4.72), 0.0085, Color("#69D9E6"))
    _add_wall_text("EXPLORE  /  BUILD  /  DISCOVER", Vector3(0.0, 1.22, 4.72), 0.0048, Color("#A9BBC9"))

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
    _add_wall_text("TEN HANDS-ON LABS  /  EXPLORE TO MASTER", Vector3(5.2, 1.95, 9.55), 0.0055, Color("#A8CBD4"))

    for index in range(12):
        var x := -7.5 + float(index) * 1.36
        _add_box(Vector3(0.64, 0.025, 0.64), Vector3(x, -0.045, -2.0), Color("#21374A"))
        _add_box(Vector3(0.08, 0.012, 0.08), Vector3(x, -0.025, -2.0), Color("#5CCBD7"), false, 1.0)

    for pillar_x in [-8.7, 8.7]:
        for pillar_z in [2.4, 8.0]:
            _add_static_box(Vector3(0.42, 3.45, 0.42), Vector3(pillar_x, 1.55, pillar_z), WALL_LIGHT)

    # Layered concrete-and-steel arrival court. These details give the learner
    # real spatial landmarks before they reach the four laboratory doors.
    _add_box(Vector3(3.35, 0.022, 10.8), Vector3(0.0, -0.038, 2.85), Color("#273840"))
    for edge_x in [-1.72, 1.72]:
        _add_box(Vector3(0.026, 0.012, 10.2), Vector3(edge_x, -0.022, 2.85), Color("#6BAEAA"), false, 0.32)
    for tile_index in range(15):
        var tile_z := -1.55 + float(tile_index) * 0.62
        _add_box(Vector3(3.05, 0.014, 0.018), Vector3(0.0, -0.020, tile_z), Color("#43535A"))

    # Exposed canopy beams and suspended practicals frame the entry without
    # turning the entire space into a flat, empty hall.
    for beam_index in range(3):
        var beam_z := -1.25 + float(beam_index) * 4.7
        _add_box(Vector3(18.0, 0.13, 0.24), Vector3(0.0, 3.47, beam_z), Color("#35474E"))
        _add_box(Vector3(18.0, 0.026, 0.045), Vector3(0.0, 3.37, beam_z + 0.16), Color("#A78559"), false, 0.20)
        var canopy_light := OmniLight3D.new()
        canopy_light.name = "AtriumPractical_%02d" % beam_index
        canopy_light.position = Vector3(0.0, 3.0, beam_z)
        canopy_light.light_color = Color("#D8C09A")
        canopy_light.light_energy = 0.42
        canopy_light.omni_range = 7.0
        canopy_light.shadow_enabled = false
        add_child(canopy_light)

    # Planters and broadleaf low-poly trees break up the side walls and give
    # the otherwise clean atrium believable human scale.
    for side in [-1.0, 1.0]:
        var planter_x: float = float(side) * 7.15
        _add_static_box(Vector3(1.55, 0.36, 2.85), Vector3(planter_x, 0.10, 2.15), Color("#34423E"))
        _add_box(Vector3(1.43, 0.08, 2.68), Vector3(planter_x, 0.31, 2.15), Color("#52634F"))
        for tree_index in range(3):
            var tree_z := 1.15 + float(tree_index) * 1.0
            var trunk := MeshInstance3D.new()
            var trunk_mesh := BoxMesh.new()
            trunk_mesh.size = Vector3(0.13, 0.92, 0.13)
            trunk.mesh = trunk_mesh
            trunk.position = Vector3(planter_x, 0.83, tree_z)
            trunk.material_override = _material(Color("#655441"))
            add_child(trunk)
            var crown := MeshInstance3D.new()
            var crown_mesh := SphereMesh.new()
            crown_mesh.radius = 0.48
            crown_mesh.height = 0.82
            crown_mesh.radial_segments = 9
            crown_mesh.rings = 5
            crown.mesh = crown_mesh
            crown.position = Vector3(planter_x, 1.48, tree_z)
            crown.material_override = _material(Color("#526B50"))
            add_child(crown)
            var crown_highlight := MeshInstance3D.new()
            var highlight_mesh := SphereMesh.new()
            highlight_mesh.radius = 0.31
            highlight_mesh.height = 0.54
            highlight_mesh.radial_segments = 8
            highlight_mesh.rings = 4
            crown_highlight.mesh = highlight_mesh
            crown_highlight.position = Vector3(planter_x - side * 0.18, 1.70, tree_z - 0.12)
            crown_highlight.material_override = _material(Color("#708267"))
            add_child(crown_highlight)

        # Low utility benches and warm bollard lights sit outside the clear
        # central route so they decorate the scene without blocking movement.
        var bench_x: float = float(side) * 5.15
        _add_box(Vector3(2.2, 0.10, 0.42), Vector3(bench_x, 0.48, 5.35), Color("#6B6658"))
        _add_box(Vector3(2.2, 0.08, 0.10), Vector3(bench_x, 0.83, 5.18), Color("#46575A"))
        for leg_side in [-1.0, 1.0]:
            _add_box(Vector3(0.10, 0.42, 0.10), Vector3(bench_x + leg_side * 0.82, 0.26, 5.35), Color("#39484B"))
        for lamp_index in range(2):
            var lamp_z := 0.35 + float(lamp_index) * 3.3
            _add_box(Vector3(0.12, 0.72, 0.12), Vector3(side * 5.95, 0.34, lamp_z), Color("#48575A"))
            _add_box(Vector3(0.24, 0.045, 0.24), Vector3(side * 5.95, 0.73, lamp_z), Color("#D0A96F"), false, 0.75)
            var path_light := OmniLight3D.new()
            path_light.position = Vector3(side * 5.95, 0.84, lamp_z)
            path_light.light_color = Color("#D4B17B")
            path_light.light_energy = 0.24
            path_light.omni_range = 2.7
            add_child(path_light)

    # Ribbed metal fins and glazing add a readable skyline to the atrium.
    for side in [-1.0, 1.0]:
        for fin_index in range(5):
            var fin_z := -0.9 + float(fin_index) * 2.05
            _add_box(Vector3(0.12, 2.9, 0.18), Vector3(side * 9.45, 1.78, fin_z), Color("#4A5C60"))
            _add_box(Vector3(0.035, 2.55, 0.055), Vector3(side * 9.35, 1.82, fin_z), Color("#6D9DA0"), false, 0.18)


func _build_corridor() -> void:
    var row_count := maxi(2, ceili(float(_mission_definitions.size()) / 2.0))
    var corridor_length := 10.0 * float(row_count) + 8.0
    var corridor_center_z := -corridor_length * 0.5
    _add_static_box(Vector3(10.8, 0.24, corridor_length), Vector3(0.0, -0.18, corridor_center_z), FLOOR, true)
    _add_static_box(Vector3(0.28, 3.6, corridor_length), Vector3(-13.6, 1.6, corridor_center_z), WALL)
    _add_static_box(Vector3(0.28, 3.6, corridor_length), Vector3(13.6, 1.6, corridor_center_z), WALL)
    _add_box(Vector3(0.16, 0.08, corridor_length - 2.0), Vector3(-4.6, 3.12, corridor_center_z), Color("#3D667A"), true, 0.65)
    _add_box(Vector3(0.16, 0.08, corridor_length - 2.0), Vector3(4.6, 3.12, corridor_center_z), Color("#3D667A"), true, 0.65)

    for row in range(row_count):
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

    # A visible circular power relay makes wing state legible from the hub.
    # Amber means the room has not yet been mastered; green means its learning
    # check has been completed and the local record has been saved.
    var relay := MeshInstance3D.new()
    relay.name = "PowerIndicator_" + String(mission.mission_id)
    var relay_mesh := TorusMesh.new()
    relay_mesh.inner_radius = 0.34
    relay_mesh.outer_radius = 0.43
    relay_mesh.rings = 32
    relay_mesh.ring_segments = 12
    relay.mesh = relay_mesh
    var relay_material := StandardMaterial3D.new()
    relay_material.albedo_color = Color("#E4A85F")
    relay_material.metallic = 0.12
    relay_material.roughness = 0.28
    relay_material.emission_enabled = true
    relay_material.emission = Color("#E4A85F")
    relay_material.emission_energy_multiplier = 0.12
    relay.material_override = relay_material
    relay.position = Vector3(entrance_x - side * 0.06, 2.12, center.z)
    relay.rotation.y = PI * 0.5
    add_child(relay)
    _door_power_rings[mission.mission_id] = relay

    var power_label := Label3D.new()
    power_label.name = "PowerLabel_" + String(mission.mission_id)
    power_label.text = "POWER OFFLINE"
    power_label.position = Vector3(entrance_x - side * 0.08, 2.82, center.z)
    power_label.rotation.y = -PI * 0.5 if side > 0.0 else PI * 0.5
    power_label.font_size = 13
    power_label.pixel_size = 0.009
    power_label.modulate = Color("#E4A85F")
    power_label.outline_size = 3
    power_label.outline_modulate = Color("#07121D")
    power_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    add_child(power_label)
    _door_power_labels[mission.mission_id] = power_label

    var power_light := OmniLight3D.new()
    power_light.name = "PowerRelayLight_" + String(mission.mission_id)
    power_light.position = Vector3(entrance_x - side * 0.22, 2.12, center.z)
    power_light.light_color = Color("#E4A85F")
    power_light.light_energy = 0.12
    power_light.omni_range = 2.8
    power_light.shadow_enabled = false
    add_child(power_light)
    _door_power_lights[mission.mission_id] = power_light
    _powered_missions[mission.mission_id] = false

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
    prompt.text = "E  /  ENTER WORLD"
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
