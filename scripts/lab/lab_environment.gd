extends Node3D
class_name RigorLabEnvironment

signal exit_requested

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


func _ready() -> void:
    _build_lab()
    _build_cameras()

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
    _science_adapter = ScienceAdapterScript.new() as RigorScienceAdapter


func configure(mission: RigorMissionDefinition, xr_enabled: bool, xr_ui_viewport: SubViewport = null) -> void:
    _mission = mission
    _xr_ui_viewport = xr_ui_viewport
    if is_instance_valid(_hud):
        _hud.configure(_mission)
    if _file_dialog == null:
        _build_file_dialog()
    _build_mission_apparatus()
    set_xr_mode(xr_enabled, _xr_ui_viewport)
    _update_signage()


func set_xr_mode(enabled: bool, xr_ui_viewport: SubViewport = null) -> void:
    if xr_ui_viewport != null:
        _xr_ui_viewport = xr_ui_viewport
    if is_instance_valid(_desktop_camera):
        _desktop_camera.current = not enabled
    if not is_instance_valid(_hud):
        return
    _hud.set_desktop_layout(not enabled)
    if enabled and is_instance_valid(_xr_ui_viewport):
        _hud.reparent(_xr_ui_viewport)
        _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    elif is_instance_valid(_hud_layer):
        _hud.reparent(_hud_layer)
        _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_file_dialog() -> void:
    _file_dialog = FileDialog.new()
    _file_dialog.access = FileDialog.ACCESS_FILESYSTEM
    _file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
    _file_dialog.add_filter("*.json", "RIGOR blind protocol")
    _file_dialog.file_selected.connect(_on_protocol_file_selected)
    _hud.add_child(_file_dialog)


func _build_lab() -> void:
    var floor_material := _material(Color("#111D2D"), 0.95)
    var floor := MeshInstance3D.new()
    var floor_mesh := BoxMesh.new()
    floor_mesh.size = Vector3(14.0, 0.12, 14.0)
    floor.mesh = floor_mesh
    floor.material_override = floor_material
    floor.position = Vector3(0.0, -0.12, 0.0)
    add_child(floor)

    var grid_material := _material(Color("#24364B"), 0.82)
    for index in range(-6, 7):
        var x_line := MeshInstance3D.new()
        var x_mesh := BoxMesh.new()
        x_mesh.size = Vector3(0.008, 0.003, 12.0)
        x_line.mesh = x_mesh
        x_line.material_override = grid_material
        x_line.position = Vector3(float(index), -0.057, 0.0)
        add_child(x_line)
        var z_line := MeshInstance3D.new()
        var z_mesh := BoxMesh.new()
        z_mesh.size = Vector3(12.0, 0.003, 0.008)
        z_line.mesh = z_mesh
        z_line.material_override = grid_material
        z_line.position = Vector3(0.0, -0.056, float(index))
        add_child(z_line)

    _add_box(Vector3(3.8, 0.14, 1.55), Vector3(0.0, 0.78, 0.0), Color("#26394D"))
    _add_box(Vector3(0.12, 0.72, 0.12), Vector3(-1.65, 0.38, -0.62), Color("#1A293B"))
    _add_box(Vector3(0.12, 0.72, 0.12), Vector3(1.65, 0.38, -0.62), Color("#1A293B"))
    _add_box(Vector3(0.12, 0.72, 0.12), Vector3(-1.65, 0.38, 0.62), Color("#1A293B"))
    _add_box(Vector3(0.12, 0.72, 0.12), Vector3(1.65, 0.38, 0.62), Color("#1A293B"))

    var pedestal := MeshInstance3D.new()
    var pedestal_mesh := CylinderMesh.new()
    pedestal_mesh.top_radius = 0.72
    pedestal_mesh.bottom_radius = 0.78
    pedestal_mesh.height = 0.2
    pedestal.mesh = pedestal_mesh
    pedestal.material_override = _material(Color("#304A60"), 0.55)
    pedestal.position = Vector3(0.0, 0.96, -0.1)
    add_child(pedestal)

    var accent_light := OmniLight3D.new()
    accent_light.position = Vector3(0.0, 2.6, -0.1)
    accent_light.light_color = Color("#66D9E8")
    accent_light.light_energy = 0.55
    accent_light.omni_range = 4.0
    add_child(accent_light)

    var title := Label3D.new()
    title.name = "LabSignage"
    title.text = "RIGOR  /  EXPERIMENT STAGE"
    title.font_size = 32
    title.pixel_size = 0.006
    title.modulate = Color("#B9D7E9")
    title.position = Vector3(0.0, 2.75, -2.0)
    add_child(title)
    var note := Label3D.new()
    note.name = "SchematicNote"
    note.text = "SCHEMATIC VIEW  /  NOT TO SCALE"
    note.font_size = 18
    note.pixel_size = 0.005
    note.modulate = Color("#8FA8BD")
    note.position = Vector3(0.0, 2.43, -2.0)
    add_child(note)


func _build_mission_apparatus() -> void:
    if _mission == null:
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
            EvidenceApparatusScript.build_climate(self)
        &"earthquake_catalog":
            _earthquake_globe = EvidenceApparatusScript.build_earthquake(self)
        &"openflume_piv":
            var piv_defaults := _default_mission_parameters()
            EvidenceApparatusScript.build_hydraulics(self, int(round(float(piv_defaults.get("gate_condition_code", 22.0)))))
        &"exoplanet_population":
            var planet_defaults := _default_mission_parameters()
            var planet_result := _science_adapter.run_experiment(_mission.mission_id, planet_defaults)
            if str(planet_result.get("status", "")) == "ok":
                EvidenceApparatusScript.build_exoplanet_atlas(self, planet_result.get("visualization_planets", []))
        &"battery_ocv":
            var battery_defaults := _default_mission_parameters()
            var battery_result := _science_adapter.run_experiment(_mission.mission_id, battery_defaults)
            if str(battery_result.get("status", "")) == "ok":
                EvidenceApparatusScript.build_battery_array(self, int(battery_result.get("visualization_battery_index", 1)))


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
    var pivot := Vector3(0.0, 2.32, -0.08)
    var bob := Vector3(0.34, 1.35, -0.08)
    _add_segment(pivot, bob, 0.025, Color("#B4C5D5"))
    _add_sphere(0.045, pivot, Color("#F1C47C"), 0.12)
    _add_sphere(0.14, bob, Color("#66D9E8"), 0.35)


func _build_beam_apparatus() -> void:
    _add_box(Vector3(2.45, 0.1, 0.22), Vector3(0.0, 1.32, -0.1), Color("#7D9BB4"))
    _add_box(Vector3(0.2, 0.24, 0.34), Vector3(-1.08, 1.13, -0.1), Color("#D7A968"))
    _add_box(Vector3(0.2, 0.24, 0.34), Vector3(1.08, 1.13, -0.1), Color("#D7A968"))
    _add_segment(Vector3(0.0, 1.9, -0.1), Vector3(0.0, 1.43, -0.1), 0.055, Color("#E5A36D"))
    _add_sphere(0.09, Vector3(0.0, 1.98, -0.1), Color("#E5A36D"), 0.22)


func _build_reaction_apparatus() -> void:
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


func _build_diffusion_apparatus() -> void:
    var chamber := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.9, 0.82, 0.28)
    chamber.mesh = mesh
    var glass := _material(Color(0.18, 0.48, 0.7, 0.16), 0.25)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    chamber.material_override = glass
    chamber.position = Vector3(0.0, 1.57, -0.1)
    add_child(chamber)
    for column in range(7):
        var progress := float(column) / 6.0
        var particle_color := Color("#E7A56E").lerp(Color("#66D9E8"), progress)
        for row in range(3):
            var x := -0.72 + float(column) * 0.24
            var y := 1.31 + float(row) * 0.25
            _add_sphere(0.045, Vector3(x, y, -0.1), particle_color, 0.18)


func _build_cameras() -> void:
    _desktop_camera = DesktopCameraScript.new() as RigorDesktopOrbitCamera
    _desktop_camera.name = "DesktopOrbitCamera"
    _desktop_camera.current = true
    add_child(_desktop_camera)
    _desktop_camera.focus_on(Vector3(0.0, 1.35, 0.0))


func _add_box(mesh_size: Vector3, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = mesh_size
    instance.mesh = mesh
    instance.material_override = _material(color, 0.74)
    instance.position = position
    add_child(instance)


func _add_sphere(radius: float, position: Vector3, color: Color, emission_energy: float = 0.0) -> void:
    var instance := MeshInstance3D.new()
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    instance.mesh = mesh
    instance.material_override = _material(color, 0.3, emission_energy)
    instance.position = position
    add_child(instance)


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
    add_child(instance)
    instance.look_at(finish, Vector3.FORWARD)


func _material(color: Color, roughness: float, emission_energy: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = roughness
    if emission_energy > 0.0:
        material.emission_enabled = true
        material.emission = color
        material.emission_energy_multiplier = emission_energy
    return material


func _update_signage() -> void:
    var sign := get_node_or_null("LabSignage") as Label3D
    if sign != null and _mission != null:
        sign.text = _mission.discipline + "  /  " + _mission.title.to_upper()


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
        EvidenceApparatusScript.draw_openflume_profile(self, int(round(float(parameters.get("gate_condition_code", 22.0)))))
    _hud.show_result(result)
    if mission_id == &"exoplanet_population":
        EvidenceApparatusScript.build_exoplanet_atlas(self, result.get("visualization_planets", []))
    elif mission_id == &"battery_ocv":
        EvidenceApparatusScript.build_battery_array(self, int(result.get("visualization_battery_index", 1)))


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
