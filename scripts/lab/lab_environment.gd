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

    var centrepiece := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius = 0.22
    sphere.height = 0.44
    centrepiece.mesh = sphere
    centrepiece.material_override = _material(Color("#66D9E8"), 0.28, 0.25)
    centrepiece.position = Vector3(0.0, 1.22, -0.1)
    add_child(centrepiece)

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
    title.position = Vector3(0.0, 2.55, -2.0)
    add_child(title)


func _build_cameras() -> void:
    _desktop_camera = DesktopCameraScript.new() as RigorDesktopOrbitCamera
    _desktop_camera.name = "DesktopOrbitCamera"
    _desktop_camera.current = true
    add_child(_desktop_camera)
    _desktop_camera.focus_on(Vector3(0.0, 1.15, 0.0))


func _add_box(size: Vector3, position: Vector3, color: Color) -> void:
    var instance := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    instance.mesh = mesh
    instance.material_override = _material(color, 0.74)
    instance.position = position
    add_child(instance)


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
