extends Node3D
class_name RigorLabEnvironment
## Small runtime shell for the Chemistry Wing. Mission logic and world props live in
## scripts/lab/titration; Antigravity's child script owns the furnished room.

signal exit_requested
signal ar_requested
signal mastery_completed(mission_id: StringName, score: float, evidence: Dictionary)

const HUDScript = preload("res://scripts/lab/titration/titration_hud.gd")
const MissionScript = preload("res://scripts/lab/titration/titration_mission.gd")
const SeparationMissionScript = preload("res://scripts/lab/separation/separating_funnel_mission.gd")

var _mission: RigorMissionDefinition
var _hud: RigorTitrationHUD
var _hud_layer: CanvasLayer
var _xr_ui_viewport: SubViewport
var _external_camera: Camera3D
var _xr_enabled := false
var _room_shell: Node3D
var _apparatus_root: Node3D
var _chemistry_beaker: RigidBody3D
var _titration_mission: RigorTitrationMission
var _separation_mission: RigorSeparatingFunnelMission
var _chemistry_power_led: MeshInstance3D
var _chemistry_power_label: Label3D
var _chemistry_powered := false
var _reaction_rate_visual := 0.0


func _ready() -> void:
    _build_room_mounts()
    _hud_layer = CanvasLayer.new()
    _hud_layer.layer = 20
    add_child(_hud_layer)
    _hud = HUDScript.new() as RigorTitrationHUD
    _hud.name = "ChemistryTitrationHUD"
    _hud_layer.add_child(_hud)
    _titration_mission = MissionScript.new() as RigorTitrationMission
    _titration_mission.name = "TitrationMission"
    add_child(_titration_mission)
    _titration_mission.mastery_completed.connect(_on_mission_mastery_completed)
    _separation_mission = SeparationMissionScript.new() as RigorSeparatingFunnelMission
    _separation_mission.name = "SeparationMission"
    add_child(_separation_mission)


func configure(mission: RigorMissionDefinition, xr_enabled: bool, xr_ui_viewport: SubViewport = null, desktop_camera: Camera3D = null) -> void:
    _mission = mission
    _xr_enabled = xr_enabled
    _xr_ui_viewport = xr_ui_viewport
    _external_camera = desktop_camera
    if _external_camera != null:
        _external_camera.current = not xr_enabled
    _build_afterhours_chemistry_room()
    _remove_retired_kinetics_graphics()
    _titration_mission.configure(self, _hud)
    _separation_mission.configure(_apparatus_root, _hud)
    set_xr_mode(xr_enabled, xr_ui_viewport)
    set_wing_powered(mission.mission_id, false)


func _process(_delta: float) -> void:
    pass


func _remove_retired_kinetics_graphics() -> void:
    # Keep the furnished benches and generic glassware, but suppress the old
    # kinetics-only chalkboard and shock-tube schematic in the imported GLB.
    var room := _room_shell.get_node_or_null("AfterhoursFurnishedChemistryRoom")
    if room == null:
        return
    var stack: Array[Node] = [room]
    while not stack.is_empty():
        var current: Node = stack.pop_back()
        for child in current.get_children():
            stack.append(child)
        var node_name := String(current.name).to_lower()
        if node_name == "chalkboardpanel" or node_name == "safetyposter_schematic":
            if current is Node3D:
                (current as Node3D).visible = false


func _build_room_mounts() -> void:
    _room_shell = Node3D.new()
    _room_shell.name = "SpatialLearningStage"
    add_child(_room_shell)

    _apparatus_root = Node3D.new()
    _apparatus_root.name = "ExperimentApparatus"
    add_child(_apparatus_root)

    var floor_body := StaticBody3D.new()
    floor_body.name = "WalkableLearningFloor"
    floor_body.collision_layer = 1
    floor_body.collision_mask = 1
    floor_body.add_to_group("rigor_teleportable")
    _room_shell.add_child(floor_body)
    _add_chemistry_collision_box(floor_body, "FallbackFloor", Vector3(12.0, 0.20, 10.0), Vector3(0.0, -0.10, 0.0))

    var floor_mesh := MeshInstance3D.new()
    floor_mesh.name = "FallbackFloorVisual"
    var box := BoxMesh.new()
    box.size = Vector3(12.0, 0.20, 10.0)
    floor_mesh.mesh = box
    floor_mesh.position.y = -0.10
    floor_mesh.material_override = _material(Color("#56616A"), 0.88)
    _room_shell.add_child(floor_mesh)


func _build_afterhours_chemistry_room() -> void:
    _build_chemistry_power_relay()


func _build_chemistry_power_relay() -> void:
    var relay := Node3D.new()
    relay.name = "ChemistryPowerRelay"
    _room_shell.add_child(relay)

    var housing := MeshInstance3D.new()
    housing.name = "RelayHousing"
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(0.16, 0.78, 0.70)
    housing.mesh = housing_mesh
    housing.position = Vector3(3.85, 1.85, 2.65)
    housing.material_override = _material(Color("#263D52"), 0.34)
    relay.add_child(housing)

    var led := MeshInstance3D.new()
    led.name = "PowerIndicator"
    var led_mesh := SphereMesh.new()
    led_mesh.radius = 0.09
    led_mesh.height = 0.18
    led.mesh = led_mesh
    led.position = Vector3(3.72, 2.08, 2.65)
    var led_material := StandardMaterial3D.new()
    led_material.albedo_color = Color("#E3A864")
    led_material.emission_enabled = true
    led_material.emission = Color("#E3A864")
    led_material.emission_energy_multiplier = 0.15
    led.material_override = led_material
    relay.add_child(led)
    _chemistry_power_led = led

    var label := Label3D.new()
    label.name = "PowerStatusLabel"
    label.text = "LAB POWER  /  OFFLINE"
    label.font_size = 12
    label.pixel_size = 0.0048
    label.modulate = Color("#E3A864")
    label.position = Vector3(3.70, 1.78, 2.65)
    label.rotation.y = PI
    relay.add_child(label)
    _chemistry_power_label = label


func set_wing_powered(mission_id: StringName, powered: bool) -> void:
    if mission_id != &"mystery_bottle":
        return
    _chemistry_powered = powered
    var colour := Color("#61D6A5") if powered else Color("#E3A864")
    if is_instance_valid(_chemistry_power_led):
        var material := _chemistry_power_led.material_override as StandardMaterial3D
        if material != null:
            material.albedo_color = colour
            material.emission = colour
            material.emission_energy_multiplier = 1.15 if powered else 0.15
    if is_instance_valid(_chemistry_power_label):
        _chemistry_power_label.text = "LAB POWER  /  RESTORED" if powered else "LAB POWER  /  OFFLINE"
        _chemistry_power_label.modulate = colour
    if powered and is_instance_valid(_hud):
        _hud.show_notice("LAB POWER RESTORED  /  THE UNKNOWN HCl RESULT IS ACCEPTED")


func get_interaction_prompt(target: Object) -> String:
    if not (target is Node):
        return ""
    var node := target as Node
    var description := str(node.get_meta("rigor_prompt", "LAB OBJECT")).strip_edges()
    description = description.trim_prefix("E  /  ").trim_prefix("E / ").trim_prefix("USE  /  ")
    var use_hint := "TRIGGER  USE" if _xr_enabled else "E  USE"
    if node is RigidBody3D and node.is_in_group("rigor_grabbable"):
        var pickup_hint := "GRIP  PICK UP" if _xr_enabled else "F  PICK UP"
        return description + "\n" + use_hint + "   ·   " + pickup_hint
    return description + "   ·   " + use_hint


func set_interaction_prompt(message: String) -> void:
    if is_instance_valid(_hud):
        var fallback := "WASD MOVE   ·   MOUSE LOOK   ·   E USE   ·   F PICK UP" if not _xr_enabled else "POINT TO TARGET   ·   TRIGGER USE   ·   GRIP PICK UP"
        _hud.set_prompt(message if not message.is_empty() else fallback)


func interact_with(target: Object) -> void:
    if not (target is Node):
        return
    var action := str((target as Node).get_meta("rigor_station_action", ""))
    if action.begins_with("separation_"):
        if is_instance_valid(_separation_mission):
            _separation_mission.interact_with(target)
    elif is_instance_valid(_titration_mission):
        _titration_mission.interact_with(target)


func set_xr_mode(enabled: bool, xr_ui_viewport: SubViewport = null) -> void:
    _xr_enabled = enabled
    if xr_ui_viewport != null:
        _xr_ui_viewport = xr_ui_viewport
    if is_instance_valid(_external_camera):
        _external_camera.current = not enabled
    if not is_instance_valid(_hud):
        return
    if enabled and is_instance_valid(_xr_ui_viewport):
        _hud.reparent(_xr_ui_viewport)
        _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    elif is_instance_valid(_hud_layer):
        _hud.reparent(_hud_layer)
        _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func set_ar_visual_mode(enabled: bool) -> void:
    if is_instance_valid(_room_shell):
        _room_shell.visible = not enabled
    if is_instance_valid(_apparatus_root):
        _apparatus_root.visible = true


func _on_mission_mastery_completed(mission_id: StringName, score: float, evidence: Dictionary) -> void:
    mastery_completed.emit(mission_id, score, evidence.duplicate(true))


func _add_chemistry_collision_box(parent: StaticBody3D, node_name: String, size: Vector3, position: Vector3) -> void:
    var collision := CollisionShape3D.new()
    collision.name = node_name
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    collision.position = position
    parent.add_child(collision)


func _material(colour: Color, roughness: float, emission_energy: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = colour
    material.roughness = roughness
    material.metallic = 0.04
    if emission_energy > 0.0:
        material.emission_enabled = true
        material.emission = colour
        material.emission_energy_multiplier = emission_energy
    return material
