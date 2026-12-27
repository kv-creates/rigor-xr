extends Node3D

const DashboardScript = preload("res://scripts/ui/dashboard.gd")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const LabScene = preload("res://scenes/lab/lab_environment.tscn")
const XRSessionScript = preload("res://scripts/xr/xr_session.gd")
const XRPointerScript = preload("res://scripts/xr/xr_ui_pointer.gd")

const XR_SCREEN_SIZE := Vector2(1.6, 1.0)
const XR_VIEWPORT_SIZE := Vector2i(1440, 900)

var _dashboard: RigorDashboard
var _active_lab: RigorLabEnvironment
var _xr_session: RigorXRSession
var _xr_camera: XRCamera3D
var _xr_origin: XROrigin3D
var _xr_screen: Node3D
var _xr_screen_body: StaticBody3D
var _xr_viewport: SubViewport
var _desktop_canvas: CanvasLayer
var _xr_enabled := false


func _ready() -> void:
    _build_world()
    _build_persistent_xr_rig()
    _xr_session = XRSessionScript.new()

    _desktop_canvas = CanvasLayer.new()
    _desktop_canvas.layer = 10
    add_child(_desktop_canvas)

    _dashboard = DashboardScript.new() as RigorDashboard
    _desktop_canvas.add_child(_dashboard)
    _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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
    _xr_origin = XROrigin3D.new()
    _xr_origin.name = "PersistentXROrigin"
    add_child(_xr_origin)

    _xr_camera = XRCamera3D.new()
    _xr_camera.name = "PersistentXRCamera"
    _xr_camera.position = Vector3(0.0, 1.65, 0.0)
    _xr_camera.process_mode = Node.PROCESS_MODE_ALWAYS
    _xr_camera.current = false
    _xr_origin.add_child(_xr_camera)

    var left_controller := XRController3D.new()
    left_controller.name = "LeftHand"
    left_controller.tracker = &"left_hand"
    left_controller.position = Vector3(-0.5, 1.0, -0.5)
    _xr_origin.add_child(left_controller)
    var left_pointer := XRPointerScript.new() as RigorXRUIPointer
    left_pointer.name = "UIFunctionPointer"
    left_controller.add_child(left_pointer)

    var right_controller := XRController3D.new()
    right_controller.name = "RightHand"
    right_controller.tracker = &"right_hand"
    right_controller.position = Vector3(0.5, 1.0, -0.5)
    _xr_origin.add_child(right_controller)
    var right_pointer := XRPointerScript.new() as RigorXRUIPointer
    right_pointer.name = "UIFunctionPointer"
    right_controller.add_child(right_pointer)

    _build_xr_world_panel()
    left_pointer.configure(_xr_viewport, _xr_screen_body, XR_SCREEN_SIZE)
    right_pointer.configure(_xr_viewport, _xr_screen_body, XR_SCREEN_SIZE)


func _build_xr_world_panel() -> void:
    _xr_screen = Node3D.new()
    _xr_screen.name = "XRWorldSpaceInterface"
    _xr_screen.position = Vector3(-1.1, 1.5, -1.25)
    _xr_origin.add_child(_xr_screen)

    _xr_viewport = SubViewport.new()
    _xr_viewport.name = "Viewport"
    _xr_viewport.size = XR_VIEWPORT_SIZE
    _xr_viewport.disable_3d = true
    _xr_viewport.transparent_bg = true
    _xr_viewport.gui_embed_subwindows = true
    _xr_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    _xr_screen.add_child(_xr_viewport)

    var panel := MeshInstance3D.new()
    panel.name = "ScreenMesh"
    var quad := QuadMesh.new()
    quad.size = XR_SCREEN_SIZE
    panel.mesh = quad
    var panel_material := StandardMaterial3D.new()
    panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    panel_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
    panel_material.albedo_texture = _xr_viewport.get_texture()
    panel.material_override = panel_material
    _xr_screen.add_child(panel)

    _xr_screen_body = StaticBody3D.new()
    _xr_screen_body.name = "UIHitTarget"
    _xr_screen_body.collision_layer = 1
    _xr_screen_body.collision_mask = 0
    _xr_screen.add_child(_xr_screen_body)
    var collision := CollisionShape3D.new()
    collision.name = "CollisionShape3D"
    var shape := BoxShape3D.new()
    shape.size = Vector3(XR_SCREEN_SIZE.x, XR_SCREEN_SIZE.y, 0.02)
    collision.shape = shape
    _xr_screen_body.add_child(collision)
    _xr_screen.visible = false


func _open_mission(mission_id: StringName) -> void:
    var mission := MissionCatalogScript.get_by_id(mission_id)
    if mission == null:
        _dashboard.show_notice("MISSION NOT FOUND  /  " + String(mission_id))
        return
    if is_instance_valid(_active_lab):
        _active_lab.queue_free()
    _active_lab = LabScene.instantiate() as RigorLabEnvironment
    add_child(_active_lab)
    _active_lab.configure(mission, _xr_enabled, _xr_viewport)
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
    _desktop_canvas.visible = false
    _xr_screen.visible = true
    _dashboard.reparent(_xr_viewport)
    _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(true, _xr_viewport)
    _dashboard.show_notice("OPENXR ACTIVE  /  AIM A CONTROLLER LASER AT THE PANEL AND PRESS TRIGGER")


func _enter_desktop_mode() -> void:
    if _xr_enabled:
        _xr_session.stop(get_viewport())
    _xr_enabled = false
    _xr_screen.visible = false
    _desktop_canvas.visible = true
    if is_instance_valid(_dashboard):
        _dashboard.reparent(_desktop_canvas)
        _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _xr_camera.current = false
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(false, _xr_viewport)
    _dashboard.show_notice("DESKTOP MODE ACTIVE")


func _return_to_dashboard() -> void:
    if is_instance_valid(_active_lab):
        _active_lab.queue_free()
    _active_lab = null
    _dashboard.show()
    if _xr_enabled:
        _xr_camera.current = true
        _dashboard.show_notice("OPENXR ACTIVE  /  SELECT ANOTHER MISSION OR SWITCH TO DESKTOP")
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
