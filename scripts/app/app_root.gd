extends Node3D

const DashboardScript = preload("res://scripts/ui/dashboard.gd")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const LabScene = preload("res://scenes/lab/lab_environment.tscn")
const XRSessionScript = preload("res://scripts/xr/xr_session.gd")

var _dashboard: RigorDashboard
var _active_lab: RigorLabEnvironment
var _xr_session: RigorXRSession
var _xr_camera: XRCamera3D
var _xr_enabled := false


func _ready() -> void:
    _build_world()
    _build_persistent_xr_rig()
    _xr_session = XRSessionScript.new()

    var canvas := CanvasLayer.new()
    canvas.layer = 10
    add_child(canvas)

    _dashboard = DashboardScript.new() as RigorDashboard
    canvas.add_child(_dashboard)
    _dashboard.mission_selected.connect(_open_mission)
    _dashboard.xr_requested.connect(_enter_xr_mode)
    _dashboard.desktop_requested.connect(_enter_desktop_mode)
    _dashboard.quit_requested.connect(_quit_or_return)


func _build_world() -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#080F1B")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#8294B0")
    environment.ambient_light_energy = 0.48
    world.environment = environment
    add_child(world)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    key_light.light_energy = 0.75
    key_light.shadow_enabled = false
    add_child(key_light)


func _build_persistent_xr_rig() -> void:
    var origin := XROrigin3D.new()
    origin.name = "PersistentXROrigin"
    add_child(origin)

    _xr_camera = XRCamera3D.new()
    _xr_camera.name = "PersistentXRCamera"
    _xr_camera.position = Vector3(0.0, 1.65, 0.0)
    _xr_camera.process_mode = Node.PROCESS_MODE_ALWAYS
    _xr_camera.current = false
    origin.add_child(_xr_camera)

    var left_controller := XRController3D.new()
    left_controller.name = "LeftHand"
    left_controller.tracker = &"left_hand"
    left_controller.position = Vector3(-0.5, 1.0, -0.5)
    origin.add_child(left_controller)

    var right_controller := XRController3D.new()
    right_controller.name = "RightHand"
    right_controller.tracker = &"right_hand"
    right_controller.position = Vector3(0.5, 1.0, -0.5)
    origin.add_child(right_controller)


func _open_mission(mission_id: StringName) -> void:
    var mission := MissionCatalogScript.get_by_id(mission_id)
    if mission == null:
        _dashboard.show_notice("MISSION NOT FOUND  /  " + String(mission_id))
        return

    if is_instance_valid(_active_lab):
        _active_lab.queue_free()

    _active_lab = LabScene.instantiate() as RigorLabEnvironment
    add_child(_active_lab)
    _active_lab.configure(mission, _xr_enabled)
    if _xr_enabled:
        _xr_camera.current = true
    _active_lab.exit_requested.connect(_return_to_dashboard)
    _dashboard.hide()


func _enter_xr_mode() -> void:
    if _xr_enabled:
        _dashboard.show_notice("OPENXR SESSION ACTIVE  /  SELECT A MISSION TO ENTER THE LAB")
        return

    _xr_camera.current = true
    var result: Dictionary = _xr_session.start(get_viewport())
    if not bool(result.get("ok", false)):
        _xr_camera.current = false
        _dashboard.show_notice("HEADSET MODE UNAVAILABLE  /  " + str(result.get("message", "OpenXR initialisation failed.")))
        return

    _xr_enabled = true
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(true)
    _dashboard.show_notice("OPENXR SESSION ACTIVE  /  SELECT A MISSION TO ENTER THE LAB")


func _enter_desktop_mode() -> void:
    if _xr_enabled:
        _xr_session.stop(get_viewport())
    _xr_enabled = false
    _xr_camera.current = false
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(false)
    _dashboard.show_notice("DESKTOP MODE ACTIVE")


func _return_to_dashboard() -> void:
    if is_instance_valid(_active_lab):
        _active_lab.queue_free()
    _active_lab = null
    _dashboard.show()
    if _xr_enabled:
        _xr_camera.current = true
        _dashboard.show_notice("OPENXR SESSION ACTIVE  /  SELECT ANOTHER MISSION OR SWITCH TO DESKTOP")
    else:
        _dashboard.show_notice("READY  /  CHOOSE AN EXPEDITION")


func _quit_or_return() -> void:
    if is_instance_valid(_active_lab):
        _return_to_dashboard()
        return
    if _xr_enabled:
        _xr_session.stop(get_viewport())
    get_tree().quit()


func _exit_tree() -> void:
    if _xr_enabled and _xr_session != null:
        _xr_session.stop(get_viewport())
