extends Node3D
class_name RigorLabEnvironment

signal exit_requested
signal ar_requested
signal mastery_completed(mission_id: StringName, score: float, evidence: Dictionary)

const HUDScript = preload("res://scripts/ui/experiment_hud.gd")
const DesktopCameraScript = preload("res://scripts/lab/desktop_orbit_camera.gd")
const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const CapsuleManagerScript = preload("res://scripts/core/capsule_manager.gd")
const EvidenceApparatusScript = preload("res://scripts/lab/evidence_apparatus.gd")
const BreakableSampleScript = preload("res://scripts/lab/breakable_sample.gd")

var _mission: RigorMissionDefinition
var _hud: RigorExperimentHUD
var _hud_layer: CanvasLayer
var _xr_ui_viewport: SubViewport
var _desktop_camera: RigorDesktopOrbitCamera
var _science_adapter: RigorScienceAdapter
var _prediction: Dictionary = {}
var _game_parameters: Dictionary = {}
var _console_value_labels: Dictionary = {}
var _file_dialog: FileDialog
var _earthquake_globe: MeshInstance3D
var _external_camera: Camera3D
var _xr_enabled := false
var _apparatus_root: Node3D
var _room_shell: Node3D
var _pendulum_rig: Node3D
var _pendulum_period := 2.0
var _pendulum_amplitude := 0.35
var _visual_elapsed := 0.0
var _reaction_light: OmniLight3D
var _reaction_particles: Array[MeshInstance3D] = []
var _reaction_rate_visual := 0.0
var _reaction_animation_time := 0.0
var _chemistry_beaker: RigidBody3D
var _chemistry_beaker_liquid: MeshInstance3D
var _chemistry_beaker_liquid_material: StandardMaterial3D
var _chemistry_beaker_bubbles: Array[MeshInstance3D] = []
var _chemistry_beaker_fill_fraction := 0.62
var _chemistry_pour_stream: MeshInstance3D
var _chemistry_pour_audio: AudioStreamPlayer3D
var _chemistry_was_pouring := false
var _chemistry_power_led: MeshInstance3D
var _chemistry_power_label: Label3D
var _chemistry_powered := false
var _beam_segments: Array[Node3D] = []
var _diffusion_particles: Array[MeshInstance3D] = []
var _last_result: Dictionary = {}
var _monsoon_water_surface: MeshInstance3D
var _monsoon_storage_fill: MeshInstance3D
var _monsoon_status_label: Label3D
var _monsoon_rain_drops: Array[MeshInstance3D] = []
var _monsoon_green_tiles: Array[MeshInstance3D] = []
var _monsoon_rain_speed := 1.0
var _surface_normal_texture: NoiseTexture2D
var _surface_albedo_texture: NoiseTexture2D
var _cinematic_environment: Environment


func _ready() -> void:
    _build_lab()

    _hud_layer = CanvasLayer.new()
    _hud_layer.layer = 20
    add_child(_hud_layer)
    _hud = HUDScript.new() as RigorExperimentHUD
    _hud_layer.add_child(_hud)
    _hud.back_requested.connect(_on_back_requested)
    _hud.prediction_locked.connect(_on_prediction_locked)
    _hud.prediction_cleared.connect(_on_prediction_cleared)
    _hud.run_requested.connect(_on_run_requested)
    _hud.instrument_configuration_changed.connect(_on_instrument_configuration_changed)
    _hud.export_protocol_requested.connect(_on_export_protocol_requested)
    _hud.import_protocol_requested.connect(_on_import_protocol_requested)
    _hud.evidence_passport_requested.connect(_on_export_evidence_passport_requested)
    _hud.mastery_completed.connect(func(mission_id: StringName, score: float, evidence: Dictionary) -> void: mastery_completed.emit(mission_id, score, evidence))
    _hud.ar_requested.connect(func() -> void: ar_requested.emit())
    _science_adapter = ScienceAdapterScript.new() as RigorScienceAdapter


func configure(mission: RigorMissionDefinition, xr_enabled: bool, xr_ui_viewport: SubViewport = null, desktop_camera: Camera3D = null) -> void:
    _mission = mission
    _xr_enabled = xr_enabled
    _xr_ui_viewport = xr_ui_viewport
    _external_camera = desktop_camera
    _build_cameras(_external_camera)
    if is_instance_valid(_desktop_camera):
        match _mission.mission_id:
            &"monsoon_city":
                _desktop_camera.fov = 48.0
                _desktop_camera.set_overview(Vector3(0.0, 0.75, -0.05), 8.0, 0.52, 0.12)
            &"beam":
                _desktop_camera.fov = 52.0
                _desktop_camera.set_overview(Vector3(0.0, 1.32, -0.1), 5.1, 0.20, 0.0)
            &"pendulum":
                _desktop_camera.fov = 52.0
                _desktop_camera.set_overview(Vector3(0.0, 1.55, -0.1), 5.1, 0.10, 0.0)
            &"diffusion":
                _desktop_camera.fov = 52.0
                _desktop_camera.set_overview(Vector3(0.0, 1.55, -0.1), 5.0, 0.16, 0.0)
    _game_parameters = _default_mission_parameters()
    if is_instance_valid(_hud):
        _hud.configure(_mission)
    if _file_dialog == null:
        _build_file_dialog()
    if _mission.mission_id == &"reaction_landscape":
        _build_afterhours_chemistry_room()
    _build_mission_apparatus()
    _build_gameplay_console()
    _build_physics_props()
    set_xr_mode(xr_enabled, _xr_ui_viewport)
    _update_signage()


func _build_afterhours_chemistry_room() -> void:
    if _room_shell == null:
        push_error("Afterhours Chemistry room could not replace a missing room shell.")
        return
    const model_path := "res://assets/models/reaction_kinetics/reaction_kinetics_lab.glb"
    if not FileAccess.file_exists(model_path):
        push_error("Furnished Chemistry GLB is missing. Run tools/blender/build_reaction_kinetics_lab.py before launching the project.")
        return
    var packed := load(model_path) as PackedScene
    if packed == null:
        push_error("Furnished Chemistry GLB could not be imported as a PackedScene.")
        return

    for child in _room_shell.get_children():
        _room_shell.remove_child(child)
        child.free()

    var room_model := packed.instantiate() as Node3D
    if room_model == null:
        push_error("Furnished Chemistry GLB root is not a Node3D.")
        return
    room_model.name = "AfterhoursFurnishedChemistryRoom"
    _room_shell.add_child(room_model)

    # Remove the old industrial-bay key/fill lights. The Chemistry room gets
    # broad, pale softbox lighting matched to its ceiling panel layout.
    for light_name in ["LargeSoftboxKey", "CoolSoftboxFill", "StageRimLight", "AmberPracticalLight", "ApparatusFrontFill"]:
        var old_light := get_node_or_null(NodePath(light_name))
        if old_light != null:
            old_light.queue_free()

    _add_afterhours_chemistry_collisions()
    _add_afterhours_chemistry_lights()
    _build_chemistry_power_relay()
    set_wing_powered(_mission.mission_id, false)
    _room_shell.set_meta("rigor_room_theme", "afterhours_chemistry")
    print("Afterhours Chemistry room loaded from ", model_path)


func _build_chemistry_power_relay() -> void:
    var relay := Node3D.new()
    relay.name = "ChemistryPowerRelay"
    _room_shell.add_child(relay)

    var housing := MeshInstance3D.new()
    housing.name = "RelayHousing"
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(0.12, 0.88, 0.78)
    housing.mesh = housing_mesh
    housing.position = Vector3(-5.58, 2.08, 1.65)
    housing.material_override = _material(Color("#24425D"), 0.34, 0.04)
    relay.add_child(housing)

    var face := MeshInstance3D.new()
    face.name = "RelayFace"
    var face_mesh := BoxMesh.new()
    face_mesh.size = Vector3(0.035, 0.68, 0.58)
    face.mesh = face_mesh
    face.position = Vector3(-5.50, 2.08, 1.65)
    face.material_override = _material(Color("#132C44"), 0.28, 0.02)
    relay.add_child(face)

    var led := MeshInstance3D.new()
    led.name = "PowerIndicator"
    var led_mesh := SphereMesh.new()
    led_mesh.radius = 0.095
    led_mesh.height = 0.19
    led.mesh = led_mesh
    led.position = Vector3(-5.46, 2.28, 1.65)
    var led_material := StandardMaterial3D.new()
    led_material.albedo_color = Color("#E4A85F")
    led_material.roughness = 0.22
    led_material.emission_enabled = true
    led_material.emission = Color("#E4A85F")
    led_material.emission_energy_multiplier = 0.15
    led.material_override = led_material
    relay.add_child(led)
    _chemistry_power_led = led

    var label := Label3D.new()
    label.name = "PowerStatusLabel"
    label.text = "WING POWER  /  OFFLINE"
    label.font_size = 12
    label.pixel_size = 0.0048
    label.modulate = Color("#E4A85F")
    label.position = Vector3(-5.47, 1.90, 1.65)
    label.rotation.y = PI * 0.5
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    relay.add_child(label)
    _chemistry_power_label = label

    var sublabel := Label3D.new()
    sublabel.name = "RelaySubLabel"
    sublabel.text = "PATCH  /  LOCAL RESTORE UNIT"
    sublabel.font_size = 8
    sublabel.pixel_size = 0.0045
    sublabel.modulate = Color("#B7D2DF")
    sublabel.position = Vector3(-5.47, 1.70, 1.65)
    sublabel.rotation.y = PI * 0.5
    sublabel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    relay.add_child(sublabel)


func set_wing_powered(mission_id: StringName, powered: bool) -> void:
    if mission_id != &"reaction_landscape":
        return
    _chemistry_powered = powered
    var colour := Color("#55D6A2") if powered else Color("#E4A85F")
    if is_instance_valid(_chemistry_power_led):
        var material := _chemistry_power_led.material_override as StandardMaterial3D
        if material != null:
            material.albedo_color = colour
            material.emission = colour
            material.emission_energy_multiplier = 1.1 if powered else 0.15
    if is_instance_valid(_chemistry_power_label):
        _chemistry_power_label.text = "CHEMISTRY  /  POWER RESTORED" if powered else "WING POWER  /  OFFLINE"
        _chemistry_power_label.modulate = colour
    if is_instance_valid(_hud) and powered:
        _hud.show_notice("WING POWER RESTORED  /  THE CHEMISTRY LIGHTS ARE BACK")


func _add_afterhours_chemistry_collisions() -> void:
    var body := StaticBody3D.new()
    body.name = "WalkableLearningFloor"
    body.collision_layer = 1
    body.collision_mask = 1
    body.add_to_group("rigor_teleportable")
    _room_shell.add_child(body)

    _add_chemistry_collision_box(body, "FloorCollision", Vector3(12.0, 0.26, 10.0), Vector3(0.0, -0.13, 0.0))
    _add_chemistry_collision_box(body, "LabBackWall", Vector3(12.0, 4.0, 0.18), Vector3(0.0, 2.0, 4.94))
    _add_chemistry_collision_box(body, "LabLeftWall", Vector3(0.18, 4.0, 10.0), Vector3(-5.94, 2.0, 0.0))
    _add_chemistry_collision_box(body, "LabRightWall", Vector3(0.18, 4.0, 10.0), Vector3(5.94, 2.0, 0.0))
    _add_chemistry_collision_box(body, "LabEntryLeftWall", Vector3(4.7, 4.0, 0.18), Vector3(-3.55, 2.0, -4.94))
    _add_chemistry_collision_box(body, "LabEntryRightWall", Vector3(4.7, 4.0, 0.18), Vector3(3.55, 2.0, -4.94))
    _add_chemistry_collision_box(body, "LabEntryHeader", Vector3(2.4, 1.16, 0.18), Vector3(0.0, 3.42, -4.94))
    _add_chemistry_collision_box(body, "LabCeiling", Vector3(12.0, 0.12, 10.0), Vector3(0.0, 4.04, 0.0))

    # Solid collision surfaces track the real Blender worktops, not visual
    # filler boxes. Glassware rests on these surfaces without tunnelling.
    _add_chemistry_collision_box(body, "RearBenchLeftTop", Vector3(2.4, 0.12, 0.82), Vector3(-2.95, 0.92, 3.05))
    _add_chemistry_collision_box(body, "RearBenchCentreTop", Vector3(2.4, 0.12, 0.82), Vector3(0.0, 0.92, 3.05))
    _add_chemistry_collision_box(body, "RearBenchRightTop", Vector3(2.4, 0.12, 0.82), Vector3(2.95, 0.92, 3.05))
    _add_chemistry_collision_box(body, "CentralIslandTop", Vector3(2.4, 0.12, 0.82), Vector3(0.0, 0.92, -0.30))
    _add_chemistry_collision_box(body, "WetBenchTop", Vector3(0.82, 0.12, 2.4), Vector3(4.75, 0.92, 0.0))
    _add_chemistry_collision_box(body, "FumeHoodWorktop", Vector3(1.0, 0.12, 1.8), Vector3(-4.55, 1.03, -1.95))
    _add_chemistry_collision_box(body, "SinkWorktop", Vector3(0.82, 0.12, 1.12), Vector3(4.75, 0.88, -3.10))


func _add_chemistry_collision_box(parent: StaticBody3D, node_name: String, size: Vector3, position: Vector3) -> void:
    var collision := CollisionShape3D.new()
    collision.name = node_name
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    collision.position = position
    parent.add_child(collision)


func _add_afterhours_chemistry_lights() -> void:
    var key := DirectionalLight3D.new()
    key.name = "AfterhoursChemistryKey"
    key.rotation_degrees = Vector3(-48.0, -24.0, 0.0)
    key.light_color = Color("#FFF3DF")
    key.light_energy = 0.78
    key.shadow_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
    _room_shell.add_child(key)

    var fill := DirectionalLight3D.new()
    fill.name = "AfterhoursChemistryFill"
    fill.rotation_degrees = Vector3(-32.0, 145.0, 0.0)
    fill.light_color = Color("#D8F0FF")
    fill.light_energy = 0.28
    fill.shadow_enabled = false
    _room_shell.add_child(fill)

    var positions: Array[Vector3] = [
        Vector3(-3.6, 3.25, -2.6),
        Vector3(3.6, 3.25, -2.6),
        Vector3(-3.6, 3.25, 2.6),
        Vector3(3.6, 3.25, 2.6)
    ]
    for index in range(positions.size()):
        var light := OmniLight3D.new()
        light.name = "ChemistryBenchSoftFill_%02d" % index
        light.position = positions[index]
        light.light_color = Color("#E7F5FF") if index % 2 == 0 else Color("#FFE9D2")
        light.light_energy = 0.58
        light.omni_range = 7.0
        light.shadow_enabled = false
        _room_shell.add_child(light)


func set_xr_mode(enabled: bool, xr_ui_viewport: SubViewport = null) -> void:
    _xr_enabled = enabled
    if xr_ui_viewport != null:
        _xr_ui_viewport = xr_ui_viewport
    if is_instance_valid(_desktop_camera):
        _desktop_camera.current = not enabled
    elif is_instance_valid(_external_camera):
        _external_camera.current = not enabled
    elif is_instance_valid(_external_camera):
        _external_camera.current = not enabled
    if not is_instance_valid(_hud):
        return
    _hud.set_desktop_layout(not enabled)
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


func get_interaction_prompt(target: Object) -> String:
    if target is Node and (target as Node).has_meta("rigor_prompt"):
        return str((target as Node).get_meta("rigor_prompt"))
    return "E / CLICK  ·  INTERACT"


func set_interaction_prompt(message: String) -> void:
    if is_instance_valid(_hud):
        _hud.show_notice(message if not message.is_empty() else "WORLD READY  /  EXPLORE THE 3D MODEL")


func interact_with(target: Object) -> void:
    if not (target is Node) or _mission == null:
        return
    var station := target as Node
    var action := str(station.get_meta("rigor_station_action", ""))
    if action == "prediction_choice":
        var prediction_statement := str(station.get_meta("rigor_prediction_statement", ""))
        if _hud.commit_prediction_statement(prediction_statement):
            _set_reaction_prediction_pad_locked(true)
            _hud.show_notice("PREDICTION LOCKED  /  NOW RUN THE REACTION MODEL")
        return
    if action == "patch_hint":
        _hud.show_station_sheet("PATCH  /  REPAIR UNIT", _hud.get_patch_hint_summary())
        return
    if action == "parameter_change":
        _change_game_parameter(station)
        return
    match action:
        "parameter_change":
            _change_game_parameter(station)
        "run_model":
            run_current_experiment()
        "reset_model":
            _reset_game_parameters()
        "instrument":
            _hud.show_station_sheet("Instrument bay", "Use the physical + / − switches on the instrument console, then press the green RUN control or R to apply the changes to the model.")
        "evidence":
            var details := "MISSION  /  " + _mission.title + "\n\nEVIDENCE CLASS  /  " + _mission.evidence_note + "\n\nSOURCE  /  " + _mission.source_label
            if not _last_result.is_empty():
                details += "\n\nLATEST RESULT  /  " + str(_last_result.get("summary", "No successful run recorded yet."))
                var assumptions: Array = _last_result.get("assumptions", [])
                if not assumptions.is_empty():
                    details += "\n\nMODEL / DATA LIMITS"
                    for item in assumptions:
                        details += "\n• " + str(item)
            _hud.show_station_sheet("Evidence archive", details)
        "replication":
            _hud.show_station_sheet("Replication vault", "Use SAVE PROTOCOL and LOAD in the compact game HUD to share this experiment configuration.")
        "calibration":
            _hud.show_station_sheet("Calibration bay", "Choose a physical condition at the instrument console. Every adjustment invalidates the previous result; run the model again to see the consequence.")
        _:
            _hud.show_station_sheet("Laboratory station", station.name)


func _build_file_dialog() -> void:
    _file_dialog = FileDialog.new()
    _file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    _file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    _file_dialog.add_filter("*.json", "RIGOR blind protocol")
    _file_dialog.file_selected.connect(_on_protocol_file_selected)
    _hud.add_child(_file_dialog)


func _build_lab() -> void:
    _room_shell = Node3D.new()
    _room_shell.name = "SpatialLearningStage"
    add_child(_room_shell)

    _apparatus_root = Node3D.new()
    _apparatus_root.name = "ExperimentApparatus"
    add_child(_apparatus_root)

    # A walkable industrial floor is retained for desktop movement and XR teleport.
    var floor_body := StaticBody3D.new()
    floor_body.name = "WalkableLearningFloor"
    floor_body.position = Vector3(0.0, -0.10, 0.0)
    floor_body.collision_layer = 1
    floor_body.collision_mask = 1
    floor_body.add_to_group("rigor_teleportable")
    var floor := MeshInstance3D.new()
    floor.name = "RoughConcreteFloor"
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(15.0, 0.20, 15.0)
    floor.mesh = floor_mesh
    floor.material_override = _material(Color("#3B3D3A"), 0.92)
    floor_body.add_child(floor)
    var floor_collision := CollisionShape3D.new()
    floor_collision.name = "FloorCollision"
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(15.0, 0.20, 15.0)
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    _room_shell.add_child(floor_body)

    # Low-key service-bay architecture: concrete, ribbed steel, conduits and gantries.
    var back_wall := MeshInstance3D.new()
    back_wall.name = "IndustrialBackWall"
    var back_mesh := BoxMesh.new()
    back_mesh.size = Vector3(14.0, 7.2, 0.24)
    back_wall.mesh = back_mesh
    back_wall.position = Vector3(0.0, 3.5, -7.0)
    back_wall.material_override = _material(Color("#2B3638"), 0.92)
    _room_shell.add_child(back_wall)

    _add_stage_box(Vector3(0.22, 6.9, 14.0), Vector3(-7.0, 3.35, 0.0), _material(Color("#263235"), 0.94), "LeftConcreteReturn")
    _add_stage_box(Vector3(0.22, 6.9, 14.0), Vector3(7.0, 3.35, 0.0), _material(Color("#263235"), 0.94), "RightConcreteReturn")

    for index in range(8):
        var rib_x := -6.15 + float(index) * 1.75
        _add_stage_box(Vector3(0.10, 6.5, 0.08), Vector3(rib_x, 3.4, -6.82), _material(Color("#526067"), 0.72), "BackWallRib_%02d" % index)
        _add_stage_box(Vector3(0.08, 6.2, 0.10), Vector3(rib_x, 3.25, -6.65), _material(Color("#131C20"), 0.9), "ShadowChannel_%02d" % index)

    # Overhead I-beams and cross-bracing establish a believable room scale.
    for beam_index in range(4):
        var beam_z := -5.6 + float(beam_index) * 3.15
        _add_stage_box(Vector3(14.2, 0.20, 0.22), Vector3(0.0, 6.35, beam_z), _material(Color("#303B3F"), 0.74), "CeilingGirder_%02d" % beam_index)
        _add_stage_box(Vector3(0.18, 0.95, 0.18), Vector3(-6.1, 5.75, beam_z), _material(Color("#59686B"), 0.64), "GantryColumn_L_%02d" % beam_index)
        _add_stage_box(Vector3(0.18, 0.95, 0.18), Vector3(6.1, 5.75, beam_z), _material(Color("#59686B"), 0.64), "GantryColumn_R_%02d" % beam_index)

    # Electrical conduit, pipe runs and wall-mounted service boxes.
    _add_stage_box(Vector3(13.6, 0.10, 0.12), Vector3(0.0, 5.55, -6.55), _material(Color("#64706A"), 0.48), "BackWallConduit")
    _add_stage_box(Vector3(0.10, 0.10, 12.8), Vector3(-6.75, 5.55, 0.0), _material(Color("#6A756F"), 0.46), "LeftWallConduit")
    _add_stage_box(Vector3(0.10, 0.10, 12.8), Vector3(6.75, 5.55, 0.0), _material(Color("#59676A"), 0.52), "RightWallConduit")
    for box_index in range(3):
        _add_stage_box(Vector3(0.48, 0.68, 0.22), Vector3(-6.82, 1.4 + float(box_index) * 1.45, -3.7 + float(box_index) * 2.4), _material(Color("#303B3D"), 0.82), "ServiceCabinet_%02d" % box_index)
        _add_stage_box(Vector3(0.02, 0.36, 0.035), Vector3(-6.70, 1.4 + float(box_index) * 1.45, -3.7 + float(box_index) * 2.4), _material(Color("#D5A65F"), 0.42, 0.12), "CabinetStatus_%02d" % box_index)

    # Floor expansion joints, drain channels and worn safety markings.
    for index in range(-5, 6):
        _add_stage_box(Vector3(0.018, 0.004, 13.8), Vector3(float(index) * 1.25, 0.006, 0.0), _material(Color("#12191D"), 0.98), "FloorJointV_%02d" % (index + 5))
    for index in range(6):
        _add_stage_box(Vector3(13.5, 0.004, 0.018), Vector3(0.0, 0.006, -5.2 + float(index) * 2.05), _material(Color("#151C20"), 0.98), "FloorJointH_%02d" % index)

    # Industrial plinth with a subdued brass edge; the ring remains a QA landmark.
    var plinth := MeshInstance3D.new()
    plinth.name = "ApparatusRevealPlinth"
    var plinth_mesh := BoxMesh.new()
    plinth_mesh.size = Vector3(8.15, 0.12, 6.05)
    plinth.mesh = plinth_mesh
    plinth.material_override = _material(Color("#41484A"), 0.86)
    plinth.position = Vector3(0.0, 0.03, 0.0)
    _room_shell.add_child(plinth)

    _add_stage_box(Vector3(8.0, 0.035, 0.06), Vector3(0.0, 0.11, 3.01), _material(Color("#B28D5C"), 0.56, 0.03), "PlinthFrontTrim")
    _add_stage_box(Vector3(8.0, 0.035, 0.06), Vector3(0.0, 0.11, -3.01), _material(Color("#7D8A86"), 0.60), "PlinthRearTrim")
    for side in [-1.0, 1.0]:
        _add_stage_box(Vector3(0.06, 0.035, 6.0), Vector3(side * 4.05, 0.11, 0.0), _material(Color("#697774"), 0.56), "PlinthSideTrim_%s" % str(side))
        for bolt_index in range(5):
            var bolt_x: float = side * 3.85
            var bolt_z: float = -2.3 + float(bolt_index) * 1.15
            var bolt := MeshInstance3D.new()
            var bolt_mesh := CylinderMesh.new()
            bolt_mesh.top_radius = 0.035
            bolt_mesh.bottom_radius = 0.035
            bolt_mesh.height = 0.018
            bolt.mesh = bolt_mesh
            bolt.material_override = _material(Color("#C2B08C"), 0.34, 0.04)
            bolt.position = Vector3(bolt_x, 0.105, bolt_z)
            _room_shell.add_child(bolt)

    var ring := MeshInstance3D.new()
    ring.name = "PlinthAccentRing"
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 3.96
    ring_mesh.outer_radius = 4.0
    ring_mesh.rings = 96
    ring_mesh.ring_segments = 12
    ring.mesh = ring_mesh
    ring.material_override = _material(Color("#B58F5B"), 0.42, 0.12)
    ring.position = Vector3(0.0, 0.102, 0.0)
    _room_shell.add_child(ring)

    # Hazard paint and puddled concrete provide scale cues without a graph-like grid.
    for stripe_index in range(18):
        var stripe_x := -3.72 + float(stripe_index) * 0.44
        _add_stage_box(Vector3(0.20, 0.012, 0.055), Vector3(stripe_x, 0.105, 2.92), _material(Color("#C59A57") if stripe_index % 2 == 0 else Color("#20292D"), 0.86), "HazardStripe_%02d" % stripe_index)
    for puddle_index in range(7):
        var puddle := MeshInstance3D.new()
        var puddle_mesh := CylinderMesh.new()
        puddle_mesh.top_radius = 0.22 + float(puddle_index % 3) * 0.11
        puddle_mesh.bottom_radius = puddle_mesh.top_radius
        puddle_mesh.height = 0.006
        puddle_mesh.radial_segments = 18
        puddle.mesh = puddle_mesh
        puddle.material_override = _material(Color("#253F48"), 0.18, 0.035)
        puddle.position = Vector3(-5.4 + float(puddle_index) * 1.72, 0.009, 4.5 if puddle_index % 2 == 0 else -4.6)
        _room_shell.add_child(puddle)

    # Key and cool fill keep object silhouettes readable. These nodes retain
    # their stable names for automated scene checks.
    var key := SpotLight3D.new()
    key.name = "LargeSoftboxKey"
    key.position = Vector3(-3.7, 5.7, 3.2)
    key.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
    key.light_color = Color("#E7C18A")
    key.light_energy = 2.05
    key.spot_range = 14.0
    key.spot_angle = 70.0
    key.shadow_enabled = true
    key.shadow_blur = 1.5
    add_child(key)

    var fill := SpotLight3D.new()
    fill.name = "CoolSoftboxFill"
    fill.position = Vector3(4.0, 5.2, 1.2)
    fill.rotation_degrees = Vector3(-54.0, 28.0, 0.0)
    fill.light_color = Color("#91BFC2")
    fill.light_energy = 0.92
    fill.spot_range = 12.0
    fill.spot_angle = 74.0
    fill.shadow_enabled = false
    add_child(fill)

    var rim := OmniLight3D.new()
    rim.name = "StageRimLight"
    rim.position = Vector3(0.0, 3.7, -5.7)
    rim.light_color = Color("#8ABDB8")
    rim.light_energy = 0.86
    rim.omni_range = 11.0
    add_child(rim)

    var practical := OmniLight3D.new()
    practical.name = "AmberPracticalLight"
    practical.position = Vector3(-5.8, 4.2, -5.8)
    practical.light_color = Color("#E8B879")
    practical.light_energy = 0.98
    practical.omni_range = 5.0
    add_child(practical)

    # A broad camera-side bounce reveals the apparatus surfaces and keeps
    # foreground geometry readable in both compatibility and Forward+ renders.
    var front_fill := OmniLight3D.new()
    front_fill.name = "ApparatusFrontFill"
    front_fill.position = Vector3(0.0, 4.0, 4.8)
    front_fill.light_color = Color("#C0C6B8")
    front_fill.light_energy = 0.72
    front_fill.omni_range = 10.5
    front_fill.shadow_enabled = false
    add_child(front_fill)

    # Caged wall lamps and hanging service lights.
    for lamp_index in range(4):
        var lamp_x := -4.9 + float(lamp_index) * 3.25
        _add_stage_box(Vector3(0.46, 0.08, 0.12), Vector3(lamp_x, 5.96, -6.56), _material(Color("#8C9690"), 0.55), "CagedLightHousing_%02d" % lamp_index)
        _add_stage_box(Vector3(0.30, 0.035, 0.07), Vector3(lamp_x, 5.90, -6.50), _material(Color("#D9B77B"), 0.28, 0.45), "CagedLightLens_%02d" % lamp_index)
        for guard_index in range(4):
            _add_stage_box(Vector3(0.018, 0.20, 0.018), Vector3(lamp_x - 0.18 + float(guard_index) * 0.12, 5.92, -6.43), _material(Color("#49565A"), 0.54), "LampGuard_%02d_%02d" % [lamp_index, guard_index])

    _add_stage_box(Vector3(0.12, 0.10, 8.0), Vector3(-6.7, 5.55, 0.0), _material(Color("#6C7974"), 0.54), "LeftServicePipe")
    _add_stage_box(Vector3(0.12, 0.10, 8.0), Vector3(6.7, 5.55, 0.0), _material(Color("#69767A"), 0.50), "RightServicePipe")

    # Keep the first-person player inside this physical room.
    _add_room_boundary("BoundaryLeft", Vector3(0.24, 7.0, 14.0), Vector3(-7.0, 3.45, 0.0))
    _add_room_boundary("BoundaryRight", Vector3(0.24, 7.0, 14.0), Vector3(7.0, 3.45, 0.0))
    _add_room_boundary("BoundaryBack", Vector3(14.0, 7.0, 0.24), Vector3(0.0, 3.45, -7.0))
    _add_room_boundary("BoundaryEntry", Vector3(14.0, 7.0, 0.24), Vector3(0.0, 3.45, 7.0))

func _build_physics_props() -> void:
    if _apparatus_root == null:
        return
    var accent := Color("#7BC7B5")
    if _mission != null:
        match _mission.discipline:
            "CHEMISTRY": accent = Color("#D79A6F")
            "GEOSCIENCE": accent = Color("#D2A66D")
            "ASTRONOMY": accent = Color("#8DA9D5")
            "ELECTROCHEMISTRY": accent = Color("#92CDBB")

    var crate := RigidBody3D.new()
    crate.name = "MovableSpecimenCrate"
    crate.mass = 1.1
    crate.collision_layer = 2
    crate.collision_mask = 1
    crate.position = Vector3(-4.35, 0.42, 0.75)
    crate.add_to_group("rigor_interactable")
    crate.add_to_group("rigor_grabbable")
    crate.set_meta("rigor_prompt", "E / CLICK  ·  GRAB  /  F TO THROW")
    var crate_mesh := MeshInstance3D.new()
    var crate_box := BoxMesh.new()
    crate_box.size = Vector3(0.62, 0.62, 0.62)
    crate_mesh.mesh = crate_box
    crate_mesh.material_override = _material(Color("#58625B"), 0.72)
    crate.add_child(crate_mesh)
    var crate_collision := CollisionShape3D.new()
    var crate_shape := BoxShape3D.new()
    crate_shape.size = crate_box.size
    crate_collision.shape = crate_shape
    crate.add_child(crate_collision)
    for edge in [-1.0, 1.0]:
        var crate_strap := MeshInstance3D.new()
        var strap_mesh := BoxMesh.new()
        strap_mesh.size = Vector3(0.035, 0.65, 0.65)
        crate_strap.mesh = strap_mesh
        crate_strap.material_override = _material(Color("#9B835F"), 0.52)
        crate_strap.position.x = edge * 0.20
        crate.add_child(crate_strap)
    _apparatus_root.add_child(crate)

    var bottle := BreakableSampleScript.new() as RigorBreakableSample
    bottle.name = "BreakableSampleBottle"
    bottle.mass = 0.34
    bottle.collision_layer = 2
    bottle.collision_mask = 1
    bottle.position = Vector3(-3.05, 1.14, 3.05) if _mission != null and _mission.mission_id == &"reaction_landscape" else Vector3(-3.05, 0.30, -1.25)
    bottle.add_to_group("rigor_interactable")
    bottle.add_to_group("rigor_grabbable")
    bottle.set_meta("rigor_prompt", "E / CLICK  ·  PICK UP  /  F TO THROW")
    var bottle_mesh := MeshInstance3D.new()
    var bottle_cylinder := CylinderMesh.new()
    bottle_cylinder.top_radius = 0.065
    bottle_cylinder.bottom_radius = 0.085
    bottle_cylinder.height = 0.34
    bottle_cylinder.radial_segments = 16
    bottle_mesh.mesh = bottle_cylinder
    var glass := StandardMaterial3D.new()
    glass.albedo_color = Color(0.40, 0.72, 0.67, 0.62)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.roughness = 0.12
    glass.metallic = 0.04
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    bottle_mesh.material_override = glass
    bottle.add_child(bottle_mesh)
    var bottle_collision := CollisionShape3D.new()
    var bottle_shape := CylinderShape3D.new()
    bottle_shape.radius = 0.085
    bottle_shape.height = 0.34
    bottle_collision.shape = bottle_shape
    bottle.add_child(bottle_collision)
    var fill_band := MeshInstance3D.new()
    var band_mesh := CylinderMesh.new()
    band_mesh.top_radius = 0.078
    band_mesh.bottom_radius = 0.078
    band_mesh.height = 0.035
    band_mesh.radial_segments = 16
    fill_band.mesh = band_mesh
    fill_band.material_override = _material(accent, 0.26, 0.08)
    fill_band.position.y = -0.055
    bottle.add_child(fill_band)
    var cap := MeshInstance3D.new()
    var cap_mesh := CylinderMesh.new()
    cap_mesh.top_radius = 0.07
    cap_mesh.bottom_radius = 0.07
    cap_mesh.height = 0.065
    cap.mesh = cap_mesh
    cap.material_override = _material(Color("#B2A58D"), 0.45)
    cap.position.y = 0.20
    bottle.add_child(cap)
    _apparatus_root.add_child(bottle)


func _add_room_boundary(node_name: String, size: Vector3, position: Vector3) -> void:
    var body := StaticBody3D.new()
    body.name = node_name
    body.collision_layer = 1
    body.collision_mask = 1
    body.position = position
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    _room_shell.add_child(body)


func _build_gameplay_console() -> void:
    if _mission == null or _apparatus_root == null:
        return
    _console_value_labels.clear()
    var console := Node3D.new()
    console.name = "HandsOnInstrumentConsole"
    if _mission.mission_id == &"reaction_landscape":
        # A compact one-parameter console fits on the blue wet bench rather
        # than occupying a large footprint as a separate industrial kiosk.
        console.position = Vector3(4.75, 0.97, 0.0)
        console.scale = Vector3(0.24, 0.42, 0.32)
    else:
        console.position = Vector3(4.85, 0.0, -0.25)
    _apparatus_root.add_child(console)

    var housing := MeshInstance3D.new()
    housing.name = "ConsoleHousing"
    var housing_mesh := BoxMesh.new()
    housing_mesh.size = Vector3(3.2, 0.82, 3.1)
    housing.mesh = housing_mesh
    housing.position = Vector3(0.0, 0.41, 0.0)
    housing.material_override = _material(Color("#303B3D"), 0.38)
    console.add_child(housing)

    var top := MeshInstance3D.new()
    top.name = "ConsoleFace"
    var top_mesh := BoxMesh.new()
    top_mesh.size = Vector3(3.02, 0.055, 2.92)
    top.mesh = top_mesh
    top.position = Vector3(0.0, 0.84, 0.0)
    top.material_override = _material(Color("#182326"), 0.28)
    console.add_child(top)

    var header := Label3D.new()
    header.name = "ConsoleTitle"
    header.text = "INSTRUMENT CONTROL"
    header.font_size = 18
    header.pixel_size = 0.006
    header.modulate = Color("#B5D8D2")
    header.position = Vector3(0.0, 1.62, 1.15)
    console.add_child(header)

    var specs := _get_game_control_specs()
    for index in range(specs.size()):
        var spec: Dictionary = specs[index]
        var parameter_id := str(spec.get("id", ""))
        var row_z := -0.55 + float(index) * 0.55
        var parameter_label := Label3D.new()
        parameter_label.name = "ControlLabel_" + parameter_id
        parameter_label.text = str(spec.get("label", parameter_id)).to_upper()
        parameter_label.font_size = 10
        parameter_label.pixel_size = 0.005
        parameter_label.modulate = Color("#CFD6C9")
        parameter_label.position = Vector3(0.10, 1.19, row_z + 0.18)
        console.add_child(parameter_label)

        var value_label := Label3D.new()
        value_label.name = "ControlValue_" + parameter_id
        value_label.font_size = 10
        value_label.pixel_size = 0.0046
        value_label.modulate = Color("#64D9C2")
        value_label.position = Vector3(1.38, 1.19, row_z + 0.18)
        console.add_child(value_label)
        _console_value_labels[parameter_id] = value_label

        _create_console_button(console, Vector3(-1.37, 1.03, row_z), "−", "parameter_change", parameter_id, -float(spec.get("step", 1.0)), Color("#B77B6B"), "LOWER " + parameter_label.text)
        _create_console_button(console, Vector3(-0.75, 1.03, row_z), "+", "parameter_change", parameter_id, float(spec.get("step", 1.0)), Color("#59BBA7"), "RAISE " + parameter_label.text)

    _create_console_button(console, Vector3(-0.62, 1.03, 1.06), "RUN", "run_model", "", 0.0, Color("#54D4AF"), "RUN THE MODEL")
    _create_console_button(console, Vector3(0.62, 1.03, 1.06), "RESET", "reset_model", "", 0.0, Color("#D0A56D"), "RESET CONTROLS")
    _update_console_readouts()


func _get_game_control_specs() -> Array[Dictionary]:
    match _mission.mission_id:
        &"monsoon_city":
            return [
                {"id":"green_infrastructure_pct","label":"GREEN SPACE","step":5.0},
                {"id":"detention_storage_m3","label":"WATER STORAGE","step":50.0},
                {"id":"impervious_pct","label":"HARD SURFACE","step":5.0}
            ]
        &"beam":
            return [
                {"id":"span_m","label":"BRIDGE SPAN","step":0.25},
                {"id":"load_n","label":"APPLIED LOAD","step":250.0},
                {"id":"youngs_modulus_gpa","label":"MATERIAL STIFFNESS","step":20.0}
            ]
        &"pendulum":
            return [
                {"id":"length_m","label":"ROPE LENGTH","step":0.15},
                {"id":"initial_angle_deg","label":"START ANGLE","step":5.0},
                {"id":"gravity_m_s2","label":"GRAVITY","step":1.0}
            ]
        &"diffusion":
            return [
                {"id":"diffusivity_m2_s","label":"DIFFUSION RATE","step":0.0000000005},
                {"id":"domain_length_m","label":"CHAMBER SIZE","step":0.00005},
                {"id":"elapsed_s","label":"ELAPSED TIME","step":5.0}
            ]
        &"reaction_landscape":
            return [
                {"id":"temperature_k","label":"REACTION TEMPERATURE","step":50.0}
            ]
        &"climate_co2":
            return [
                {"id":"baseline_year","label":"CO2 BASELINE YEAR","step":5.0}
            ]
        &"earthquake_catalog":
            return [
                {"id":"start_year","label":"CATALOGUE START YEAR","step":20.0},
                {"id":"minimum_magnitude","label":"MINIMUM MAGNITUDE","step":0.2}
            ]
        &"openflume_piv":
            return [
                {"id":"gate_condition_code","label":"MEASURED GATE CONDITION","step":1.0}
            ]
        &"exoplanet_population":
            return [
                {"id":"minimum_discovery_year","label":"MINIMUM DISCOVERY YEAR","step":5.0},
                {"id":"discovery_method_code","label":"DISCOVERY METHOD","step":1.0},
                {"id":"maximum_radius_earth","label":"MAXIMUM PLANET SIZE","step":5.0}
            ]
        &"battery_ocv":
            return [
                {"id":"battery_index","label":"BATTERY CELL","step":1.0},
                {"id":"conditioning_code","label":"CHARGE / DISCHARGE","step":1.0},
                {"id":"soc_percent","label":"STATE OF CHARGE","step":1.0}
            ]
    var fallback: Array[Dictionary] = []
    for parameter: Dictionary in _mission.parameters:
        var minimum := float(parameter.get("min", 0.0))
        var maximum := float(parameter.get("max", 1.0))
        fallback.append({
            "id": str(parameter.get("id", "")),
            "label": str(parameter.get("label", parameter.get("id", ""))),
            "step": maxf(float(parameter.get("step", 1.0)) * 10.0, (maximum - minimum) * 0.05)
        })
        if fallback.size() >= 3:
            break
    return fallback


func _create_console_button(parent: Node3D, position: Vector3, caption: String, action: String, parameter_id: String, delta: float, tint: Color, prompt: String) -> void:
    var area := Area3D.new()
    area.name = "HandButton_" + caption.replace(" ", "_") + "_" + parameter_id
    area.position = position
    area.collision_layer = 2
    area.collision_mask = 1
    area.add_to_group("rigor_interactable")
    area.set_meta("rigor_station_action", action)
    area.set_meta("rigor_prompt", "E / CLICK  ·  " + prompt)
    if not parameter_id.is_empty():
        area.set_meta("rigor_parameter_id", parameter_id)
        area.set_meta("rigor_delta", delta)

    var hit_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.56 if _mission != null and _mission.mission_id == &"reaction_landscape" else 0.24
    hit_shape.shape = sphere
    area.add_child(hit_shape)

    var button_mesh := MeshInstance3D.new()
    button_mesh.name = "PhysicalButton"
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = 0.18
    cylinder.bottom_radius = 0.20
    cylinder.height = 0.13
    cylinder.radial_segments = 20
    button_mesh.mesh = cylinder
    var material := StandardMaterial3D.new()
    material.albedo_color = tint
    material.roughness = 0.34
    material.metallic = 0.18
    material.emission_enabled = true
    material.emission = tint
    material.emission_energy_multiplier = 0.24
    button_mesh.material_override = material
    button_mesh.position.y = -0.025
    area.add_child(button_mesh)

    var caption_label := Label3D.new()
    caption_label.text = caption
    caption_label.font_size = 12
    caption_label.pixel_size = 0.004
    caption_label.modulate = Color("#101A1C")
    caption_label.position = Vector3(0.0, 0.09, 0.205)
    area.add_child(caption_label)
    parent.add_child(area)


func _change_game_parameter(control: Node) -> void:
    var parameter_id := str(control.get_meta("rigor_parameter_id", ""))
    if parameter_id.is_empty() or not _game_parameters.has(parameter_id):
        return
    var definition: Dictionary = {}
    for parameter: Dictionary in _mission.parameters:
        if str(parameter.get("id", "")) == parameter_id:
            definition = parameter
            break
    if definition.is_empty():
        return
    var minimum := float(definition.get("min", 0.0))
    var maximum := float(definition.get("max", 1.0))
    var current := float(_game_parameters[parameter_id])
    var delta := float(control.get_meta("rigor_delta", 0.0))
    var next_value := clampf(current + delta, minimum, maximum)

    # Source-bounded condition codes are discrete, not continuous sliders.
    if _mission.mission_id == &"openflume_piv" and parameter_id == "gate_condition_code":
        var valid_gate_codes: Array[float] = [9.0, 13.0, 17.0, 22.0, 27.0, 33.0, 40.0]
        var gate_index := valid_gate_codes.find(current)
        next_value = valid_gate_codes[clampi(gate_index + (1 if delta > 0.0 else -1), 0, valid_gate_codes.size() - 1)]
    elif _mission.mission_id == &"battery_ocv" and parameter_id == "soc_percent":
        var valid_soc_values := _battery_soc_options(int(_game_parameters.get("battery_index", 1)), int(_game_parameters.get("conditioning_code", 0)))
        var soc_index := valid_soc_values.find(current)
        next_value = valid_soc_values[clampi(soc_index + (1 if delta > 0.0 else -1), 0, valid_soc_values.size() - 1)]
    if _mission.mission_id == &"monsoon_city":
        if parameter_id == "green_infrastructure_pct":
            next_value = minf(next_value, float(_game_parameters.get("impervious_pct", maximum)))
        elif parameter_id == "impervious_pct":
            next_value = maxf(next_value, float(_game_parameters.get("green_infrastructure_pct", minimum)))

    var unchanged_tolerance := maxf(1e-15, absf(current) * 0.000001)
    if absf(next_value - current) <= unchanged_tolerance:
        _hud.show_notice("CONTROL AT ITS LIMIT")
        return

    _game_parameters[parameter_id] = next_value
    if _mission.mission_id == &"battery_ocv" and (parameter_id == "battery_index" or parameter_id == "conditioning_code"):
        var current_soc := float(_game_parameters.get("soc_percent", 50.0))
        var allowed_soc := _battery_soc_options(int(_game_parameters.get("battery_index", 1)), int(_game_parameters.get("conditioning_code", 0)))
        if not allowed_soc.has(current_soc):
            _game_parameters["soc_percent"] = allowed_soc[0]
    _hud.set_parameter_values(_game_parameters)
    _update_console_readouts()
    _last_result.clear()
    _hud.invalidate_result("SETTINGS CHANGED  /  PRESS R TO SEE THE NEW CONSEQUENCE")
    _hud.show_notice(str(definition.get("label", parameter_id)).to_upper() + "  /  " + _format_game_value(float(_game_parameters[parameter_id]), str(definition.get("unit", ""))) + "  /  R TO RUN")
    var button_mesh := control.get_node_or_null("PhysicalButton") as MeshInstance3D
    if is_instance_valid(button_mesh):
        button_mesh.scale = Vector3(1.0, 0.66, 1.0)
        var press_tween := create_tween()
        press_tween.tween_property(button_mesh, "scale", Vector3.ONE, 0.12)


func _battery_soc_options(battery_index: int, conditioning_code: int) -> Array[float]:
    if conditioning_code == 0:
        match battery_index:
            1: return [20.0, 40.0, 50.0, 60.0, 80.0, 100.0]
            2: return [50.0, 60.0, 100.0]
            _: return [100.0]
    match battery_index:
        1: return [0.0, 20.0, 40.0, 50.0, 60.0, 80.0]
        2: return [0.0, 50.0, 60.0]
        _: return [0.0]


func _format_game_value(value: float, unit: String) -> String:
    var digits := 12 if absf(value) < 0.000001 else 4 if absf(value) < 0.001 else 2 if absf(value) < 10.0 else 0
    return String.num(value, digits) + (" " + unit if not unit.is_empty() else "")


func _update_console_readouts() -> void:
    for parameter_id: String in _console_value_labels:
        var label := _console_value_labels[parameter_id] as Label3D
        if is_instance_valid(label):
            var value := float(_game_parameters.get(parameter_id, 0.0))
            var unit := ""
            for parameter: Dictionary in _mission.parameters:
                if str(parameter.get("id", "")) == parameter_id:
                    unit = str(parameter.get("unit", ""))
                    break
            label.text = _format_game_value(value, unit)


func _on_instrument_configuration_changed(parameters: Dictionary) -> void:
    if _mission == null:
        return
    _game_parameters = parameters.duplicate(true)
    _last_result.clear()
    _update_console_readouts()
    if is_instance_valid(_hud):
        _hud.invalidate_result("INSTRUMENTS LOADED  /  PRESS R TO RUN")
        _hud.show_notice("INSTRUMENTS LOADED  /  R TO RUN")


func _reset_game_parameters() -> void:
    _game_parameters = _default_mission_parameters()
    _hud.set_parameter_values(_game_parameters)
    _update_console_readouts()
    _last_result.clear()
    _hud.invalidate_result("INSTRUMENTS RESET  /  PRESS R TO RUN")
    _hud.show_notice("INSTRUMENTS RESET  /  R TO RUN")


func _add_stage_box(size: Vector3, position: Vector3, material: StandardMaterial3D, node_name: String = "") -> void:
    var instance := MeshInstance3D.new()
    instance.name = node_name if not node_name.is_empty() else "StageDetail"
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.material_override = material
    instance.position = position
    _room_shell.add_child(instance)

func _add_shell_box(size: Vector3, position: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.position = position
    body.collision_layer = 1
    body.collision_mask = 1
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.material_override = _material(color, 0.72)
    body.add_child(instance)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    _room_shell.add_child(body)


func _build_mission_apparatus() -> void:
    if _mission == null or _apparatus_root == null:
        return
    match _mission.mission_id:
        &"pendulum":
            _build_pendulum_apparatus()
        &"beam":
            _build_beam_apparatus()
        &"reaction_landscape":
            _build_reaction_apparatus()
        &"diffusion":
            _build_diffusion_apparatus()
        &"climate_co2":
            EvidenceApparatusScript.build_climate(_apparatus_root)
        &"earthquake_catalog":
            _earthquake_globe = EvidenceApparatusScript.build_earthquake(_apparatus_root)
        &"openflume_piv":
            var piv_defaults := _default_mission_parameters()
            EvidenceApparatusScript.build_hydraulics(_apparatus_root, int(round(float(piv_defaults.get("gate_condition_code", 22.0)))))
        &"exoplanet_population":
            var planet_defaults := _default_mission_parameters()
            var planet_result := _science_adapter.run_experiment(_mission.mission_id, planet_defaults)
            if str(planet_result.get("status", "")) == "ok":
                EvidenceApparatusScript.build_exoplanet_atlas(_apparatus_root, planet_result.get("visualization_planets", []))
        &"battery_ocv":
            var battery_defaults := _default_mission_parameters()
            var battery_result := _science_adapter.run_experiment(_mission.mission_id, battery_defaults)
            if str(battery_result.get("status", "")) == "ok":
                EvidenceApparatusScript.build_battery_array(_apparatus_root, int(battery_result.get("visualization_battery_index", 1)))
        &"monsoon_city":
            _build_monsoon_city_apparatus()


func _build_monsoon_city_apparatus() -> void:
    # A hand-built schematic city block gives the model a spatial home without
    # suggesting that its geometry comes from a surveyed neighbourhood.
    _add_box(Vector3(6.48, 0.22, 4.50), Vector3(0.0, -0.10, -0.05), Color("#172D38"))
    _add_box(Vector3(6.32, 0.12, 4.34), Vector3(0.0, 0.05, -0.05), Color("#77817B"))
    _add_box(Vector3(6.2, 0.16, 4.25), Vector3(0.0, 0.14, -0.05), Color("#314A4B"))
    _add_box(Vector3(6.24, 0.07, 0.07), Vector3(0.0, 0.25, -2.18), Color("#5D9F8A"))
    _add_box(Vector3(6.24, 0.07, 0.07), Vector3(0.0, 0.25, 2.08), Color("#5D9F8A"))
    _add_box(Vector3(0.07, 0.07, 4.20), Vector3(-3.08, 0.25, -0.05), Color("#5D9F8A"))
    _add_box(Vector3(0.07, 0.07, 4.20), Vector3(3.08, 0.25, -0.05), Color("#5D9F8A"))
    _add_box(Vector3(6.15, 0.055, 0.58), Vector3(0.0, 0.19, 0.0), Color("#3A4546"))
    _add_box(Vector3(0.58, 0.055, 4.1), Vector3(0.0, 0.20, -0.05), Color("#293D4A"))
    _add_box(Vector3(0.07, 0.025, 4.0), Vector3(-0.37, 0.23, -0.05), Color("#E2DDD0"))
    _add_box(Vector3(0.07, 0.025, 4.0), Vector3(0.37, 0.23, -0.05), Color("#B6A987"))
    _add_box(Vector3(6.0, 0.025, 0.045), Vector3(0.0, 0.23, 0.0), Color("#B6A987"))

    var block_positions := [
        Vector3(-1.95, 0.0, -1.25), Vector3(0.0, 0.0, -1.25), Vector3(1.95, 0.0, -1.25),
        Vector3(-1.95, 0.0, 1.20), Vector3(0.0, 0.0, 1.20), Vector3(1.95, 0.0, 1.20)
    ]
    var building_heights := [1.45, 2.05, 1.62, 1.92, 1.38, 2.25]
    var building_colours := [Color("#6D7471"), Color("#59676C"), Color("#8A7966"), Color("#536367"), Color("#77766D"), Color("#56666A")]
    for index in range(block_positions.size()):
        var centre: Vector3 = block_positions[index]
        var height := float(building_heights[index])
        var size := Vector3(1.12, height, 0.82)
        _add_box(size, centre + Vector3(0.0, 0.25 + height * 0.5, 0.0), building_colours[index])
        _add_box(Vector3(1.16, 0.055, 0.82), centre + Vector3(0.0, 0.28 + height, 0.0), Color("#46534B"))
        _add_box(Vector3(0.78, 0.035, 0.055), centre + Vector3(0.0, 0.47, 0.405), Color("#C4C9C3"))
        _add_box(Vector3(0.055, 0.31, 0.035), centre + Vector3(-0.36, 0.47, 0.41), Color("#D0D9D8"))
        # Glazed windows, lintels and doors make each building readable at
        # learner scale instead of leaving the city as untextured primitives.
        var floor_count := maxi(1, floori(height / 0.25))
        for floor_index in range(floor_count):
            var window_y := 0.48 + float(floor_index) * 0.23
            for window_index in range(2):
                var window_x := -0.27 + float(window_index) * 0.54
                _add_box(Vector3(0.19, 0.135, 0.028), centre + Vector3(window_x, window_y, 0.416), Color("#B28A5D") if (index + floor_index + window_index) % 4 == 0 else Color("#29414B"))
                _add_box(Vector3(0.22, 0.018, 0.035), centre + Vector3(window_x, window_y + 0.078, 0.428), Color("#D6D8CE"))
                _add_box(Vector3(0.19, 0.135, 0.028), centre + Vector3(window_x, window_y, -0.416), Color("#426574"))
                _add_box(Vector3(0.22, 0.018, 0.035), centre + Vector3(window_x, window_y + 0.078, -0.428), Color("#D6D8CE"))
                _add_box(Vector3(0.028, 0.135, 0.19), centre + Vector3(-0.574, window_y, -0.15 + float(window_index) * 0.30), Color("#426574"))
                _add_box(Vector3(0.035, 0.018, 0.22), centre + Vector3(-0.588, window_y + 0.078, -0.15 + float(window_index) * 0.30), Color("#D6D8CE"))
                _add_box(Vector3(0.028, 0.135, 0.19), centre + Vector3(0.574, window_y, -0.15 + float(window_index) * 0.30), Color("#426574"))
        _add_box(Vector3(0.20, 0.29, 0.035), centre + Vector3(0.40, 0.395, 0.416), Color("#39494A"))
        # Concrete sills, shallow balconies and metal guard rails add a lived-in street scale.
        for balcony_floor in range(1, maxi(2, floor_count), 2):
            var balcony_y := 0.38 + float(balcony_floor) * 0.23
            _add_box(Vector3(0.70, 0.035, 0.20), centre + Vector3(-0.02, balcony_y, 0.52), Color("#555E5D"))
            _add_box(Vector3(0.70, 0.025, 0.025), centre + Vector3(-0.02, balcony_y + 0.24, 0.62), Color("#A0A49A"))
            _add_box(Vector3(0.025, 0.25, 0.025), centre + Vector3(-0.34, balcony_y + 0.12, 0.62), Color("#7F8985"))
            _add_box(Vector3(0.025, 0.25, 0.025), centre + Vector3(0.30, balcony_y + 0.12, 0.62), Color("#7F8985"))
            for rail_index in range(4):
                var rail_x := -0.23 + float(rail_index) * 0.14
                _add_box(Vector3(0.014, 0.21, 0.014), centre + Vector3(rail_x, balcony_y + 0.12, 0.62), Color("#8F9B94"))
        # External AC condenser, drain pipe and service bracket.
        _add_box(Vector3(0.28, 0.16, 0.18), centre + Vector3(0.42, 0.75, -0.52), Color("#87918A"))
        _add_box(Vector3(0.035, height * 0.72, 0.045), centre + Vector3(-0.48, 0.25 + height * 0.45, 0.44), Color("#6F7770"))
        _add_box(Vector3(0.28, 0.045, 0.22), centre + Vector3(-0.30, 0.31 + height, -0.16), Color("#596B76"))
        if index % 2 == 0:
            _add_box(Vector3(0.38, 0.035, 0.28), centre + Vector3(0.28, 0.31 + height, -0.12), Color("#263E49"))
            _add_box(Vector3(0.23, 0.18, 0.20), centre + Vector3(-0.34, 0.39 + height, -0.20), Color("#667879"))
            _add_box(Vector3(0.16, 0.045, 0.18), centre + Vector3(-0.34, 0.505 + height, -0.20), Color("#BAC5BC"))
            for panel_index in range(2):
                var solar := MeshInstance3D.new()
                var solar_mesh := BoxMesh.new()
                solar_mesh.size = Vector3(0.24, 0.025, 0.16)
                solar.mesh = solar_mesh
                solar.material_override = _material(Color("#345A69"), 0.26, 0.02)
                solar.position = centre + Vector3(0.12 + float(panel_index) * 0.28, 0.34 + height, 0.20)
                solar.rotation_degrees.x = -8.0
                _apparatus_root.add_child(solar)


        # Roof tanks, vent stacks and cable brackets break the toy-block silhouette.
        var rooftop_tank := MeshInstance3D.new()
        rooftop_tank.name = "RooftopWaterTank_%02d" % index
        var rooftop_tank_mesh := CylinderMesh.new()
        rooftop_tank_mesh.top_radius = 0.16
        rooftop_tank_mesh.bottom_radius = 0.16
        rooftop_tank_mesh.height = 0.25
        rooftop_tank_mesh.radial_segments = 10
        rooftop_tank.mesh = rooftop_tank_mesh
        rooftop_tank.material_override = _material(Color("#465B60"), 0.72)
        rooftop_tank.position = centre + Vector3(0.30, 0.31 + height + 0.15, -0.20)
        _apparatus_root.add_child(rooftop_tank)
        _add_box(Vector3(0.22, 0.18, 0.18), centre + Vector3(-0.30, 0.37 + height, -0.19), Color("#38484B"))
        for pipe_side in [-1.0, 1.0]:
            _add_box(Vector3(0.025, 0.35, 0.025), centre + Vector3(pipe_side * 0.50, 0.40, -0.43), Color("#9A9A86"))

        # Architectural trim gives each facade depth and a readable floor rhythm.
        for face_sign in [-1.0, 1.0]:
            var face_z: float = float(face_sign) * 0.445
            for corner_sign in [-1.0, 1.0]:
                var pier := MeshInstance3D.new()
                pier.name = "CityFacadePier_%02d_%02d_%02d" % [index, int(face_sign), int(corner_sign)]
                var pier_mesh := BoxMesh.new()
                pier_mesh.size = Vector3(0.055, height * 0.92, 0.055)
                pier.mesh = pier_mesh
                pier.material_override = _material(Color("#A19D8E") if index % 2 == 0 else Color("#87918A"), 0.78)
                pier.position = centre + Vector3(corner_sign * 0.52, 0.25 + height * 0.5, face_z)
                _apparatus_root.add_child(pier)
            for storey in range(1, floor_count):
                var band_y := 0.36 + float(storey) * 0.23
                _add_box(Vector3(1.04, 0.022, 0.042), centre + Vector3(0.0, band_y, face_z), Color("#B1A88F") if index % 2 == 0 else Color("#A1AAA0"))

        # A low parapet, corner caps and roof coping make the flat roofs less toy-like.
        for roof_face in [-1.0, 1.0]:
            _add_box(Vector3(1.10, 0.075, 0.045), centre + Vector3(0.0, 0.35 + height, roof_face * 0.39), Color("#8B958E"))
        for roof_side in [-1.0, 1.0]:
            _add_box(Vector3(0.045, 0.075, 0.74), centre + Vector3(roof_side * 0.54, 0.35 + height, 0.0), Color("#747F7D"))
        _add_box(Vector3(1.14, 0.025, 0.84), centre + Vector3(0.0, 0.32 + height, 0.0), Color("#92978D"))

        # Drain-pipe clips and louvered service vents add small, functional detail.
        for clip_index in range(maxi(2, floor_count / 2)):
            var clip_y := 0.52 + float(clip_index) * 0.42
            _add_box(Vector3(0.10, 0.028, 0.06), centre + Vector3(-0.48, clip_y, 0.47), Color("#C0B79F"))
        var louver_y := 0.82 + float(index % 3) * 0.18
        _add_box(Vector3(0.24, 0.20, 0.035), centre + Vector3(-0.42, louver_y, -0.455), Color("#394B50"))
        for louver_index in range(4):
            _add_box(Vector3(0.20, 0.014, 0.022), centre + Vector3(-0.42, louver_y - 0.065 + float(louver_index) * 0.043, -0.478), Color("#AAB1A7"))

    # Pedestrian crossings and linear drainage grates make the block legible.
    for stripe in range(6):
        var stripe_x := -0.25 + float(stripe) * 0.10
        _add_box(Vector3(0.055, 0.018, 0.34), Vector3(stripe_x, 0.258, 0.0), Color("#D4D2C7"))
    for drain_x in [-2.55, -1.45, 1.45, 2.55]:
        _add_box(Vector3(0.30, 0.022, 0.07), Vector3(drain_x, 0.265, 0.34), Color("#263D46"))
        for bar_index in range(4):
            _add_box(Vector3(0.018, 0.024, 0.065), Vector3(drain_x - 0.11 + float(bar_index) * 0.07, 0.278, 0.34), Color("#94A6AA"))

    # Low-poly street trees: trunks, faceted crowns and rain-garden edging.
    for tree_position in [Vector3(-2.7, 0.35, 0.35), Vector3(2.72, 0.35, -0.25), Vector3(-0.92, 0.35, 1.78), Vector3(0.92, 0.35, -1.86)]:
        _add_box(Vector3(0.14, 0.70, 0.14), tree_position + Vector3(0.0, 0.32, 0.0), Color("#665647"))
        for crown_index in range(3):
            var crown := MeshInstance3D.new()
            var crown_mesh := CylinderMesh.new()
            crown_mesh.top_radius = 0.015
            crown_mesh.bottom_radius = 0.30 - float(crown_index) * 0.045
            crown_mesh.height = 0.42
            crown_mesh.radial_segments = 7
            crown.mesh = crown_mesh
            crown.material_override = _material(Color("#375D49").lightened(float(crown_index) * 0.08), 0.88)
            crown.position = tree_position + Vector3(0.0, 0.70 + float(crown_index) * 0.25, 0.0)
            _apparatus_root.add_child(crown)

    _add_box(Vector3(0.62, 0.06, 0.9), Vector3(-2.75, 0.27, -1.35), Color("#5A9E7F"))
    _add_box(Vector3(0.62, 0.06, 0.9), Vector3(2.75, 0.27, 1.30), Color("#5A9E7F"))
    _add_box(Vector3(0.88, 0.12, 0.42), Vector3(-2.0, 0.28, 1.95), Color("#377F82"))
    _add_box(Vector3(0.88, 0.12, 0.42), Vector3(2.0, 0.28, -2.00), Color("#377F82"))

    # Small street furniture gives the neighbourhood recognisable scale.
    _build_city_vehicle(Vector3(-2.05, 0.27, -0.02), 0.0, Color("#B56D4F"))
    _build_city_vehicle(Vector3(2.05, 0.27, 0.02), PI, Color("#617D83"))
    _build_city_vehicle(Vector3(0.02, 0.27, 1.45), PI * 0.5, Color("#B7B3A1"))
    for lamp_position in [Vector3(-2.90, 0.25, -1.82), Vector3(2.90, 0.25, -1.82), Vector3(-2.90, 0.25, 1.82), Vector3(2.90, 0.25, 1.82)]:
        _build_city_lamp(lamp_position)


    # Utility covers, curb stones and loading-bay bollards give the block street-level scale.
    for cover_index in range(5):
        var cover_x := -2.45 + float(cover_index) * 1.22
        var cover := MeshInstance3D.new()
        var cover_mesh := CylinderMesh.new()
        cover_mesh.top_radius = 0.105
        cover_mesh.bottom_radius = 0.105
        cover_mesh.height = 0.018
        cover_mesh.radial_segments = 12
        cover.mesh = cover_mesh
        cover.material_override = _material(Color("#59666A"), 0.68)
        cover.position = Vector3(cover_x, 0.292, 0.70)
        _apparatus_root.add_child(cover)
    for bollard_position in [Vector3(-3.0, 0.32, 1.0), Vector3(3.0, 0.32, -1.0), Vector3(-3.0, 0.32, -1.0), Vector3(3.0, 0.32, 1.0)]:
        _add_box(Vector3(0.09, 0.42, 0.09), bollard_position, Color("#59625D"))
        _add_box(Vector3(0.11, 0.06, 0.11), bollard_position + Vector3(0.0, 0.16, 0.0), Color("#C39A60"))
    # Roof-to-roof utility wires, held above the street on insulators.
    _add_segment(Vector3(-2.9, 2.85, -1.55), Vector3(2.9, 3.15, -1.55), 0.008, Color("#50585A"))
    _add_segment(Vector3(-2.9, 2.72, 1.50), Vector3(2.9, 2.95, 1.50), 0.008, Color("#59696B"))

    # A small bus-stop canopy and benches turn the empty verge into a place
    # learners recognise, while rain-garden beds make interventions tangible.
    _add_box(Vector3(0.72, 0.045, 0.28), Vector3(-2.65, 1.02, 1.72), Color("#566A6A"))
    _add_box(Vector3(0.055, 0.72, 0.055), Vector3(-2.92, 0.65, 1.72), Color("#8B9690"))
    _add_box(Vector3(0.055, 0.72, 0.055), Vector3(-2.38, 0.65, 1.72), Color("#8B9690"))
    _add_box(Vector3(0.54, 0.10, 0.15), Vector3(-2.65, 0.43, 1.87), Color("#B1A48A"))
    _add_box(Vector3(0.56, 0.06, 0.12), Vector3(2.62, 0.39, -1.72), Color("#B49F7F"))
    for grass_index in range(7):
        var grass_x := -2.95 + float(grass_index) * 0.09
        _add_segment(Vector3(grass_x, 0.34, 1.38), Vector3(grass_x + 0.035, 0.52 + float(grass_index % 3) * 0.05, 1.40), 0.018, Color("#7EA078"))

    # Eight discrete verge plots turn the green-infrastructure control into a
    # visible land-cover intervention rather than a purely numeric slider.
    var green_plot_positions := [
        Vector3(-0.92, 0.28, -1.25), Vector3(0.92, 0.28, -1.25),
        Vector3(-0.92, 0.28, 1.20), Vector3(0.92, 0.28, 1.20),
        Vector3(-2.72, 0.28, -0.45), Vector3(-2.72, 0.28, 0.45),
        Vector3(2.72, 0.28, -0.45), Vector3(2.72, 0.28, 0.45)
    ]
    for tile_index in range(green_plot_positions.size()):
        var tile := MeshInstance3D.new()
        tile.name = "GreenInfrastructurePlot_%02d" % (tile_index + 1)
        var tile_mesh := BoxMesh.new()
        tile_mesh.size = Vector3(0.62, 0.075, 0.54)
        tile.mesh = tile_mesh
        tile.material_override = _material(Color("#3F9467"), 0.78)
        tile.position = green_plot_positions[tile_index]
        tile.visible = false
        _apparatus_root.add_child(tile)
        _monsoon_green_tiles.append(tile)
        var planting := MeshInstance3D.new()
        var planting_mesh := SphereMesh.new()
        planting_mesh.radius = 0.15
        planting_mesh.height = 0.30
        planting.mesh = planting_mesh
        planting.material_override = _material(Color("#9AD58C"), 0.5)
        planting.position = tile.position + Vector3(0.0, 0.19, 0.0)
        planting.visible = false
        _apparatus_root.add_child(planting)
        tile.set_meta("planting_node", planting)

    var tank := MeshInstance3D.new()
    tank.name = "DetentionStorageTank"
    var tank_mesh := CylinderMesh.new()
    tank_mesh.top_radius = 0.23
    tank_mesh.bottom_radius = 0.23
    tank_mesh.height = 0.66
    tank.mesh = tank_mesh
    tank.material_override = _material(Color("#6B8290"), 0.32)
    tank.position = Vector3(2.72, 0.63, -1.9)
    _apparatus_root.add_child(tank)
    _monsoon_storage_fill = MeshInstance3D.new()
    _monsoon_storage_fill.name = "StorageVolumeIndicator"
    var fill_mesh := CylinderMesh.new()
    fill_mesh.top_radius = 0.19
    fill_mesh.bottom_radius = 0.19
    fill_mesh.height = 0.48
    _monsoon_storage_fill.mesh = fill_mesh
    _monsoon_storage_fill.material_override = _material(Color("#55B9CF"), 0.28, 0.3)
    _monsoon_storage_fill.position = Vector3(2.72, 0.43, -1.9)
    _apparatus_root.add_child(_monsoon_storage_fill)

    _monsoon_water_surface = MeshInstance3D.new()
    _monsoon_water_surface.name = "ModelledStreetWater"
    var water_mesh := BoxMesh.new()
    water_mesh.size = Vector3(5.75, 0.035, 3.72)
    _monsoon_water_surface.mesh = water_mesh
    var water_material := _material(Color(0.18, 0.57, 0.75, 0.48), 0.18, 0.22)
    water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    water_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    water_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    _monsoon_water_surface.material_override = water_material
    _monsoon_water_surface.position = Vector3(0.0, 0.27, -0.05)
    _monsoon_water_surface.visible = false
    _apparatus_root.add_child(_monsoon_water_surface)

    var title := Label3D.new()
    title.name = "CityMainTitle"
    title.text = "CITY UNDER RAIN"
    title.font_size = 20
    title.pixel_size = 0.0042
    title.modulate = Color("#8DE0CD")
    title.position = Vector3(0.0, 3.08, -0.18)
    _apparatus_root.add_child(title)
    var subtitle := Label3D.new()
    subtitle.name = "CityContextLabel"
    subtitle.text = "STREETS  ·  RAIN  ·  STORAGE"
    subtitle.font_size = 11
    subtitle.pixel_size = 0.004
    subtitle.modulate = Color("#BED0D8")
    subtitle.position = Vector3(0.0, 2.82, -0.18)
    subtitle.visible = false
    _apparatus_root.add_child(subtitle)
    var controls_hint := Label3D.new()
    controls_hint.name = "CityControlsHint"
    controls_hint.text = "ADJUST  /  RUN  /  RETRY"
    controls_hint.font_size = 10
    controls_hint.pixel_size = 0.0038
    controls_hint.modulate = Color("#AFC7D1")
    controls_hint.position = Vector3(0.0, 2.58, -0.18)
    controls_hint.visible = false
    _apparatus_root.add_child(controls_hint)

    _monsoon_status_label = Label3D.new()
    _monsoon_status_label.text = "READY FOR YOUR STORM DESIGN"
    _monsoon_status_label.font_size = 12
    _monsoon_status_label.pixel_size = 0.004
    _monsoon_status_label.modulate = Color("#F0CD8A")
    _monsoon_status_label.position = Vector3(0.0, 0.40, 2.15)
    _apparatus_root.add_child(_monsoon_status_label)

    var random_seed := 241
    for index in range(28):
        random_seed = int((random_seed * 1103515245 + 12345) & 0x7fffffff)
        var x := -2.85 + float(random_seed % 570) / 100.0
        random_seed = int((random_seed * 1103515245 + 12345) & 0x7fffffff)
        var z := -2.05 + float(random_seed % 410) / 100.0
        var drop := MeshInstance3D.new()
        var drop_mesh := BoxMesh.new()
        drop_mesh.size = Vector3(0.012, 0.11, 0.012)
        drop.mesh = drop_mesh
        drop.material_override = _material(Color("#75CDE4"), 0.24, 0.22)
        drop.position = Vector3(x, 1.55 + float(index % 6) * 0.17, z)
        _apparatus_root.add_child(drop)
        _monsoon_rain_drops.append(drop)


func _build_city_vehicle(position: Vector3, yaw: float, body_color: Color) -> void:
    var vehicle := Node3D.new()
    vehicle.name = "NeighbourhoodVehicle"
    vehicle.position = position
    vehicle.rotation.y = yaw
    _apparatus_root.add_child(vehicle)

    _add_vehicle_box(vehicle, Vector3(0.92, 0.20, 0.42), Vector3(0.0, 0.20, 0.0), body_color)
    _add_vehicle_box(vehicle, Vector3(0.48, 0.18, 0.35), Vector3(-0.05, 0.37, 0.0), body_color.darkened(0.10))
    _add_vehicle_box(vehicle, Vector3(0.38, 0.015, 0.32), Vector3(-0.06, 0.47, 0.0), body_color.lightened(0.08))
    _add_vehicle_box(vehicle, Vector3(0.035, 0.18, 0.34), Vector3(0.19, 0.38, 0.0), Color("#1C2A30"))
    _add_vehicle_box(vehicle, Vector3(0.08, 0.11, 0.026), Vector3(0.22, 0.37, -0.17), Color("#9CB4B0"))
    _add_vehicle_box(vehicle, Vector3(0.08, 0.11, 0.026), Vector3(0.22, 0.37, 0.17), Color("#9CB4B0"))

    # Front and rear bumpers, lamps and side trim.
    _add_vehicle_box(vehicle, Vector3(0.045, 0.07, 0.46), Vector3(0.47, 0.18, 0.0), Color("#87908B"))
    _add_vehicle_box(vehicle, Vector3(0.045, 0.07, 0.46), Vector3(-0.47, 0.18, 0.0), Color("#4B5558"))
    for side in [-1.0, 1.0]:
        _add_vehicle_box(vehicle, Vector3(0.025, 0.035, 0.09), Vector3(0.49, 0.23, side * 0.13), Color("#E7D4A0"))
        _add_vehicle_box(vehicle, Vector3(0.025, 0.045, 0.09), Vector3(-0.49, 0.23, side * 0.13), Color("#A85143"))
        _add_vehicle_box(vehicle, Vector3(0.54, 0.018, 0.025), Vector3(-0.02, 0.24, side * 0.216), Color("#6E7775"))
        _add_vehicle_box(vehicle, Vector3(0.045, 0.025, 0.07), Vector3(0.12, 0.26, side * 0.235), Color("#C2B38F"))
        var wheel_root := Node3D.new()
        wheel_root.position = Vector3(-0.27, 0.13, side * 0.21)
        vehicle.add_child(wheel_root)
        var wheel := MeshInstance3D.new()
        var wheel_mesh := CylinderMesh.new()
        wheel_mesh.top_radius = 0.095
        wheel_mesh.bottom_radius = 0.095
        wheel_mesh.height = 0.06
        wheel_mesh.radial_segments = 16
        wheel.mesh = wheel_mesh
        wheel.rotation_degrees.x = 90.0
        wheel.material_override = _material(Color("#161C20"), 0.94)
        wheel_root.add_child(wheel)
        var hub := MeshInstance3D.new()
        var hub_mesh := CylinderMesh.new()
        hub_mesh.top_radius = 0.044
        hub_mesh.bottom_radius = 0.044
        hub_mesh.height = 0.065
        hub.mesh = hub_mesh
        hub.rotation_degrees.x = 90.0
        hub.material_override = _material(Color("#A1A39A"), 0.32)
        hub_root_position(hub, side)
        wheel_root.add_child(hub)
        var rear_wheel := wheel.duplicate() as MeshInstance3D
        rear_wheel.position.x = 0.54
        wheel_root.add_child(rear_wheel)
        var rear_hub := hub.duplicate() as MeshInstance3D
        rear_hub.position.x = 0.54
        wheel_root.add_child(rear_hub)

func _add_vehicle_box(parent: Node3D, size: Vector3, position: Vector3, color: Color) -> void:
    var mesh_instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mesh_instance.mesh = mesh
    mesh_instance.material_override = _material(color, 0.42)
    mesh_instance.position = position
    parent.add_child(mesh_instance)


func hub_root_position(hub: MeshInstance3D, side: float) -> void:
    hub.position = Vector3(0.0, 0.0, side * 0.006)


func _build_city_lamp(position: Vector3) -> void:
    _add_sphere(0.075, position + Vector3(0.0, 0.08, 0.0), Color("#545E5C"))
    _add_segment(position + Vector3(0.0, 0.12, 0.0), position + Vector3(0.0, 1.48, 0.0), 0.045, Color("#606E69"))
    _add_segment(position + Vector3(0.0, 1.46, 0.0), position + Vector3(0.22, 1.52, 0.0), 0.035, Color("#78837D"))
    _add_box(Vector3(0.30, 0.065, 0.12), position + Vector3(0.18, 1.50, 0.0), Color("#4A5D5B"))
    _add_box(Vector3(0.24, 0.018, 0.09), position + Vector3(0.18, 1.455, 0.0), Color("#F1E5BF"))
    var lamp_light := OmniLight3D.new()
    lamp_light.light_color = Color("#FFE3B2")
    lamp_light.light_energy = 0.28
    lamp_light.omni_range = 1.2
    lamp_light.position = position + Vector3(0.18, 1.42, 0.0)
    _apparatus_root.add_child(lamp_light)


func _default_mission_parameters() -> Dictionary:
    var defaults: Dictionary = {}
    if _mission == null:
        return defaults
    for parameter: Dictionary in _mission.parameters:
        defaults[str(parameter.get("id", ""))] = float(parameter.get("default", 0.0))
    return defaults




func _build_pendulum_apparatus() -> void:
    # Precision bench-mounted rig with a rigid frame, pivot housing and
    # graduated angle reference. The bob and rod remain physically animated.
    _add_box(Vector3(2.25, 0.18, 0.86), Vector3(0.0, 0.13, -0.08), Color("#3D4848"))
    _add_box(Vector3(2.05, 0.06, 0.72), Vector3(0.0, 0.25, -0.08), Color("#66736E"))
    var frame_color := Color("#87938E")
    _add_box(Vector3(1.92, 0.14, 0.16), Vector3(0.0, 2.43, -0.18), frame_color)
    _add_box(Vector3(0.13, 2.05, 0.14), Vector3(-0.84, 1.43, -0.18), frame_color)
    _add_box(Vector3(0.13, 2.05, 0.14), Vector3(0.84, 1.43, -0.18), frame_color)
    _add_box(Vector3(0.46, 0.10, 0.42), Vector3(-0.84, 0.30, -0.18), Color("#465453"))
    _add_box(Vector3(0.46, 0.10, 0.42), Vector3(0.84, 0.30, -0.18), Color("#465453"))
    _add_segment(Vector3(-0.84, 0.50, -0.18), Vector3(-0.55, 0.86, -0.18), 0.045, Color("#697975"))
    _add_segment(Vector3(0.84, 0.50, -0.18), Vector3(0.55, 0.86, -0.18), 0.045, Color("#697975"))

    # Bench feet, anchor bolts and a dark equipment plinth.
    for foot_x in [-0.88, 0.88]:
        _add_box(Vector3(0.34, 0.12, 0.48), Vector3(foot_x, 0.08, 0.26), Color("#252F33"))
        for bolt_z in [-0.12, 0.12]:
            _add_sphere(0.028, Vector3(foot_x, 0.15, 0.26 + bolt_z), Color("#C0AD83"))
    _add_box(Vector3(1.78, 0.035, 0.05), Vector3(0.0, 0.34, 0.38), Color("#B18D5B"))
    _add_box(Vector3(0.48, 0.18, 0.20), Vector3(0.0, 1.95, 0.13), Color("#344247"))
    _add_box(Vector3(0.32, 0.035, 0.035), Vector3(0.0, 1.95, 0.245), Color("#C0B28E"))
    _pendulum_rig = Node3D.new()
    _pendulum_rig.name = "AnimatedPendulumRig"
    _pendulum_rig.position = Vector3(0.0, 2.34, -0.08)
    _apparatus_root.add_child(_pendulum_rig)

    var pivot_housing := MeshInstance3D.new()
    var housing_mesh := CylinderMesh.new()
    housing_mesh.top_radius = 0.105
    housing_mesh.bottom_radius = 0.105
    housing_mesh.height = 0.18
    pivot_housing.mesh = housing_mesh
    pivot_housing.material_override = _material(Color("#A3ACA4"), 0.30)
    pivot_housing.rotation_degrees.x = 90.0
    pivot_housing.position = Vector3(0.0, 0.0, 0.02)
    _pendulum_rig.add_child(pivot_housing)

    var pivot := MeshInstance3D.new()
    var pivot_mesh := SphereMesh.new()
    pivot_mesh.radius = 0.065
    pivot_mesh.height = 0.13
    pivot.mesh = pivot_mesh
    pivot.material_override = _material(Color("#E0B777"), 0.20, 0.18)
    _pendulum_rig.add_child(pivot)

    var rod := MeshInstance3D.new()
    var rod_mesh := CylinderMesh.new()
    rod_mesh.top_radius = 0.018
    rod_mesh.bottom_radius = 0.024
    rod_mesh.height = 1.0
    rod.mesh = rod_mesh
    rod.material_override = _material(Color("#C8D0C7"), 0.24)
    rod.position = Vector3(0.0, -0.50, 0.0)
    _pendulum_rig.add_child(rod)

    var bob := MeshInstance3D.new()
    var bob_mesh := SphereMesh.new()
    bob_mesh.radius = 0.17
    bob_mesh.height = 0.34
    bob.mesh = bob_mesh
    bob.material_override = _material(Color("#A9B7B1"), 0.18)
    bob.position = Vector3(0.0, -1.0, 0.0)
    _pendulum_rig.add_child(bob)

    # A fixed degree guide is deliberately behind the moving rod so the
    # learner can read angular displacement without leaving the 3D scene.
    for tick in range(-8, 9):
        var angle := deg_to_rad(float(tick) * 10.0)
        var inner := Vector3(sin(angle) * 0.46, -cos(angle) * 0.46, -0.22)
        var outer := Vector3(sin(angle) * 0.56, -cos(angle) * 0.56, -0.22)
        var major := tick % 2 == 0
        _add_segment(Vector3(inner.x, inner.y + 2.34, inner.z), Vector3(outer.x, outer.y + 2.34, outer.z), 0.014 if major else 0.008, Color("#B9C5B8") if major else Color("#7D8D87"))
    _add_segment(Vector3(-0.62, 2.33, -0.24), Vector3(0.62, 2.33, -0.24), 0.012, Color("#71837C"))


func _build_beam_apparatus() -> void:
    # A full-width structural test rig: dark fabricated frame, bearing blocks,
    # a segmented steel I-section, load hanger and a physical deflection scale.
    _add_box(Vector3(3.35, 0.18, 0.90), Vector3(0.0, 0.13, -0.10), Color("#303C3E"))
    _add_box(Vector3(3.12, 0.055, 0.74), Vector3(0.0, 0.245, -0.10), Color("#4A5958"))
    _add_box(Vector3(3.02, 0.025, 0.035), Vector3(0.0, 0.285, 0.355), Color("#A27E56"))

    for side in [-1.0, 1.0]:
        var support_x: float = float(side) * 1.20
        _add_box(Vector3(0.54, 0.13, 0.58), Vector3(support_x, 0.34, -0.10), Color("#465451"))
        _add_box(Vector3(0.36, 0.34, 0.36), Vector3(support_x, 0.58, -0.10), Color("#697A74"))
        _add_box(Vector3(0.48, 0.075, 0.42), Vector3(support_x, 0.79, -0.10), Color("#596C67"))
        var roller := MeshInstance3D.new()
        var roller_mesh := CylinderMesh.new()
        roller_mesh.top_radius = 0.105
        roller_mesh.bottom_radius = 0.105
        roller_mesh.height = 0.34
        roller.mesh = roller_mesh
        roller.rotation_degrees.x = 90.0
        roller.position = Vector3(support_x, 0.91, -0.10)
        roller.material_override = _material(Color("#94A19A"), 0.24)
        _apparatus_root.add_child(roller)
        for bolt_side in [-1.0, 1.0]:
            _add_sphere(0.034, Vector3(support_x + bolt_side * 0.16, 0.58, 0.085), Color("#C2B9A4"), 0.04)
        _add_box(Vector3(0.62, 0.045, 0.66), Vector3(support_x, 0.25, -0.10), Color("#394847"))

    _beam_segments.clear()
    const SEGMENTS := 24
    var segment_length := 2.4 / float(SEGMENTS)
    for index in range(SEGMENTS):
        var segment := Node3D.new()
        segment.name = "DeflectingBeamSegment_%02d" % index
        segment.position = Vector3(-1.2 + (float(index) + 0.5) * segment_length, 1.04, -0.10)
        _apparatus_root.add_child(segment)

        var web := MeshInstance3D.new()
        web.name = "SteelWeb"
        var web_mesh := BoxMesh.new()
        web_mesh.size = Vector3(segment_length + 0.009, 0.095, 0.052)
        web.mesh = web_mesh
        web.material_override = _material(Color("#526B70"), 0.34)
        segment.add_child(web)

        var top_flange := MeshInstance3D.new()
        top_flange.name = "TopFlange"
        var top_mesh := BoxMesh.new()
        top_mesh.size = Vector3(segment_length + 0.012, 0.026, 0.25)
        top_flange.mesh = top_mesh
        top_flange.material_override = _material(Color("#718A87"), 0.30)
        top_flange.position.y = 0.058
        segment.add_child(top_flange)

        var bottom_flange := MeshInstance3D.new()
        bottom_flange.name = "BottomFlange"
        var bottom_mesh := BoxMesh.new()
        bottom_mesh.size = Vector3(segment_length + 0.012, 0.026, 0.25)
        bottom_flange.mesh = bottom_mesh
        bottom_flange.material_override = _material(Color("#465B60"), 0.36)
        bottom_flange.position.y = -0.058
        segment.add_child(bottom_flange)

        # Small fastener heads make the segmented beam read as fabricated steel.
        for face_side in [-1.0, 1.0]:
            var bolt := MeshInstance3D.new()
            var bolt_mesh := CylinderMesh.new()
            bolt_mesh.top_radius = 0.018
            bolt_mesh.bottom_radius = 0.018
            bolt_mesh.height = 0.012
            bolt.mesh = bolt_mesh
            bolt.rotation_degrees.x = 90.0
            bolt.material_override = _material(Color("#B3B9AD"), 0.25)
            bolt.position = Vector3(0.0, 0.0, face_side * 0.035)
            segment.add_child(bolt)

        _beam_segments.append(segment)

    # Uprights, cross-bracing and floor anchors turn the apparatus into a test-bay rig.
    for frame_side in [-1.0, 1.0]:
        _add_box(Vector3(0.12, 2.35, 0.12), Vector3(frame_side * 1.58, 1.28, -0.32), Color("#344246"))
        _add_box(Vector3(0.42, 0.10, 0.52), Vector3(frame_side * 1.58, 0.22, -0.32), Color("#69746D"))
        _add_segment(Vector3(frame_side * 1.58, 0.52, -0.32), Vector3(frame_side * 1.10, 1.04, -0.32), 0.055, Color("#8D958A"))
        _add_box(Vector3(0.20, 0.045, 0.38), Vector3(frame_side * 1.58, 2.40, -0.32), Color("#BE985F"))
    _add_box(Vector3(3.5, 0.12, 0.10), Vector3(0.0, 2.48, -0.32), Color("#59676A"))
    # Central loading hanger and a machined weight stack.
    _add_segment(Vector3(0.0, 1.82, -0.10), Vector3(0.0, 1.20, -0.10), 0.032, Color("#C49A63"))
    _add_box(Vector3(0.42, 0.09, 0.36), Vector3(0.0, 1.86, -0.10), Color("#8B6747"))
    for weight_index in range(3):
        var weight := MeshInstance3D.new()
        var weight_mesh := CylinderMesh.new()
        weight_mesh.top_radius = 0.15 - float(weight_index) * 0.012
        weight_mesh.bottom_radius = 0.15 - float(weight_index) * 0.012
        weight_mesh.height = 0.10
        weight.mesh = weight_mesh
        weight.material_override = _material(Color("#9A7654"), 0.32)
        weight.position = Vector3(0.0, 1.70 - float(weight_index) * 0.105, -0.10)
        _apparatus_root.add_child(weight)

    # Front datum scale and centreline pointer make the deformation inspectable.
    _add_box(Vector3(2.62, 0.035, 0.065), Vector3(0.0, 0.91, 0.25), Color("#6D817B"))
    for index in range(25):
        var x := -1.20 + float(index) * 0.10
        var major := index % 5 == 0
        _add_box(Vector3(0.012, 0.045 if major else 0.025, 0.02), Vector3(x, 0.95, 0.25), Color("#D1B17D") if major else Color("#A7B3A8"))

    # Dial indicator and rigid stand are independent of the bending member.
    _add_box(Vector3(0.075, 0.62, 0.075), Vector3(0.0, 2.05, 0.42), Color("#52635E"))
    _add_box(Vector3(0.55, 0.075, 0.075), Vector3(0.0, 2.36, 0.42), Color("#6E7C75"))
    var dial := MeshInstance3D.new()
    dial.name = "DeflectionDial"
    var dial_mesh := CylinderMesh.new()
    dial_mesh.top_radius = 0.15
    dial_mesh.bottom_radius = 0.15
    dial_mesh.height = 0.055
    dial.mesh = dial_mesh
    dial.rotation_degrees.x = 90.0
    dial.position = Vector3(0.0, 2.30, 0.48)
    dial.material_override = _material(Color("#68766F"), 0.34)
    _apparatus_root.add_child(dial)
    for tick_index in range(12):
        var tick_angle := TAU * float(tick_index) / 12.0
        var tick_position := Vector3(sin(tick_angle) * 0.115, 2.30 + cos(tick_angle) * 0.115, 0.535)
        _add_sphere(0.009, tick_position, Color("#C9C5B1"))
    _add_segment(Vector3(0.0, 2.30, 0.548), Vector3(0.075, 2.355, 0.548), 0.012, Color("#C58A62"))

    var note := Label3D.new()
    note.text = "MIDSPAN MOVEMENT  /  VISUAL DEFLECTION EXAGGERATED"
    note.font_size = 10
    note.pixel_size = 0.004
    note.modulate = Color("#D6B27D")
    note.position = Vector3(0.0, 2.66, -0.12)
    _apparatus_root.add_child(note)


func _build_reaction_apparatus() -> void:
    _reaction_particles.clear()
    _chemistry_beaker_bubbles.clear()
    _chemistry_beaker = null
    _chemistry_beaker_liquid = null
    _chemistry_beaker_liquid_material = null
    _chemistry_pour_stream = null
    _reaction_rate_visual = 0.0

    # The reference-backed experiment is an acetaldehyde shock-tube Arrhenius
    # model. Keep the hero apparatus visibly a horizontal, sealed shock tube
    # rather than dressing the measurement as a liquid flask experiment.
    var heating_deck := MeshInstance3D.new()
    heating_deck.name = "ShockTubeHeaterDeck"
    var deck_mesh := BoxMesh.new()
    deck_mesh.size = Vector3(1.78, 0.12, 0.62)
    heating_deck.mesh = deck_mesh
    heating_deck.material_override = _material(Color("#164C91"), 0.34, 0.04)
    heating_deck.position = Vector3(0.0, 1.06, -0.30)
    _apparatus_root.add_child(heating_deck)

    var heater_top := MeshInstance3D.new()
    heater_top.name = "ShockTubeCeramicTop"
    var heater_mesh := BoxMesh.new()
    heater_mesh.size = Vector3(1.66, 0.025, 0.54)
    heater_top.mesh = heater_mesh
    heater_top.material_override = _material(Color("#D7E0E2"), 0.28, 0.02)
    heater_top.position = Vector3(0.0, 1.135, -0.30)
    _apparatus_root.add_child(heater_top)

    # Horizontal quartz reaction tube, metal end couplers and two clamp stands.
    var tube := MeshInstance3D.new()
    tube.name = "ShockTubeReactionVessel"
    var tube_mesh := CylinderMesh.new()
    tube_mesh.top_radius = 0.135
    tube_mesh.bottom_radius = 0.135
    tube_mesh.height = 1.48
    tube_mesh.radial_segments = 40
    tube.mesh = tube_mesh
    var glass := _material(Color(0.60, 0.82, 0.90, 0.48), 0.18, 0.0)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    tube.material_override = glass
    tube.rotation_degrees.z = 90.0
    tube.position = Vector3(0.0, 1.43, -0.30)
    _apparatus_root.add_child(tube)

    for end_index in range(2):
        var side := -1.0 if end_index == 0 else 1.0
        var x := side * 0.735
        var coupler := MeshInstance3D.new()
        coupler.name = "ShockTubeEndCoupler_%d" % end_index
        var coupler_mesh := CylinderMesh.new()
        coupler_mesh.top_radius = 0.17
        coupler_mesh.bottom_radius = 0.17
        coupler_mesh.height = 0.12
        coupler_mesh.radial_segments = 32
        coupler.mesh = coupler_mesh
        coupler.rotation_degrees.z = 90.0
        coupler.position = Vector3(x, 1.43, -0.30)
        coupler.material_override = _material(Color("#8A9BA2"), 0.28, 0.03)
        _apparatus_root.add_child(coupler)

        var cap := MeshInstance3D.new()
        cap.name = "ShockTubeEndCap_%d" % end_index
        var cap_mesh := CylinderMesh.new()
        cap_mesh.top_radius = 0.12
        cap_mesh.bottom_radius = 0.12
        cap_mesh.height = 0.07
        cap.mesh = cap_mesh
        cap.rotation_degrees.z = 90.0
        cap.position = Vector3(x + side * 0.085, 1.43, -0.30)
        cap.material_override = _material(Color("#365B78"), 0.28, 0.02)
        _apparatus_root.add_child(cap)

        var collar := MeshInstance3D.new()
        collar.name = "ShockTubeSensorCollar_%d" % end_index
        var collar_mesh := TorusMesh.new()
        collar_mesh.inner_radius = 0.145
        collar_mesh.outer_radius = 0.17
        collar_mesh.rings = 24
        collar_mesh.ring_segments = 12
        collar.mesh = collar_mesh
        collar.position = Vector3(side * 0.49, 1.43, -0.30)
        collar.rotation_degrees.z = 90.0
        collar.material_override = _material(Color("#D6A45F"), 0.32, 0.05)
        _apparatus_root.add_child(collar)

    for stand_index in range(2):
        var stand_x := -0.43 if stand_index == 0 else 0.43
        var foot := MeshInstance3D.new()
        foot.name = "ShockTubeStandFoot_%d" % stand_index
        var foot_mesh := BoxMesh.new()
        foot_mesh.size = Vector3(0.42, 0.055, 0.20)
        foot.mesh = foot_mesh
        foot.material_override = _material(Color("#263B4E"), 0.48)
        foot.position = Vector3(stand_x, 1.22, -0.30)
        _apparatus_root.add_child(foot)

        var stem := MeshInstance3D.new()
        stem.name = "ShockTubeStandStem_%d" % stand_index
        var stem_mesh := CylinderMesh.new()
        stem_mesh.top_radius = 0.018
        stem_mesh.bottom_radius = 0.018
        stem_mesh.height = 0.30
        stem.mesh = stem_mesh
        stem.material_override = _material(Color("#84949B"), 0.28, 0.0)
        stem.position = Vector3(stand_x, 1.385, -0.30)
        _apparatus_root.add_child(stem)

        var clamp := MeshInstance3D.new()
        clamp.name = "ShockTubeClamp_%d" % stand_index
        var clamp_mesh := TorusMesh.new()
        clamp_mesh.inner_radius = 0.135
        clamp_mesh.outer_radius = 0.155
        clamp_mesh.rings = 20
        clamp_mesh.ring_segments = 12
        clamp.mesh = clamp_mesh
        clamp.position = Vector3(stand_x, 1.43, -0.30)
        clamp.rotation_degrees.z = 90.0
        clamp.material_override = _material(Color("#B6C2C4"), 0.24)
        _apparatus_root.add_child(clamp)

    # Coloured tracer markers are an explanatory visual, not individually
    # tracked molecules. Their motion/brightness follows the fitted rate.
    var reactant_material := _material(Color("#E9A15D"), 0.28, 0.25)
    var product_material := _material(Color("#57C5DB"), 0.24, 0.32)
    for index in range(10):
        var marker := MeshInstance3D.new()
        marker.name = "ShockTubeGasTracer_%02d" % index
        var marker_mesh := SphereMesh.new()
        marker_mesh.radius = 0.035
        marker_mesh.height = 0.07
        marker_mesh.radial_segments = 16
        marker.mesh = marker_mesh
        marker.material_override = reactant_material if index % 2 == 0 else product_material
        marker.position = Vector3(
            -0.48 + float(index) * 0.105,
            1.43 + 0.045 * cos(float(index) * 2.2),
            -0.30 + 0.035 * sin(float(index) * 1.7)
        )
        _apparatus_root.add_child(marker)
        _reaction_particles.append(marker)

    var tube_label := Label3D.new()
    tube_label.name = "ShockTubeLabel"
    tube_label.text = "ACETALDEHYDE SHOCK TUBE"
    tube_label.font_size = 11
    tube_label.pixel_size = 0.0032
    tube_label.outline_size = 0
    tube_label.modulate = Color("#27465C")
    tube_label.position = Vector3(0.0, 2.24, 0.22)
    _apparatus_root.add_child(tube_label)

    var temperature_label := Label3D.new()
    temperature_label.name = "ShockTubeTemperatureNote"
    temperature_label.text = "ARRHENIUS FIT  ·  NIST SOURCE DATA"
    temperature_label.font_size = 9
    temperature_label.pixel_size = 0.0038
    temperature_label.modulate = Color("#526B7A")
    temperature_label.position = Vector3(-0.82, 1.06, -0.30)
    _apparatus_root.add_child(temperature_label)

    _reaction_light = OmniLight3D.new()
    _reaction_light.name = "ReactionHeatIndicator"
    _reaction_light.position = Vector3(0.0, 1.52, -0.30)
    _reaction_light.light_color = Color("#F2A36D")
    _reaction_light.light_energy = 0.12
    _reaction_light.omni_range = 1.8
    _reaction_light.shadow_enabled = false
    _apparatus_root.add_child(_reaction_light)

    _build_reaction_prediction_pad()
    _build_chemistry_prep_beaker()
    _build_patch_robot_station()


func _build_reaction_prediction_pad() -> void:
    var pad := Node3D.new()
    pad.name = "ReactionPredictionPad"
    pad.position = Vector3(-0.02, 0.99, -0.50)
    _apparatus_root.add_child(pad)

    var heading := Label3D.new()
    heading.name = "PredictionPrompt"
    heading.text = "PREDICT  /  TEMPERATURE RISES"
    heading.font_size = 10
    heading.pixel_size = 0.004
    heading.modulate = Color("#23465F")
    heading.position = Vector3(0.0, 0.20, -0.18)
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pad.add_child(heading)

    var choices: Array[Dictionary] = [
        {
            "label": "RISE",
            "position": Vector3(-0.25, 0.06, 0.0),
            "statement": "Raising temperature will increase the fitted reaction-rate constant.",
            "color": Color("#1A8F78")
        },
        {
            "label": "FALL",
            "position": Vector3(0.0, 0.06, 0.0),
            "statement": "Raising temperature will decrease the fitted reaction-rate constant.",
            "color": Color("#B65E58")
        },
        {
            "label": "SAME",
            "position": Vector3(0.25, 0.06, 0.0),
            "statement": "Raising temperature will not change the fitted reaction-rate constant.",
            "color": Color("#3A709E")
        }
    ]
    for choice: Dictionary in choices:
        var area := Area3D.new()
        area.name = "Predict_" + str(choice["label"])
        area.position = choice["position"]
        area.collision_layer = 2
        area.collision_mask = 1
        area.add_to_group("rigor_interactable")
        area.set_meta("rigor_station_action", "prediction_choice")
        area.set_meta("rigor_prediction_statement", str(choice["statement"]))
        area.set_meta("rigor_prompt", "E / COMMIT PREDICTION  ·  " + str(choice["label"]))
        var collision := CollisionShape3D.new()
        var shape := SphereShape3D.new()
        shape.radius = 0.13
        collision.shape = shape
        area.add_child(collision)

        var button := MeshInstance3D.new()
        button.name = "PredictionSwitch"
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.105
        mesh.bottom_radius = 0.12
        mesh.height = 0.055
        mesh.radial_segments = 24
        button.mesh = mesh
        var material := StandardMaterial3D.new()
        material.albedo_color = choice["color"]
        material.roughness = 0.32
        material.metallic = 0.12
        material.emission_enabled = true
        material.emission = choice["color"]
        material.emission_energy_multiplier = 0.10
        button.material_override = material
        area.add_child(button)

        var label := Label3D.new()
        label.name = "PredictionLabel"
        label.text = str(choice["label"])
        label.font_size = 12
        label.pixel_size = 0.0038
        label.modulate = Color("#F4F7F5")
        label.position = Vector3(0.0, 0.035, -0.015)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        area.add_child(label)
        pad.add_child(area)


func _set_reaction_prediction_pad_locked(locked: bool) -> void:
    var pad := _apparatus_root.get_node_or_null("ReactionPredictionPad") as Node3D if is_instance_valid(_apparatus_root) else null
    if pad == null:
        return
    for child in pad.get_children():
        if child is Area3D:
            var area := child as Area3D
            area.collision_layer = 0 if locked else 2
            var switch := area.get_node_or_null("PredictionSwitch") as MeshInstance3D
            if switch != null and switch.material_override is StandardMaterial3D:
                var material := switch.material_override as StandardMaterial3D
                material.albedo_color = Color("#6D7C84") if locked else material.albedo_color


func _build_patch_robot_station() -> void:
    # PATCH's original mesh is authored in the Blender room GLB. This area
    # connects the visible robot to its offline misconception-repair guidance.
    var area := Area3D.new()
    area.name = "PatchRobotInteraction"
    area.position = Vector3(1.0, 1.16, -0.30)
    area.collision_layer = 2
    area.collision_mask = 1
    area.add_to_group("rigor_interactable")
    area.set_meta("rigor_station_action", "patch_hint")
    area.set_meta("rigor_prompt", "E / ASK PATCH  ·  REVIEW YOUR LAST MISCONCEPTION")
    var collision := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = 0.34
    collision.shape = shape
    area.add_child(collision)
    _apparatus_root.add_child(area)

    var label := Label3D.new()
    label.name = "PatchRobotPrompt"
    label.text = "PATCH  /  ASK FOR A HINT"
    label.font_size = 9
    label.pixel_size = 0.004
    label.modulate = Color("#245A91")
    label.position = Vector3(1.0, 1.52, -0.30)
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _apparatus_root.add_child(label)


func _build_chemistry_prep_beaker() -> void:
    # A separate illustrative preparation beaker sits on the same bench. Its
    # fill/tilt/pour behaviour is an interaction exercise, not a measurement
    # from the shock-tube dataset.
    var beaker := RigidBody3D.new()
    beaker.name = "ChemistryPrepBeaker"
    beaker.mass = 0.26
    beaker.collision_layer = 2
    beaker.collision_mask = 1
    beaker.position = Vector3(-0.92, 1.245, -0.30)
    beaker.add_to_group("rigor_interactable")
    beaker.add_to_group("rigor_grabbable")
    beaker.set_meta("rigor_prompt", "F GRAB  ·  HOLD N + MOVE MOUSE TO TILT / POUR")
    beaker.set_meta("rigor_interaction_role", "illustrative_sample_prep")
    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.135
    shape.height = 0.48
    collision.shape = shape
    beaker.add_child(collision)

    var glass_mesh := MeshInstance3D.new()
    glass_mesh.name = "PrepBeakerGlass"
    var beaker_mesh := CylinderMesh.new()
    beaker_mesh.top_radius = 0.135
    beaker_mesh.bottom_radius = 0.135
    beaker_mesh.height = 0.48
    beaker_mesh.radial_segments = 36
    glass_mesh.mesh = beaker_mesh
    var glass_material := _material(Color(0.72, 0.88, 0.94, 0.22), 0.08, 0.0)
    glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    glass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    glass_mesh.material_override = glass_material
    beaker.add_child(glass_mesh)

    var rim := MeshInstance3D.new()
    rim.name = "PrepBeakerRim"
    var rim_mesh := TorusMesh.new()
    rim_mesh.inner_radius = 0.118
    rim_mesh.outer_radius = 0.137
    rim_mesh.rings = 24
    rim_mesh.ring_segments = 12
    rim.mesh = rim_mesh
    rim.position.y = 0.235
    rim.material_override = _material(Color("#B8D9E3"), 0.18, 0.02)
    beaker.add_child(rim)

    var liquid := MeshInstance3D.new()
    liquid.name = "PrepBeakerLiquidFill"
    _chemistry_beaker_fill_fraction = 0.62
    var liquid_mesh := CylinderMesh.new()
    liquid_mesh.top_radius = 0.104
    liquid_mesh.bottom_radius = 0.104
    liquid_mesh.height = 0.36
    liquid_mesh.radial_segments = 32
    liquid.mesh = liquid_mesh
    _chemistry_beaker_liquid_material = _material(Color(0.56, 0.22, 0.79, 0.78), 0.16, 0.04)
    _chemistry_beaker_liquid_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    liquid.material_override = _chemistry_beaker_liquid_material
    liquid.position.y = -0.24 + 0.18 * _chemistry_beaker_fill_fraction
    beaker.add_child(liquid)
    _chemistry_beaker_liquid = liquid

    for index in range(4):
        var bubble := MeshInstance3D.new()
        bubble.name = "PrepBeakerBubble_%02d" % index
        var bubble_mesh := SphereMesh.new()
        bubble_mesh.radius = 0.014 + float(index % 2) * 0.005
        bubble_mesh.height = bubble_mesh.radius * 2.0
        bubble.mesh = bubble_mesh
        bubble.material_override = _material(Color("#F5E6FF", 0.62), 0.1, 0.18)
        bubble.position = Vector3(-0.035 + float(index % 2) * 0.07, -0.14 + float(index) * 0.035, -0.025 + float(index % 3) * 0.025)
        beaker.add_child(bubble)
        _chemistry_beaker_bubbles.append(bubble)

    _apparatus_root.add_child(beaker)
    _chemistry_beaker = beaker

    var stream := MeshInstance3D.new()
    stream.name = "ChemistryPrepPourStream"
    var stream_mesh := CylinderMesh.new()
    stream_mesh.top_radius = 0.012
    stream_mesh.bottom_radius = 0.018
    stream_mesh.height = 1.0
    stream.mesh = stream_mesh
    stream.material_override = _chemistry_beaker_liquid_material
    stream.visible = false
    _apparatus_root.add_child(stream)
    _chemistry_pour_stream = stream

    _chemistry_pour_audio = AudioStreamPlayer3D.new()
    _chemistry_pour_audio.name = "ChemistryPourSound"
    _chemistry_pour_audio.stream = _make_chemistry_pour_audio()
    _chemistry_pour_audio.volume_db = -20.0
    _chemistry_pour_audio.unit_size = 3.0
    _chemistry_pour_audio.max_distance = 7.0
    _chemistry_pour_audio.autoplay = false
    beaker.add_child(_chemistry_pour_audio)


func _make_chemistry_pour_audio() -> AudioStreamWAV:
    const sample_rate := 22050
    const duration_seconds := 0.72
    var sample_count := int(sample_rate * duration_seconds)
    var pcm := PackedByteArray()
    pcm.resize(sample_count * 2)
    for index in range(sample_count):
        var time := float(index) / float(sample_rate)
        var modulation := 0.5 + 0.5 * sin(TAU * 3.1 * time)
        var low_rumble := sin(TAU * (68.0 + 11.0 * modulation) * time) * 0.14
        var liquid_burble := sin(TAU * (205.0 + 58.0 * modulation) * time) * 0.09
        var fine_texture := sin(float(index) * 12.9898) * sin(float(index) * 0.017) * 0.045
        var fade := 0.86 - 0.20 * time / duration_seconds
        var sample := clampf((low_rumble + liquid_burble + fine_texture) * fade, -0.85, 0.85)
        pcm.encode_s16(index * 2, int(round(sample * 32767.0)))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = sample_rate
    stream.stereo = false
    stream.data = pcm
    stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream.loop_begin = 0
    stream.loop_end = sample_count
    return stream


func _update_chemistry_prep_beaker(delta: float) -> void:
    if not is_instance_valid(_chemistry_beaker):
        return
    _reaction_animation_time += delta
    var body := _chemistry_beaker
    var body_up := body.global_basis.y.normalized()
    var tilt_angle := rad_to_deg(acos(clampf(body_up.dot(Vector3.UP), -1.0, 1.0)))
    var is_pouring := tilt_angle > 52.0 and _chemistry_beaker_fill_fraction > 0.015

    if is_pouring:
        var spill_rate := clampf((tilt_angle - 52.0) / 42.0, 0.0, 1.0) * 0.16
        _chemistry_beaker_fill_fraction = maxf(0.0, _chemistry_beaker_fill_fraction - delta * spill_rate)

    if is_instance_valid(_chemistry_pour_audio):
        if is_pouring and not _chemistry_was_pouring:
            _chemistry_pour_audio.play()
        elif not is_pouring and _chemistry_was_pouring:
            _chemistry_pour_audio.stop()
    _chemistry_was_pouring = is_pouring

    if is_instance_valid(_chemistry_beaker_liquid):
        var liquid := _chemistry_beaker_liquid
        var fill_scale := maxf(0.035, _chemistry_beaker_fill_fraction)
        var gravity_in_plane := Vector3.DOWN - body_up * Vector3.DOWN.dot(body_up)
        var slosh := Vector3.ZERO
        if gravity_in_plane.length_squared() > 0.0001:
            slosh = gravity_in_plane.normalized() * clampf((tilt_angle - 8.0) / 80.0, 0.0, 1.0) * 0.055
        var free_surface_height := -0.24 + _chemistry_beaker_fill_fraction * 0.36 * 0.5
        liquid.global_position = body.global_position + Vector3(slosh.x, free_surface_height, slosh.z)
        # Keep the liquid surface level with world gravity, not fixed to the
        # rotating glass body; horizontal slosh follows the vessel tilt.
        liquid.global_rotation = Vector3.ZERO
        liquid.scale = Vector3(1.0, fill_scale, 1.0)
        liquid.visible = _chemistry_beaker_fill_fraction > 0.015

    if is_instance_valid(_chemistry_pour_stream):
        _chemistry_pour_stream.visible = is_pouring
        if is_pouring:
            var gravity_in_plane := Vector3.DOWN - body_up * Vector3.DOWN.dot(body_up)
            if gravity_in_plane.length_squared() < 0.0001:
                gravity_in_plane = Vector3.FORWARD
            gravity_in_plane = gravity_in_plane.normalized()
            var lip := body.global_position + body_up * 0.20 + gravity_in_plane * 0.105
            var stream_end := lip + Vector3.DOWN * 0.34 + gravity_in_plane * 0.08
            var segment := stream_end - lip
            var stream := _chemistry_pour_stream
            stream.global_position = (lip + stream_end) * 0.5
            stream.global_basis = Basis(Quaternion(Vector3.UP, segment.normalized()))
            stream.scale = Vector3.ONE
            var mesh := stream.mesh as CylinderMesh
            if mesh != null:
                mesh.height = segment.length()

    for index in range(_chemistry_beaker_bubbles.size()):
        var bubble := _chemistry_beaker_bubbles[index]
        if not is_instance_valid(bubble):
            continue
        if tilt_angle < 34.0 and _chemistry_beaker_fill_fraction > 0.04:
            bubble.visible = true
            bubble.position.y += delta * (0.10 + _reaction_rate_visual * 0.09)
            if bubble.position.y > -0.015:
                bubble.position.y = -0.16 - float(index % 2) * 0.015
        else:
            bubble.visible = false



func _build_diffusion_apparatus() -> void:
    # A glass observation chamber with a visible concentration cloud.
    # The spheres are representative visual markers of a continuum field,
    # not individually tracked molecules or a measured particle trajectory.
    _diffusion_particles.clear()
    _add_box(Vector3(2.55, 0.10, 1.18), Vector3(0.0, 0.75, -0.1), Color("#455653"))
    _add_box(Vector3(2.42, 0.055, 1.04), Vector3(0.0, 0.82, -0.1), Color("#84948A"))
    var glass := _material(Color("#A7D3D0", 0.13), 0.16)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.albedo_color.a = 0.12
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    var back := MeshInstance3D.new()
    var back_mesh := BoxMesh.new()
    back_mesh.size = Vector3(2.36, 0.80, 0.028)
    back.mesh = back_mesh
    back.material_override = glass
    back.position = Vector3(0.0, 1.28, -0.60)
    _apparatus_root.add_child(back)
    for side in [-1.0, 1.0]:
        var wall := MeshInstance3D.new()
        var wall_mesh := BoxMesh.new()
        wall_mesh.size = Vector3(0.028, 0.80, 1.05)
        wall.mesh = wall_mesh
        wall.material_override = glass
        wall.position = Vector3(side * 1.18, 1.28, -0.08)
        _apparatus_root.add_child(wall)
    var top := MeshInstance3D.new()
    var top_mesh := BoxMesh.new()
    top_mesh.size = Vector3(2.36, 0.028, 1.05)
    top.mesh = top_mesh
    top.material_override = glass
    top.position = Vector3(0.0, 1.69, -0.08)
    _apparatus_root.add_child(top)
    _add_box(Vector3(0.035, 0.90, 0.035), Vector3(-1.15, 1.25, 0.43), Color("#6C7F78"))
    _add_box(Vector3(0.035, 0.90, 0.035), Vector3(1.15, 1.25, 0.43), Color("#6C7F78"))
    _add_box(Vector3(2.34, 0.035, 0.035), Vector3(0.0, 1.70, 0.43), Color("#6C7F78"))

    # Machined chamber clamps, corner bolts and service ports.
    for side in [-1.0, 1.0]:
        _add_box(Vector3(0.12, 0.98, 0.12), Vector3(side * 1.22, 1.28, -0.08), Color("#58666A"))
        _add_box(Vector3(0.20, 0.10, 0.22), Vector3(side * 1.22, 0.78, -0.08), Color("#7B827A"))
        _add_box(Vector3(0.20, 0.10, 0.22), Vector3(side * 1.22, 1.78, -0.08), Color("#7B827A"))
        for vertical in [0.0, 1.0]:
            _add_sphere(0.035, Vector3(side * 1.22, 1.77, -0.08 + (vertical - 1.0) * 0.2), Color("#C0AE88"))
    _add_box(Vector3(2.50, 0.045, 0.13), Vector3(0.0, 0.90, 0.58), Color("#3E4E52"))
    _add_box(Vector3(0.16, 0.32, 0.16), Vector3(1.42, 1.18, 0.30), Color("#788680"))
    _add_box(Vector3(0.26, 0.07, 0.28), Vector3(1.42, 1.40, 0.30), Color("#C29A66"))
    # Left-side source reservoir communicates the initial concentration step.
    _add_box(Vector3(0.30, 0.54, 0.72), Vector3(-1.48, 1.19, -0.08), Color("#455D5C"))
    _add_box(Vector3(0.22, 0.44, 0.58), Vector3(-1.48, 1.19, -0.08), Color("#D7A56B"))
    for index in range(180):
        var particle := MeshInstance3D.new()
        particle.name = "ConcentrationMarker_%03d" % index
        var particle_mesh := SphereMesh.new()
        var radius := 0.018 + float(index % 4) * 0.0025
        particle_mesh.radius = radius
        particle_mesh.height = radius * 2.0
        particle.mesh = particle_mesh
        particle.material_override = _material(Color("#E9B77B"), 0.35, 0.20)
        var x := -1.05 + float((index * 37) % 180) / 180.0 * 2.10
        var y := 0.98 + float((index * 17) % 100) / 100.0 * 0.52
        var z := -0.53 + float((index * 53) % 100) / 100.0 * 0.90
        particle.position = Vector3(x, y, z)
        particle.visible = x < 0.0
        _apparatus_root.add_child(particle)
        _diffusion_particles.append(particle)

    var label := Label3D.new()
    label.text = "PARTICLE SPREAD  /  REPRESENTATIVE CONCENTRATION MARKERS"
    label.font_size = 10
    label.pixel_size = 0.004
    label.modulate = Color("#B9D8D0")
    label.position = Vector3(0.0, 2.05, -0.1)
    _apparatus_root.add_child(label)


func _apply_apparatus_response(parameters: Dictionary, result: Dictionary) -> void:
    if _mission == null:
        return
    if _mission.mission_id == &"pendulum":
        _pendulum_period = float(result.metrics.get("finite_amplitude_period_s", 2.0))
        _pendulum_amplitude = deg_to_rad(float(parameters.get("initial_angle_deg", 35.0)))
        _visual_elapsed = 0.0
    elif _mission.mission_id == &"reaction_landscape":
        var rate := float(result.metrics.get("rate_constant_s_1", result.metrics.get("rate_constant_cm3_molecule_s", 0.0)))
        const pre_exponential_factor := 2.8e14
        const activation_energy_j_mol := 309049.0
        const gas_constant := 8.314462618
        var minimum_log_rate := log(pre_exponential_factor * exp(-activation_energy_j_mol / (gas_constant * 1250.0))) / log(10.0)
        var maximum_log_rate := log(pre_exponential_factor * exp(-activation_energy_j_mol / (gas_constant * 1650.0))) / log(10.0)
        var log_rate := log(maxf(rate, 1e-30)) / log(10.0)
        var normalised := clampf(inverse_lerp(minimum_log_rate, maximum_log_rate, log_rate), 0.0, 1.0)
        _reaction_rate_visual = normalised
        if is_instance_valid(_reaction_light):
            _reaction_light.light_energy = 0.10 + normalised * 0.42
        if is_instance_valid(_chemistry_beaker_liquid_material):
            var mixture_colour := Color("#8062C8").lerp(Color("#E24F91"), normalised)
            _chemistry_beaker_liquid_material.albedo_color = Color(mixture_colour.r, mixture_colour.g, mixture_colour.b, 0.78)
        for index in range(_reaction_particles.size()):
            var marker := _reaction_particles[index]
            if is_instance_valid(marker):
                marker.scale = Vector3.ONE * (0.78 + normalised * 0.34)
    elif _mission.mission_id == &"beam":
        _update_beam_deflection(float(result.metrics.get("midspan_deflection_mm", 0.0)))
    elif _mission.mission_id == &"diffusion":
        _update_diffusion_field(result.get("series", []))
    elif _mission.mission_id == &"monsoon_city":
        _update_monsoon_city(result)


func _process(delta: float) -> void:
    if is_instance_valid(_pendulum_rig) and _pendulum_period > 0.0:
        _visual_elapsed += delta
        _pendulum_rig.rotation.z = _pendulum_amplitude * cos(TAU * _visual_elapsed / _pendulum_period)
    if _mission != null and _mission.mission_id == &"reaction_landscape":
        _update_chemistry_prep_beaker(delta)
        for index in range(_reaction_particles.size()):
            var marker := _reaction_particles[index]
            if not is_instance_valid(marker):
                continue
            marker.position.x = -0.48 + float(index) * 0.105 + sin(_reaction_animation_time * (0.8 + _reaction_rate_visual * 2.6) + float(index)) * 0.035
    if _mission != null and _mission.mission_id == &"monsoon_city":
        for index in range(_monsoon_rain_drops.size()):
            var drop := _monsoon_rain_drops[index]
            if not is_instance_valid(drop):
                continue
            drop.position.y -= delta * _monsoon_rain_speed * (1.2 + float(index % 4) * 0.18)
            if drop.position.y < 0.25:
                drop.position.y = 2.25 + float(index % 5) * 0.15


func _update_monsoon_city(result: Dictionary) -> void:
    if not is_instance_valid(_monsoon_water_surface):
        return
    var metrics: Dictionary = result.get("metrics", {})
    var parameters: Dictionary = result.get("parameters", {})
    var green_fraction := clampf(float(parameters.get("green_infrastructure_pct", 0.0)) / 50.0, 0.0, 1.0)
    var green_plot_count := roundi(green_fraction * float(_monsoon_green_tiles.size()))
    for index in range(_monsoon_green_tiles.size()):
        var tile := _monsoon_green_tiles[index]
        tile.visible = index < green_plot_count
        var planting := tile.get_meta("planting_node") as MeshInstance3D
        if is_instance_valid(planting):
            planting.visible = tile.visible
    var runoff := maxf(float(metrics.get("generated_runoff_m3", 0.0)), 0.0)
    var overflow := maxf(float(metrics.get("overflow_volume_m3", 0.0)), 0.0)
    var rainfall := maxf(float(metrics.get("rainfall_volume_m3", 1.0)), 1.0)
    var flood_fraction := clampf(overflow / rainfall, 0.0, 0.72)
    _monsoon_water_surface.visible = overflow > 1.0
    _monsoon_water_surface.scale = Vector3(0.48 + flood_fraction * 0.72, 1.0, 0.48 + flood_fraction * 0.72)
    _monsoon_water_surface.position.y = 0.27 + flood_fraction * 0.035
    _monsoon_rain_speed = 0.8 + clampf(float(metrics.get("rainfall_volume_m3", 0.0)) / 2400.0, 0.0, 1.0) * 1.8
    if is_instance_valid(_monsoon_storage_fill):
        var fill_fraction := clampf(float(metrics.get("detention_fill_fraction", 0.0)), 0.0, 1.0)
        _monsoon_storage_fill.visible = fill_fraction > 0.01
        _monsoon_storage_fill.scale.y = maxf(fill_fraction, 0.025)
        _monsoon_storage_fill.position.y = 0.19 + 0.24 * maxf(fill_fraction, 0.025)
    if is_instance_valid(_monsoon_status_label):
        _monsoon_status_label.text = str(metrics.get("model_status", "MODEL RUN COMPLETE")) + "  /  " + String.num(overflow, 0) + " m³ MODELLED OVERFLOW"
        _monsoon_status_label.modulate = Color("#F0CD8A") if overflow > 0.0 else Color("#8DE0CD")


func _update_beam_deflection(deflection_mm: float) -> void:
    if _beam_segments.is_empty():
        return
    var amplitude := clampf(maxf(deflection_mm, 0.0) * 8.0, 0.0, 0.62)
    var count := _beam_segments.size()
    for index in range(count):
        var x_fraction := (float(index) + 0.5) / float(count)
        var curve := sin(PI * x_fraction) * amplitude
        _beam_segments[index].position.y = 1.35 - curve


func _update_diffusion_field(series: Array) -> void:
    if _diffusion_particles.is_empty() or series.is_empty():
        return
    var points: Array = series[0].get("points", [])
    if points.size() < 2:
        return

    # Convert the calculated concentration profile into a deterministic
    # spatial sample. This is a visual field, not particle dynamics.
    var cumulative: Array[float] = []
    var total := 0.0
    for point: Dictionary in points:
        total += maxf(float(point.get("y", 0.0)), 0.0)
        cumulative.append(total)
    if total <= 0.0:
        return

    for index in range(_diffusion_particles.size()):
        var target := (float(index) + 0.5) / float(_diffusion_particles.size()) * total
        var sample_index := 0
        while sample_index < cumulative.size() - 1 and cumulative[sample_index] < target:
            sample_index += 1
        var base_x := -1.05 + float(sample_index) / float(points.size() - 1) * 2.10
        var jitter_y := sin(float(index) * 12.9898) * 0.24
        var jitter_z := cos(float(index) * 7.233) * 0.42
        var particle := _diffusion_particles[index]
        particle.position = Vector3(
            clampf(base_x + sin(float(index) * 2.43) * 0.025, -1.04, 1.04),
            1.25 + jitter_y,
            -0.08 + jitter_z
        )
        particle.visible = true


func _build_cameras(external_camera: Camera3D = null) -> void:
    var lab_environment := _get_cinematic_environment()
    if external_camera != null:
        # Desktop and OpenXR both render from the user's actual body position.
        # The orbit camera is intentionally not created for first-person gameplay.
        _desktop_camera = null
        external_camera.environment = lab_environment
        if not _xr_enabled:
            external_camera.fov = 86.0
            external_camera.current = true
        else:
            external_camera.current = false
        return
    _desktop_camera = DesktopCameraScript.new() as RigorDesktopOrbitCamera
    _desktop_camera.name = "DesktopOrbitCamera"
    _desktop_camera.current = not _xr_enabled
    _desktop_camera.environment = lab_environment
    add_child(_desktop_camera)
    _desktop_camera.fov = 52.0
    _desktop_camera.focus_on(Vector3(0.0, 1.35, 0.0))


func _get_cinematic_environment() -> Environment:
    if _cinematic_environment != null:
        return _cinematic_environment
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    var afterhours_chemistry := _mission != null and _mission.mission_id == &"reaction_landscape"
    environment.background_color = Color("#DCEAF1") if afterhours_chemistry else Color("#1A2528")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#D5E4E9") if afterhours_chemistry else Color("#AEB8AC")
    environment.ambient_light_energy = 0.58 if afterhours_chemistry else 0.46
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.adjustment_enabled = true
    environment.adjustment_brightness = 1.02 if afterhours_chemistry else 1.04
    environment.adjustment_contrast = 1.04
    environment.adjustment_saturation = 1.03 if afterhours_chemistry else 0.94
    environment.glow_enabled = true
    environment.glow_intensity = 0.045 if afterhours_chemistry else 0.12
    environment.fog_enabled = not afterhours_chemistry
    environment.fog_light_color = Color("#354447")
    environment.fog_density = 0.0035
    if str(RenderingServer.get_current_rendering_method()) == "forward_plus":
        environment.ssao_enabled = true
        environment.ssao_radius = 1.1
        environment.ssao_intensity = 1.1
        environment.ssao_power = 1.18
        environment.ssil_enabled = true
        environment.ssil_radius = 2.2
        environment.ssil_intensity = 0.30
    _cinematic_environment = environment
    return _cinematic_environment

func _add_box(mesh_size: Vector3, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = mesh_size
    instance.mesh = mesh
    instance.material_override = _material(color, 0.74)
    instance.position = position
    _apparatus_root.add_child(instance)


func _add_sphere(radius: float, position: Vector3, color: Color, emission_energy: float = 0.0) -> void:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    instance.mesh = mesh
    instance.material_override = _material(color, 0.3, emission_energy)
    instance.position = position
    _apparatus_root.add_child(instance)


func _add_segment(start: Vector3, finish: Vector3, thickness: float, color: Color) -> void:
    var direction := finish - start
    if direction.length_squared() <= 0.000001:
        return
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(thickness, thickness, direction.length())
    instance.mesh = mesh
    instance.material_override = _material(color, 0.5, 0.08)
    instance.position = (start + finish) * 0.5
    _apparatus_root.add_child(instance)
    instance.look_at(finish, Vector3.FORWARD)


func _material(color: Color, roughness: float, emission_energy: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    material.metallic = clampf((0.62 - roughness) * 0.22, 0.0, 0.14)
    material.uv1_triplanar = true
    material.uv1_triplanar_sharpness = 3.0
    material.uv1_scale = Vector3(1.55, 1.55, 1.55)

    if _surface_albedo_texture == null:
        var albedo_noise := FastNoiseLite.new()
        albedo_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
        albedo_noise.frequency = 0.19
        albedo_noise.fractal_octaves = 3
        albedo_noise.fractal_lacunarity = 2.0
        var albedo_ramp := Gradient.new()
        albedo_ramp.set_color(0, Color("#B8B6AD"))
        albedo_ramp.set_color(1, Color("#D7D4CB"))
        var albedo_texture := NoiseTexture2D.new()
        albedo_texture.width = 256
        albedo_texture.height = 256
        albedo_texture.noise = albedo_noise
        albedo_texture.color_ramp = albedo_ramp
        albedo_texture.generate_mipmaps = true
        _surface_albedo_texture = albedo_texture

    if _surface_normal_texture == null:
        var noise := FastNoiseLite.new()
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
        noise.frequency = 0.26
        noise.fractal_octaves = 3
        noise.fractal_lacunarity = 2.1
        var normal_texture := NoiseTexture2D.new()
        normal_texture.width = 256
        normal_texture.height = 256
        normal_texture.noise = noise
        normal_texture.as_normal_map = true
        normal_texture.bump_strength = 0.24
        normal_texture.generate_mipmaps = true
        _surface_normal_texture = normal_texture

    material.albedo_texture = _surface_albedo_texture
    material.normal_enabled = true
    material.normal_texture = _surface_normal_texture
    material.normal_scale = 0.020
    material.clearcoat_enabled = true
    material.clearcoat = 0.035
    material.clearcoat_roughness = 0.74
    if emission_energy > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission_energy
    return material

func _update_signage() -> void:
    var sign := get_node_or_null("LabSignage") as Label3D
    if sign != null and _mission != null:
        sign.text = _mission.title.to_upper()


func _on_back_requested() -> void:
    exit_requested.emit()


func _on_prediction_locked(mission_id: StringName, prediction: Dictionary) -> void:
    _prediction = prediction.duplicate(true)


func _on_prediction_cleared() -> void:
    _prediction.clear()
    _set_reaction_prediction_pad_locked(false)


func _on_run_requested(mission_id: StringName, parameters: Dictionary) -> void:
    if mission_id == &"reaction_landscape" and _prediction.is_empty():
        _hud.show_notice("PREDICT FIRST  /  CHOOSE A BENCH SWITCH BEFORE RUNNING")
        return
    if _science_adapter == null:
        _hud.show_notice("SCIENCE ENGINE FAILED TO INITIALISE.")
        return
    var result := _science_adapter.run_experiment(mission_id, parameters, {})
    if str(result.get("status", "")) != "ok":
        _hud.show_notice("MODEL REJECTED  /  " + str(result.get("summary", "Model error.")))
        return
    if mission_id == &"earthquake_catalog" and is_instance_valid(_earthquake_globe):
        EvidenceApparatusScript.update_earthquake_markers(_earthquake_globe, result.get("visualization_events", []))
    elif mission_id == &"openflume_piv":
        EvidenceApparatusScript.draw_openflume_profile(_apparatus_root, int(round(float(parameters.get("gate_condition_code", 22.0)))))
    result["parameters"] = parameters.duplicate(true)
    _last_result = result.duplicate(true)
    _hud.show_result(result)
    _apply_apparatus_response(parameters, result)
    if mission_id == &"exoplanet_population":
        EvidenceApparatusScript.build_exoplanet_atlas(_apparatus_root, result.get("visualization_planets", []))
    elif mission_id == &"battery_ocv":
        EvidenceApparatusScript.build_battery_array(_apparatus_root, int(result.get("visualization_battery_index", 1)))


func run_current_experiment() -> void:
    if _mission == null:
        return
    _on_run_requested(_mission.mission_id, _game_parameters.duplicate(true))


func _on_export_protocol_requested(mission_id: StringName, parameters: Dictionary) -> void:
    var protocol := CapsuleManagerScript.build_blind_protocol(mission_id, parameters)
    var directory := "user://capsules"
    var absolute_directory := ProjectSettings.globalize_path(directory)
    var error := DirAccess.make_dir_recursive_absolute(absolute_directory)
    if error != OK and error != ERR_ALREADY_EXISTS:
        _hud.show_notice("CAPSULE EXPORT FAILED  /  " + error_string(error))
        return
    var timestamp := Time.get_datetime_string_from_system(false).replace(":", "-")
    var path := directory.path_join(String(mission_id) + "_" + timestamp + ".json")
    var saved := CapsuleManagerScript.save_protocol(path, protocol)
    if bool(saved.get("ok", false)):
        _hud.show_notice("BLIND PROTOCOL EXPORTED  /  " + path)
    else:
        _hud.show_notice("CAPSULE EXPORT FAILED  /  " + str(saved.get("message", "Unknown error.")))


func _on_export_evidence_passport_requested() -> void:
    if _mission == null or _last_result.is_empty() or str(_last_result.get("status", "")) != "ok":
        _hud.show_notice("RUN A VALID INVESTIGATION BEFORE EXPORTING ITS EVIDENCE PASSPORT.")
        return
    var directory := "user://evidence_passports"
    var absolute_directory := ProjectSettings.globalize_path(directory)
    var make_dir_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
    if make_dir_error != OK and make_dir_error != ERR_ALREADY_EXISTS:
        _hud.show_notice("PASSPORT EXPORT FAILED  /  " + error_string(make_dir_error))
        return

    var created_at := Time.get_datetime_string_from_system(true)
    var safe_timestamp := created_at.replace(":", "-").replace("+", "_")
    var base_path := directory.path_join(String(_mission.mission_id) + "_" + safe_timestamp)
    var metrics: Dictionary = _last_result.get("metrics", {})
    var assumptions: Array = _last_result.get("assumptions", [])
    var passport := {
        "schema": "rigor-xr.evidence-passport",
        "schema_version": "1.0.0",
        "created_at": created_at,
        "mission": {
            "id": String(_mission.mission_id),
            "title": _mission.title,
            "discipline": _mission.discipline,
            "learning_outcome": _mission.learning_outcome
        },
        "prediction": _prediction.duplicate(true),
        "conditions": _last_result.get("parameters", _default_mission_parameters()).duplicate(true),
        "result": {
            "status": _last_result.get("status", ""),
            "summary": _last_result.get("summary", ""),
            "metrics": metrics.duplicate(true),
            "assumptions": assumptions.duplicate(true),
            "evidence_source": _last_result.get("evidence_source", ""),
            "model_version": _last_result.get("model_version", "")
        }
    }

    var json_path := base_path + ".json"
    var json_file := FileAccess.open(json_path, FileAccess.WRITE)
    if json_file == null:
        _hud.show_notice("PASSPORT EXPORT FAILED  /  " + error_string(FileAccess.get_open_error()))
        return
    json_file.store_string(JSON.stringify(passport, "\t") + "\n")
    json_file.close()
    if not FileAccess.file_exists(json_path):
        _hud.show_notice("PASSPORT EXPORT FAILED  /  JSON FILE WAS NOT CREATED.")
        return

    var report := PackedStringArray()
    report.append("# RIGOR XR — Evidence Passport")
    report.append("")
    report.append("Created: " + created_at)
    report.append("Mission: " + _mission.title + " (" + String(_mission.mission_id) + ")")
    report.append("Discipline: " + _mission.discipline)
    report.append("")
    report.append("## Prediction")
    report.append(str(_prediction.get("statement", "No prediction recorded.")))
    report.append("")
    report.append("## Conditions")
    for key: Variant in passport.conditions:
        report.append("- " + str(key).replace("_", " ") + ": " + str(passport.conditions[key]))
    report.append("")
    report.append("## Result")
    report.append(str(passport.result.summary))
    report.append("")
    report.append("## Reported metrics")
    for key: Variant in metrics:
        var value: Variant = metrics[key]
        if not (value is Array or value is Dictionary):
            report.append("- " + str(key).replace("_", " ") + ": " + str(value))
    report.append("")
    report.append("## Evidence source")
    report.append(str(passport.result.evidence_source))
    report.append("")
    report.append("## Model version")
    report.append(str(passport.result.model_version))
    report.append("")
    report.append("## Assumptions and limits")
    for assumption: Variant in assumptions:
        report.append("- " + str(assumption))

    var text_path := base_path + ".txt"
    var text_file := FileAccess.open(text_path, FileAccess.WRITE)
    if text_file != null:
        text_file.store_string("\n".join(report) + "\n")
        text_file.close()
        _hud.show_notice("EVIDENCE PASSPORT SAVED  /  JSON + TEXT  /  " + json_path)
    else:
        _hud.show_notice("EVIDENCE PASSPORT SAVED AS JSON  /  TEXT SIDECAR FAILED  /  " + json_path)


func _on_import_protocol_requested() -> void:
    _file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    _file_dialog.title = "Import a RIGOR blind protocol"
    _file_dialog.popup_centered_ratio(0.72)


func _on_protocol_file_selected(path: String) -> void:
    if _mission == null:
        _hud.show_notice("CAPSULE IMPORT FAILED  /  NO MISSION IS OPEN.")
        return
    var loaded := CapsuleManagerScript.load_protocol(path)
    if not bool(loaded.get("ok", false)):
        _hud.show_notice("CAPSULE IMPORT FAILED  /  " + str(loaded.get("message", "Invalid file.")))
        return
    var protocol: Dictionary = loaded.protocol
    if StringName(str(protocol.get("mission_id", ""))) != _mission.mission_id:
        _hud.show_notice("OPEN THE " + String(protocol.mission_id).to_upper() + " MISSION BEFORE IMPORTING THIS PROTOCOL.")
        return
    _hud.apply_blind_protocol(protocol)


func _exit_tree() -> void:
    _science_adapter = null
