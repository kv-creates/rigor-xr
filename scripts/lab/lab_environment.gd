extends Node3D
class_name RigorLabEnvironment

signal exit_requested

const HUDScript = preload("res://scripts/ui/experiment_hud.gd")
const DesktopCameraScript = preload("res://scripts/lab/desktop_orbit_camera.gd")
const SCIENCE_ADAPTER_PATH := "res://scripts/science/science_adapter.gd"

var _mission: RigorMissionDefinition
var _hud: RigorExperimentHUD
var _desktop_camera: RigorDesktopOrbitCamera
var _science_adapter: RefCounted
var _prediction: Dictionary = {}


func _ready() -> void:
    _build_lab()
    _build_cameras()

    var hud_layer := CanvasLayer.new()
    hud_layer.layer = 20
    add_child(hud_layer)
    _hud = HUDScript.new() as RigorExperimentHUD
    hud_layer.add_child(_hud)
    _hud.back_requested.connect(_on_back_requested)
    _hud.prediction_locked.connect(_on_prediction_locked)
    _hud.run_requested.connect(_on_run_requested)


func configure(mission: RigorMissionDefinition, xr_enabled: bool) -> void:
    _mission = mission
    if is_instance_valid(_hud):
        _hud.configure(_mission)
    _build_mission_apparatus()
    set_xr_mode(xr_enabled)
    _update_signage()


func set_xr_mode(enabled: bool) -> void:
    if is_instance_valid(_desktop_camera):
        _desktop_camera.current = not enabled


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

    var schematic_note := Label3D.new()
    schematic_note.name = "SchematicNote"
    schematic_note.text = "SCHEMATIC VIEW  /  NOT TO SCALE"
    schematic_note.font_size = 18
    schematic_note.pixel_size = 0.005
    schematic_note.modulate = Color("#8FA8BD")
    schematic_note.position = Vector3(0.0, 2.43, -2.0)
    add_child(schematic_note)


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
    _add_segment(Vector3(-0.25, 1.08, -0.08), Vector3(0.25, 1.08, -0.08), 0.012, Color("#4A6078"))


func _build_beam_apparatus() -> void:
    _add_box(Vector3(2.45, 0.1, 0.22), Vector3(0.0, 1.32, -0.1), Color("#7D9BB4"))
    _add_box(Vector3(0.2, 0.24, 0.34), Vector3(-1.08, 1.13, -0.1), Color("#D7A968"))
    _add_box(Vector3(0.2, 0.24, 0.34), Vector3(1.08, 1.13, -0.1), Color("#D7A968"))
    _add_segment(Vector3(0.0, 1.9, -0.1), Vector3(0.0, 1.43, -0.1), 0.055, Color("#E5A36D"))
    _add_sphere(0.09, Vector3(0.0, 1.98, -0.1), Color("#E5A36D"), 0.22)
    for index in range(-4, 5):
        var x := float(index) * 0.24
        _add_segment(Vector3(x, 1.39, 0.04), Vector3(x, 1.45, 0.04), 0.012, Color("#B7C8D8"))


func _build_reaction_apparatus() -> void:
    var graph_z := -0.13
    _add_segment(Vector3(-1.08, 1.12, graph_z), Vector3(1.08, 1.12, graph_z), 0.018, Color("#8295AC"))
    _add_segment(Vector3(-1.08, 1.12, graph_z), Vector3(-1.08, 2.05, graph_z), 0.018, Color("#8295AC"))

    var previous := Vector3(-1.0, 1.34, graph_z)
    for index in range(1, 25):
        var progress := float(index) / 24.0
        var x := -1.0 + 2.0 * progress
        var barrier := exp(-pow((progress - 0.48) / 0.2, 2.0)) * 0.78
        var downhill := 0.18 * progress
        var point := Vector3(x, 1.34 + barrier - downhill, graph_z)
        _add_segment(previous, point, 0.026, Color("#66D9E8"))
        _add_sphere(0.025, point, Color("#9CEAF0"), 0.15)
        previous = point

    _add_sphere(0.07, Vector3(-1.0, 1.34, graph_z), Color("#8BD9B5"), 0.15)
    _add_sphere(0.07, Vector3(1.0, 1.16, graph_z), Color("#E5A36D"), 0.15)


func _build_diffusion_apparatus() -> void:
    var chamber := MeshInstance3D.new()
    var chamber_mesh := BoxMesh.new()
    chamber_mesh.size = Vector3(1.9, 0.82, 0.28)
    chamber.mesh = chamber_mesh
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
            var z := -0.1 + (0.035 if row % 2 == 0 else -0.035)
            _add_sphere(0.045, Vector3(x, y, z), particle_color, 0.18)


func _build_cameras() -> void:
    _desktop_camera = DesktopCameraScript.new() as RigorDesktopOrbitCamera
    _desktop_camera.name = "DesktopOrbitCamera"
    _desktop_camera.current = true
    add_child(_desktop_camera)
    _desktop_camera.focus_on(Vector3(0.0, 1.35, 0.0))


func _add_box(size: Vector3, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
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
    if _science_adapter != null and _science_adapter.has_method("lock_prediction"):
        _science_adapter.call("lock_prediction", mission_id, _prediction)


func _on_run_requested(mission_id: StringName, parameters: Dictionary) -> void:
    if not ResourceLoader.exists(SCIENCE_ADAPTER_PATH):
        _hud.show_notice("SCIENCE MODULE NOT CONNECTED  /  Add scripts/science/science_adapter.gd using the integration contract.")
        return

    if _science_adapter == null:
        var adapter_script: Script = load(SCIENCE_ADAPTER_PATH)
        if adapter_script == null:
            _hud.show_notice("SCIENCE ADAPTER COULD NOT BE LOADED.")
            return
        _science_adapter = adapter_script.new() as RefCounted

    if _science_adapter == null or not _science_adapter.has_method("run_experiment"):
        _hud.show_notice("SCIENCE ADAPTER CONTRACT ERROR  /  run_experiment() is required.")
        return

    var outcome: Variant = _science_adapter.call(
        "run_experiment",
        mission_id,
        parameters.duplicate(true),
        _prediction.duplicate(true)
    )
    if not (outcome is Dictionary):
        _hud.show_notice("SCIENCE ADAPTER ERROR  /  Expected a result Dictionary.")
        return

    var result: Dictionary = outcome
    if str(result.get("status", "")) != "ok":
        _hud.show_notice("EXPERIMENT NOT COMPLETED  /  " + str(result.get("summary", "The model rejected this request.")))
        return
    _hud.show_result(result)


func _exit_tree() -> void:
    if _science_adapter != null and _science_adapter.has_method("shutdown"):
        _science_adapter.call("shutdown")
