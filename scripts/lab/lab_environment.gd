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

var _mission: RigorMissionDefinition
var _hud: RigorExperimentHUD
var _hud_layer: CanvasLayer
var _xr_ui_viewport: SubViewport
var _desktop_camera: RigorDesktopOrbitCamera
var _science_adapter: RigorScienceAdapter
var _prediction: Dictionary = {}
var _file_dialog: FileDialog
var _earthquake_globe: MeshInstance3D
var _external_camera: Camera3D
var _xr_enabled := false
var _apparatus_root: Node3D
var _room_shell: Node3D
var _station_areas: Array[Area3D] = []
var _pendulum_rig: Node3D
var _pendulum_period := 2.0
var _pendulum_amplitude := 0.35
var _visual_elapsed := 0.0
var _reaction_light: OmniLight3D
var _beam_segments: Array[MeshInstance3D] = []
var _diffusion_columns: Array[MeshInstance3D] = []
var _last_result: Dictionary = {}
var _monsoon_water_surface: MeshInstance3D
var _monsoon_storage_fill: MeshInstance3D
var _monsoon_status_label: Label3D
var _monsoon_rain_drops: Array[MeshInstance3D] = []
var _monsoon_green_tiles: Array[MeshInstance3D] = []
var _monsoon_rain_speed := 1.0
var _surface_normal_texture: NoiseTexture2D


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
    if _mission.mission_id == &"monsoon_city" and is_instance_valid(_desktop_camera):
        _desktop_camera.set_overview(to_global(Vector3(0.0, 0.78, -0.05)), 8.1, 0.72, 0.18)
    if is_instance_valid(_hud):
        _hud.configure(_mission)
    if _file_dialog == null:
        _build_file_dialog()
    _build_mission_apparatus()
    _build_interactive_stations()
    set_xr_mode(xr_enabled, _xr_ui_viewport)
    _update_signage()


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
    return "INTERACT WITH LAB STATION"


func set_interaction_prompt(message: String) -> void:
    if is_instance_valid(_hud):
        _hud.show_notice(message if not message.is_empty() else "LAB READY  /  EXPLORE THE APPARATUS AND STATIONS")


func interact_with(target: Object) -> void:
    if not (target is Node) or _mission == null:
        return
    var station := target as Node
    var action := str(station.get_meta("rigor_station_action", ""))
    match action:
        "instrument":
            _hud.show_station_sheet("Instrument console", "This station controls the active scientific instrument.\n\n1. Choose a condition from the scenario deck or adjust the parameter controls.\n2. Inspect the apparatus and source label.\n3. Write a falsifiable prediction and lock it.\n4. Run the experiment. The physical visualisation responds to the returned scientific result.\n\nA model curve is not presented as a measured experiment.")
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
            _hud.show_station_sheet("Replication vault", "RIGOR uses blind protocol capsules.\n\nEXPORT: saves the mission ID and parameter values, but deliberately excludes your prediction and result.\n\nIMPORT: loads those conditions into another copy of the lab. The receiving learner must make and lock an independent prediction before running.\n\nUse the Export blind protocol and Import blind protocol actions at the bottom of the experiment workspace.")
        "calibration":
            var scenario_text := "SCENARIO / CALIBRATION BAY\n\nChoose a named source-bounded scenario from the Scenario Deck. The deck is a quick way to set a different experimental condition; it is not a source of observations.\n\nChanging conditions clears the previous prediction and requires a new lock."
            _hud.show_station_sheet("Calibration bay", scenario_text)
        _:
            _hud.show_station_sheet("Laboratory station", station.name)


func _build_interactive_stations() -> void:
    _station_areas.clear()
    _create_station("Instrument console", "instrument", "E  /  OPERATE INSTRUMENT CONSOLE", Vector3(-3.15, 0.88, 2.45), Color("#63D6E4"))
    _create_station("Evidence archive", "evidence", "E  /  INSPECT SOURCE EVIDENCE", Vector3(3.15, 0.88, -2.35), Color("#D2AA70"))
    _create_station("Replication vault", "replication", "E  /  OPEN BLIND REPLICATION", Vector3(3.15, 0.88, 2.45), Color("#A997E5"))
    _create_station("Calibration bay", "calibration", "E  /  OPEN SCENARIO DECK", Vector3(-3.15, 0.88, -2.35), Color("#79C69F"))


func _create_station(station_name: String, action: String, prompt: String, position: Vector3, accent: Color) -> void:
    var pedestal := MeshInstance3D.new()
    pedestal.name = station_name.replace(" ", "") + "Pedestal"
    var pedestal_mesh := BoxMesh.new()
    pedestal_mesh.size = Vector3(0.86, 0.96, 0.66)
    pedestal.mesh = pedestal_mesh
    pedestal.material_override = _material(Color("#243B50"), 0.38)
    pedestal.position = position
    _room_shell.add_child(pedestal)

    var screen := MeshInstance3D.new()
    var screen_mesh := BoxMesh.new()
    screen_mesh.size = Vector3(0.68, 0.36, 0.035)
    screen.mesh = screen_mesh
    screen.material_override = _material(Color("#081724"), 0.24, 0.65)
    screen.position = position + Vector3(0.0, 0.17, -0.09)
    _room_shell.add_child(screen)

    var strip := MeshInstance3D.new()
    var strip_mesh := BoxMesh.new()
    strip_mesh.size = Vector3(0.68, 0.035, 0.045)
    strip.mesh = strip_mesh
    strip.material_override = _material(accent, 0.24, 1.0)
    strip.position = position + Vector3(0.0, -0.43, -0.35)
    _room_shell.add_child(strip)

    var label := Label3D.new()
    label.text = station_name.to_upper()
    label.font_size = 17
    label.pixel_size = 0.0045
    label.modulate = accent
    label.position = position + Vector3(0.0, 0.68, -0.05)
    _room_shell.add_child(label)

    var area := Area3D.new()
    area.name = "Station_" + station_name.replace(" ", "")
    area.position = position + Vector3(0.0, 0.0, -0.43)
    area.collision_layer = 2
    area.collision_mask = 0
    area.add_to_group("rigor_interactable")
    area.set_meta("rigor_station_action", action)
    area.set_meta("rigor_prompt", prompt)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(1.15, 1.2, 1.0)
    collision.shape = shape
    area.add_child(collision)
    add_child(area)
    _station_areas.append(area)


func _build_file_dialog() -> void:
    _file_dialog = FileDialog.new()
    _file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    _file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    _file_dialog.add_filter("*.json", "RIGOR blind protocol")
    _file_dialog.file_selected.connect(_on_protocol_file_selected)
    _hud.add_child(_file_dialog)


func _build_lab() -> void:
    _room_shell = Node3D.new()
    _room_shell.name = "LabRoomSetDressing"
    add_child(_room_shell)
    _apparatus_root = Node3D.new()
    _apparatus_root.name = "ExperimentApparatus"
    add_child(_apparatus_root)

    var floor_body := StaticBody3D.new()
    floor_body.name = "WalkableLabFloor"
    floor_body.position = Vector3(0.0, -0.08, 0.0)
    floor_body.collision_layer = 1
    floor_body.collision_mask = 1
    floor_body.add_to_group("rigor_teleportable")
    var floor := MeshInstance3D.new()
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(8.1, 0.06, 8.1)
    floor.mesh = floor_mesh
    floor.material_override = _material(Color("#132437"), 0.92)
    floor_body.add_child(floor)
    var floor_collision := CollisionShape3D.new()
    floor_collision.name = "FloorCollision"
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(8.1, 0.06, 8.1)
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    _room_shell.add_child(floor_body)

    _add_shell_box(Vector3(0.18, 3.2, 8.1), Vector3(-4.0, 1.55, 0.0), Color("#1C2F43"))
    _add_shell_box(Vector3(0.18, 3.2, 8.1), Vector3(4.0, 1.55, 0.0), Color("#1C2F43"))
    _add_shell_box(Vector3(8.1, 3.2, 0.18), Vector3(0.0, 1.55, -4.0), Color("#1C2F43"))
    _add_shell_box(Vector3(2.35, 3.2, 0.18), Vector3(-2.88, 1.55, 4.0), Color("#1C2F43"))
    _add_shell_box(Vector3(2.35, 3.2, 0.18), Vector3(2.88, 1.55, 4.0), Color("#1C2F43"))
    _add_shell_box(Vector3(3.6, 0.36, 0.18), Vector3(0.0, 3.12, 4.0), Color("#1C2F43"))

    for edge in [-3.92, 3.92]:
        var line_x := MeshInstance3D.new()
        var mesh_x := BoxMesh.new()
        mesh_x.size = Vector3(0.035, 0.014, 8.0)
        line_x.mesh = mesh_x
        line_x.material_override = _material(Color("#35546B"), 0.6, 0.08)
        line_x.position = Vector3(edge, -0.025, 0.0)
        _room_shell.add_child(line_x)
        var line_z := MeshInstance3D.new()
        var mesh_z := BoxMesh.new()
        mesh_z.size = Vector3(8.0, 0.014, 0.035)
        line_z.mesh = mesh_z
        line_z.material_override = _material(Color("#35546B"), 0.6, 0.08)
        line_z.position = Vector3(0.0, -0.025, edge)
        _room_shell.add_child(line_z)

    _add_shell_box(Vector3(2.55, 0.13, 0.88), Vector3(-3.0, 0.88, -2.8), Color("#263E53"))
    _add_shell_box(Vector3(0.12, 0.82, 0.12), Vector3(-4.05, 0.40, -2.8), Color("#405A70"))
    _add_shell_box(Vector3(0.12, 0.82, 0.12), Vector3(-1.95, 0.40, -2.8), Color("#405A70"))
    _add_shell_box(Vector3(2.55, 0.13, 0.88), Vector3(3.0, 0.88, -2.8), Color("#263E53"))
    _add_shell_box(Vector3(0.12, 0.82, 0.12), Vector3(1.95, 0.40, -2.8), Color("#405A70"))
    _add_shell_box(Vector3(0.12, 0.82, 0.12), Vector3(4.05, 0.40, -2.8), Color("#405A70"))

    _add_shell_box(Vector3(1.0, 1.28, 0.7), Vector3(-3.5, 0.68, 0.15), Color("#21384C"))
    _add_shell_box(Vector3(1.0, 0.1, 0.74), Vector3(-3.5, 1.36, 0.15), Color("#40596C"))
    _add_shell_box(Vector3(1.0, 1.28, 0.7), Vector3(3.5, 0.68, 0.15), Color("#21384C"))
    _add_shell_box(Vector3(1.0, 0.1, 0.74), Vector3(3.5, 1.36, 0.15), Color("#40596C"))

    var overhead := MeshInstance3D.new()
    var overhead_mesh := BoxMesh.new()
    overhead_mesh.size = Vector3(7.5, 0.12, 0.15)
    overhead.mesh = overhead_mesh
    overhead.material_override = _material(Color("#2B465C"), 0.35)
    overhead.position = Vector3(0.0, 3.2, -3.45)
    _room_shell.add_child(overhead)
    var light_panel := MeshInstance3D.new()
    var light_mesh := BoxMesh.new()
    light_mesh.size = Vector3(2.8, 0.035, 0.12)
    light_panel.mesh = light_mesh
    light_panel.material_override = _material(Color("#B9EBF0"), 0.18, 1.0)
    light_panel.position = Vector3(0.0, 3.12, -3.35)
    _room_shell.add_child(light_panel)

    var accent_light := OmniLight3D.new()
    accent_light.name = "LearningWorldLighting"
    accent_light.position = Vector3(0.0, 2.85, -0.15)
    accent_light.light_color = Color("#66D9E8")
    accent_light.light_energy = 0.78
    accent_light.omni_range = 6.5
    accent_light.shadow_enabled = true
    accent_light.shadow_blur = 1.0
    add_child(accent_light)

    var sign := Label3D.new()
    sign.name = "LabSignage"
    sign.text = "RIGOR  /  LEARNING WORLD"
    sign.font_size = 28
    sign.pixel_size = 0.006
    sign.modulate = Color("#D4E8F2")
    sign.position = Vector3(0.0, 2.75, -3.88)
    add_child(sign)
    var note := Label3D.new()
    note.name = "SchematicNote"
    note.text = "EXPLORE  /  EXPERIMENT  /  SHOW WHAT YOU KNOW"
    note.font_size = 11
    note.pixel_size = 0.005
    note.modulate = Color("#8FA8BD")
    note.position = Vector3(0.0, 2.48, -3.88)
    add_child(note)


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
            if is_instance_valid(_room_shell):
                _room_shell.visible = false
            _build_monsoon_city_apparatus()


func _build_monsoon_city_apparatus() -> void:
    # A hand-built schematic city block gives the model a spatial home without
    # suggesting that its geometry comes from a surveyed neighbourhood.
    _add_box(Vector3(6.48, 0.22, 4.50), Vector3(0.0, -0.10, -0.05), Color("#172D38"))
    _add_box(Vector3(6.32, 0.12, 4.34), Vector3(0.0, 0.05, -0.05), Color("#314A4B"))
    _add_box(Vector3(6.2, 0.16, 4.25), Vector3(0.0, 0.14, -0.05), Color("#314A4B"))
    _add_box(Vector3(6.24, 0.07, 0.07), Vector3(0.0, 0.25, -2.18), Color("#5D9F8A"))
    _add_box(Vector3(6.24, 0.07, 0.07), Vector3(0.0, 0.25, 2.08), Color("#5D9F8A"))
    _add_box(Vector3(0.07, 0.07, 4.20), Vector3(-3.08, 0.25, -0.05), Color("#5D9F8A"))
    _add_box(Vector3(0.07, 0.07, 4.20), Vector3(3.08, 0.25, -0.05), Color("#5D9F8A"))
    _add_box(Vector3(6.15, 0.055, 0.58), Vector3(0.0, 0.19, 0.0), Color("#293D4A"))
    _add_box(Vector3(0.58, 0.055, 4.1), Vector3(0.0, 0.20, -0.05), Color("#293D4A"))
    _add_box(Vector3(0.07, 0.025, 4.0), Vector3(-0.37, 0.23, -0.05), Color("#B6A987"))
    _add_box(Vector3(0.07, 0.025, 4.0), Vector3(0.37, 0.23, -0.05), Color("#B6A987"))
    _add_box(Vector3(6.0, 0.025, 0.045), Vector3(0.0, 0.23, 0.0), Color("#B6A987"))

    var block_positions := [
        Vector3(-1.95, 0.0, -1.25), Vector3(0.0, 0.0, -1.25), Vector3(1.95, 0.0, -1.25),
        Vector3(-1.95, 0.0, 1.20), Vector3(0.0, 0.0, 1.20), Vector3(1.95, 0.0, 1.20)
    ]
    var building_heights := [0.62, 0.94, 0.72, 0.82, 0.58, 1.08]
    var building_colours := [Color("#8C9AA1"), Color("#718B96"), Color("#B08D70"), Color("#667D8B"), Color("#A0A28B"), Color("#7A91A0")]
    for index in range(block_positions.size()):
        var centre: Vector3 = block_positions[index]
        var height := float(building_heights[index])
        var size := Vector3(1.12, height, 0.78)
        _add_box(size, centre + Vector3(0.0, 0.25 + height * 0.5, 0.0), building_colours[index])
        _add_box(Vector3(1.16, 0.055, 0.82), centre + Vector3(0.0, 0.28 + height, 0.0), Color("#4A6B5B"))
        _add_box(Vector3(0.78, 0.035, 0.055), centre + Vector3(0.0, 0.47, 0.405), Color("#D0D9D8"))
        _add_box(Vector3(0.055, 0.31, 0.035), centre + Vector3(-0.36, 0.47, 0.41), Color("#D0D9D8"))
        # Glazed windows, lintels and doors make each building readable at
        # learner scale instead of leaving the city as untextured primitives.
        var floor_count := maxi(1, floori(height / 0.25))
        for floor_index in range(floor_count):
            var window_y := 0.48 + float(floor_index) * 0.23
            for window_index in range(2):
                var window_x := -0.27 + float(window_index) * 0.54
                _add_box(Vector3(0.19, 0.135, 0.028), centre + Vector3(window_x, window_y, 0.416), Color("#86B4C1"))
                _add_box(Vector3(0.22, 0.018, 0.035), centre + Vector3(window_x, window_y + 0.078, 0.428), Color("#D8E3E1"))
        _add_box(Vector3(0.20, 0.29, 0.035), centre + Vector3(0.40, 0.395, 0.416), Color("#354B5A"))
        _add_box(Vector3(0.28, 0.045, 0.22), centre + Vector3(-0.30, 0.31 + height, -0.16), Color("#596B76"))
        if index % 2 == 0:
            _add_box(Vector3(0.38, 0.035, 0.28), centre + Vector3(0.28, 0.31 + height, -0.12), Color("#263E49"))


    # Pedestrian crossings and linear drainage grates make the block legible.
    for stripe in range(6):
        var stripe_x := -0.25 + float(stripe) * 0.10
        _add_box(Vector3(0.055, 0.018, 0.34), Vector3(stripe_x, 0.258, 0.0), Color("#D4D2C7"))
    for drain_x in [-2.55, -1.45, 1.45, 2.55]:
        _add_box(Vector3(0.30, 0.022, 0.07), Vector3(drain_x, 0.265, 0.34), Color("#263D46"))
        for bar_index in range(4):
            _add_box(Vector3(0.018, 0.024, 0.065), Vector3(drain_x - 0.11 + float(bar_index) * 0.07, 0.278, 0.34), Color("#94A6AA"))

    # Small green courtyards and tree canopies make land-cover interventions visible.
    for tree_position in [Vector3(-2.7, 0.35, 0.35), Vector3(2.72, 0.35, -0.25), Vector3(-0.92, 0.35, 1.78), Vector3(0.92, 0.35, -1.86)]:
        _add_box(Vector3(0.24, 0.62, 0.24), tree_position + Vector3(0.0, 0.28, 0.0), Color("#6D6857"))
        _add_sphere(0.30, tree_position + Vector3(0.0, 0.82, 0.0), Color("#5C9B78"), 0.05)

    _add_box(Vector3(0.62, 0.06, 0.9), Vector3(-2.75, 0.27, -1.35), Color("#5A9E7F"))
    _add_box(Vector3(0.62, 0.06, 0.9), Vector3(2.75, 0.27, 1.30), Color("#5A9E7F"))
    _add_box(Vector3(0.88, 0.12, 0.42), Vector3(-2.0, 0.28, 1.95), Color("#377F82"))
    _add_box(Vector3(0.88, 0.12, 0.42), Vector3(2.0, 0.28, -2.00), Color("#377F82"))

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
    title.text = "CITY UNDER RAIN  /  BUILD A FLOOD-READY BLOCK"
    title.font_size = 20
    title.pixel_size = 0.0042
    title.modulate = Color("#8DE0CD")
    title.position = Vector3(0.0, 2.62, -0.18)
    _apparatus_root.add_child(title)
    var subtitle := Label3D.new()
    subtitle.text = "HOMES  ·  GREEN STREETS  ·  RAIN GARDENS  ·  WATER STORAGE"
    subtitle.font_size = 11
    subtitle.pixel_size = 0.004
    subtitle.modulate = Color("#BED0D8")
    subtitle.position = Vector3(0.0, 2.39, -0.18)
    _apparatus_root.add_child(subtitle)
    var controls_hint := Label3D.new()
    controls_hint.text = "LOOK AROUND  /  CHANGE THE CONDITIONS  /  TRY AGAIN"
    controls_hint.font_size = 10
    controls_hint.pixel_size = 0.0038
    controls_hint.modulate = Color("#AFC7D1")
    controls_hint.position = Vector3(0.0, 2.18, -0.18)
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


func _default_mission_parameters() -> Dictionary:
    var defaults: Dictionary = {}
    if _mission == null:
        return defaults
    for parameter: Dictionary in _mission.parameters:
        defaults[str(parameter.get("id", ""))] = float(parameter.get("default", 0.0))
    return defaults




func _build_pendulum_apparatus() -> void:
    var frame_color := Color("#50677F")
    _add_box(Vector3(1.9, 0.1, 0.12), Vector3(0.0, 2.38, -0.1), frame_color)
    _add_box(Vector3(0.1, 1.35, 0.12), Vector3(-0.85, 1.7, -0.1), frame_color)
    _add_box(Vector3(0.1, 1.35, 0.12), Vector3(0.85, 1.7, -0.1), frame_color)

    _pendulum_rig = Node3D.new()
    _pendulum_rig.name = "AnimatedPendulumRig"
    _pendulum_rig.position = Vector3(0.0, 2.32, -0.08)
    _apparatus_root.add_child(_pendulum_rig)

    var pivot := MeshInstance3D.new()
    var pivot_mesh := SphereMesh.new()
    pivot_mesh.radius = 0.055
    pivot_mesh.height = 0.11
    pivot.mesh = pivot_mesh
    pivot.material_override = _material(Color("#F1C47C"), 0.25, 0.5)
    _pendulum_rig.add_child(pivot)

    var rod := MeshInstance3D.new()
    var rod_mesh := BoxMesh.new()
    rod_mesh.size = Vector3(0.035, 1.0, 0.035)
    rod.mesh = rod_mesh
    rod.material_override = _material(Color("#B4C5D5"), 0.28, 0.08)
    rod.position = Vector3(0.0, -0.5, 0.0)
    _pendulum_rig.add_child(rod)

    var bob := MeshInstance3D.new()
    var bob_mesh := SphereMesh.new()
    bob_mesh.radius = 0.14
    bob_mesh.height = 0.28
    bob.mesh = bob_mesh
    bob.material_override = _material(Color("#66D9E8"), 0.25, 0.55)
    bob.position = Vector3(0.0, -1.0, 0.0)
    _pendulum_rig.add_child(bob)


func _build_beam_apparatus() -> void:
    _add_box(Vector3(2.6, 0.12, 0.28), Vector3(0.0, 1.0, -0.1), Color("#334C61"))
    _add_box(Vector3(0.22, 0.26, 0.34), Vector3(-1.2, 1.13, -0.1), Color("#D7A968"))
    _add_box(Vector3(0.22, 0.26, 0.34), Vector3(1.2, 1.13, -0.1), Color("#D7A968"))
    _beam_segments.clear()
    const SEGMENTS := 18
    for index in range(SEGMENTS):
        var segment := MeshInstance3D.new()
        segment.name = "DeflectingBeamSegment_%02d" % index
        var mesh := BoxMesh.new()
        mesh.size = Vector3(2.4 / float(SEGMENTS) + 0.012, 0.085, 0.22)
        segment.mesh = mesh
        segment.material_override = _material(Color("#80A8C5"), 0.28, 0.08)
        segment.position = Vector3(-1.2 + (float(index) + 0.5) * 2.4 / float(SEGMENTS), 1.35, -0.1)
        _apparatus_root.add_child(segment)
        _beam_segments.append(segment)
    _add_segment(Vector3(0.0, 1.85, -0.1), Vector3(0.0, 1.42, -0.1), 0.045, Color("#E5A36D"))
    _add_sphere(0.12, Vector3(0.0, 1.95, -0.1), Color("#E5A36D"), 0.24)
    var note := Label3D.new()
    note.text = "ELASTIC DEFLECTION  /  VISUAL BENDING EXAGGERATED FOR VISIBILITY"
    note.font_size = 11
    note.pixel_size = 0.004
    note.modulate = Color("#D8B47F")
    note.position = Vector3(0.0, 2.25, -0.12)
    _apparatus_root.add_child(note)





func _build_reaction_apparatus() -> void:
    var reactor_base := MeshInstance3D.new()
    var base_mesh := CylinderMesh.new()
    base_mesh.top_radius = 0.46
    base_mesh.bottom_radius = 0.52
    base_mesh.height = 0.16
    reactor_base.mesh = base_mesh
    reactor_base.material_override = _material(Color("#536D83"), 0.42, 0.12)
    reactor_base.position = Vector3(1.42, 0.94, -0.3)
    _apparatus_root.add_child(reactor_base)

    var reactor_vessel := MeshInstance3D.new()
    reactor_vessel.name = "ShockTubeReactionVessel"
    var vessel_mesh := CylinderMesh.new()
    vessel_mesh.top_radius = 0.34
    vessel_mesh.bottom_radius = 0.34
    vessel_mesh.height = 1.02
    vessel_mesh.radial_segments = 32
    reactor_vessel.mesh = vessel_mesh
    var vessel_glass := _material(Color(0.28, 0.66, 0.78, 0.16), 0.2, 0.12)
    vessel_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    vessel_glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    vessel_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    reactor_vessel.material_override = vessel_glass
    reactor_vessel.position = Vector3(1.42, 1.53, -0.3)
    _apparatus_root.add_child(reactor_vessel)

    var tube_top := MeshInstance3D.new()
    var tube_mesh := CylinderMesh.new()
    tube_mesh.top_radius = 0.16
    tube_mesh.bottom_radius = 0.16
    tube_mesh.height = 0.16
    tube_top.mesh = tube_mesh
    tube_top.material_override = _material(Color("#D1A66E"), 0.32, 0.24)
    tube_top.position = Vector3(1.42, 2.12, -0.3)
    _apparatus_root.add_child(tube_top)

    for index in range(7):
        var molecule := MeshInstance3D.new()
        molecule.name = "SchematicReactantMarker_%02d" % index
        var molecule_mesh := SphereMesh.new()
        molecule_mesh.radius = 0.055
        molecule_mesh.height = 0.11
        molecule.mesh = molecule_mesh
        var molecule_color := Color("#E7A56E") if index % 2 == 0 else Color("#67D6E4")
        molecule.material_override = _material(molecule_color, 0.3, 0.16)
        molecule.position = Vector3(1.22 + float(index % 3) * 0.18, 1.28 + float(index / 3) * 0.2, -0.3 + float(index % 2) * 0.08)
        _apparatus_root.add_child(molecule)

    var reactor_label := Label3D.new()
    reactor_label.text = "ACETALDEHYDE SHOCK TUBE  /  SCHEMATIC"
    reactor_label.font_size = 11
    reactor_label.pixel_size = 0.0045
    reactor_label.modulate = Color("#E7B985")
    reactor_label.position = Vector3(1.42, 2.42, -0.3)
    _apparatus_root.add_child(reactor_label)

    var graph_z := -0.13
    _add_segment(Vector3(-1.08, 1.12, graph_z), Vector3(1.08, 1.12, graph_z), 0.018, Color("#8295AC"))
    _add_segment(Vector3(-1.08, 1.12, graph_z), Vector3(-1.08, 2.05, graph_z), 0.018, Color("#8295AC"))
    const A := 2.8e14
    const EA := 309049.0
    const R := 8.314462618
    var min_log_rate := log(A * exp(-EA / (R * 1250.0))) / log(10.0)
    var max_log_rate := log(A * exp(-EA / (R * 1650.0))) / log(10.0)
    var previous := Vector3(-1.0, 1.12, graph_z)
    for index in range(1, 25):
        var progress := float(index) / 24.0
        var temperature := 1250.0 + progress * 400.0
        var rate := A * exp(-EA / (R * temperature))
        var log_rate := log(rate) / log(10.0)
        var normalised := (log_rate - min_log_rate) / (max_log_rate - min_log_rate)
        var point := Vector3(-1.0 + 2.0 * progress, 1.2 + normalised * 0.72, graph_z)
        _add_segment(previous, point, 0.026, Color("#66D9E8"))
        previous = point

    _reaction_light = OmniLight3D.new()
    _reaction_light.name = "ReactionHeatIndicator"
    _reaction_light.position = Vector3(0.0, 1.75, 0.0)
    _reaction_light.light_color = Color("#F2A36D")
    _reaction_light.light_energy = 0.4
    _reaction_light.omni_range = 3.6
    _apparatus_root.add_child(_reaction_light)


func _build_diffusion_apparatus() -> void:
    var chamber := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.15, 0.95, 0.58)
    chamber.mesh = mesh
    var glass := _material(Color(0.18, 0.48, 0.7, 0.12), 0.22)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    glass.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    glass.cull_mode = BaseMaterial3D.CULL_DISABLED
    chamber.material_override = glass
    chamber.position = Vector3(0.0, 1.7, -0.1)
    _apparatus_root.add_child(chamber)

    _diffusion_columns.clear()
    for index in range(41):
        var bar := MeshInstance3D.new()
        bar.name = "CalculatedConcentrationColumn_%02d" % index
        var bar_mesh := BoxMesh.new()
        bar_mesh.size = Vector3(0.036, 0.42, 0.24)
        bar.mesh = bar_mesh
        var concentration_fraction := float(index) / 40.0
        var material := _material(Color("#E7A56E").lerp(Color("#66D9E8"), concentration_fraction), 0.26, 0.06)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.albedo_color.a = 0.78
        bar.material_override = material
        bar.position = Vector3(-0.96 + float(index) * 1.92 / 40.0, 1.65, -0.1)
        _apparatus_root.add_child(bar)
        _diffusion_columns.append(bar)

    var label := Label3D.new()
    label.text = "CALCULATED FICKIAN FIELD  /  NOT PARTICLE TRACKING"
    label.font_size = 11
    label.pixel_size = 0.004
    label.modulate = Color("#94CFD7")
    label.position = Vector3(0.0, 2.32, -0.1)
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
        var normalised := clampf((log(maxf(rate, 1e-30)) / log(10.0) + 30.0) / 30.0, 0.0, 1.0)
        if is_instance_valid(_reaction_light):
            _reaction_light.light_energy = 0.25 + normalised * 1.8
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
    if _diffusion_columns.is_empty() or series.is_empty():
        return
    var points: Array = series[0].get("points", [])
    if points.size() < 2:
        return
    var max_concentration := 0.0
    for point: Dictionary in points:
        max_concentration = maxf(max_concentration, float(point.get("y", 0.0)))
    max_concentration = maxf(max_concentration, 0.000001)
    for index in range(_diffusion_columns.size()):
        var sample_index := int(round(float(index) / float(_diffusion_columns.size() - 1) * float(points.size() - 1)))
        var concentration := float(points[sample_index].get("y", 0.0))
        var normalised := clampf(concentration / max_concentration, 0.0, 1.0)
        var column := _diffusion_columns[index]
        column.scale.y = maxf(0.025, normalised)
        column.position.y = 1.2 + 0.42 * column.scale.y * 0.5


func _build_cameras(external_camera: Camera3D = null) -> void:
    if external_camera != null:
        _desktop_camera = null
        external_camera.current = not _xr_enabled
        return
    _desktop_camera = DesktopCameraScript.new() as RigorDesktopOrbitCamera
    _desktop_camera.name = "DesktopOrbitCamera"
    _desktop_camera.current = not _xr_enabled
    add_child(_desktop_camera)
    _desktop_camera.focus_on(Vector3(0.0, 1.35, 0.0))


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
    material.metallic = 0.12
    material.uv1_triplanar = true
    material.uv1_triplanar_sharpness = 3.0
    if _surface_normal_texture == null:
        var noise := FastNoiseLite.new()
        noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
        noise.frequency = 0.045
        noise.fractal_octaves = 3
        var normal_texture := NoiseTexture2D.new()
        normal_texture.width = 128
        normal_texture.height = 128
        normal_texture.noise = noise
        normal_texture.as_normal_map = true
        normal_texture.bump_strength = 1.2
        normal_texture.generate_mipmaps = true
        _surface_normal_texture = normal_texture
    material.normal_enabled = true
    material.normal_texture = _surface_normal_texture
    material.normal_scale = 0.07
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


func _on_run_requested(mission_id: StringName, parameters: Dictionary) -> void:
    if str(_prediction.get("statement", "")).strip_edges().is_empty():
        _hud.show_notice("LOCK YOUR PREDICTION BEFORE RUNNING THE EXPERIMENT.")
        return
    if _science_adapter == null:
        _hud.show_notice("SCIENCE ENGINE FAILED TO INITIALISE.")
        return
    var result := _science_adapter.run_experiment(mission_id, parameters, _prediction)
    if str(result.get("status", "")) != "ok":
        _hud.show_notice("EXPERIMENT REJECTED  /  " + str(result.get("summary", "Model error.")))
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
