extends Node3D

const DashboardScript = preload("res://scripts/ui/dashboard.gd")
const CampusWorldScript = preload("res://scripts/campus/campus_world.gd")
const CampusHUDScript = preload("res://scripts/campus/campus_hud.gd")
const PlayerScript = preload("res://scripts/player/first_person_controller.gd")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const LabScene = preload("res://scenes/lab/lab_environment.tscn")
const XRSessionScript = preload("res://scripts/xr/xr_session.gd")
const LearningProgressScript = preload("res://scripts/core/learning_progress.gd")
const XRPointerScript = preload("res://scripts/xr/xr_ui_pointer.gd")
const XRTeleportScript = preload("res://scripts/xr/xr_teleport_controller.gd")

const XR_SCREEN_SIZE := Vector2(1.6, 1.0)
const XR_VIEWPORT_SIZE := Vector2i(1440, 900)
const CAMPUS_START := Vector3(0.0, 0.12, 3.5)

var _dashboard: RigorDashboard
var _campus: RigorCampusWorld
var _campus_hud: RigorCampusHUD
var _player: RigorFirstPersonController
var _active_lab: RigorLabEnvironment
var _xr_session: RigorXRSession
var _xr_camera: XRCamera3D
var _xr_origin: XROrigin3D
var _xr_screen: Node3D
var _xr_screen_body: StaticBody3D
var _xr_viewport: SubViewport
var _desktop_canvas: CanvasLayer
var _world_environment: WorldEnvironment
var _environment: Environment
var _xr_enabled := false
var _ar_enabled := false
var _directory_open := false
var _active_mission_id: StringName = &""
var _pre_ar_lab_transform := Transform3D.IDENTITY


func _ready() -> void:
    _build_world_lighting()
    _build_campus_world()
    _build_desktop_researcher()
    _build_persistent_xr_rig()
    _xr_session = XRSessionScript.new()
    _build_desktop_canvas()
    _build_campus_hud()
    _build_mission_directory()
    _dashboard.show()
    _directory_open = true
    _player.set_control_enabled(false)
    _player.place_at(CAMPUS_START, Vector3(0.0, 0.0, -1.0))
    _campus_hud.hide()
    _campus_hud.set_status("SPATIAL LEARNING STUDIO  ·  %02d SCIENCE LABS" % MissionCatalogScript.get_all().size())
    _campus_hud.set_visited_count(_campus.get_visited_count())


func _build_world_lighting() -> void:
    _world_environment = WorldEnvironment.new()
    _environment = Environment.new()
    _environment.background_mode = Environment.BG_SKY
    var procedural_sky := ProceduralSkyMaterial.new()
    procedural_sky.sky_top_color = Color("#20333C")
    procedural_sky.sky_horizon_color = Color("#879B95")
    procedural_sky.sky_curve = 0.18
    procedural_sky.ground_bottom_color = Color("#243533")
    procedural_sky.ground_horizon_color = Color("#586E68")
    procedural_sky.ground_curve = 0.22
    procedural_sky.sun_angle_max = 18.0
    var sky := Sky.new()
    sky.sky_material = procedural_sky
    _environment.sky = sky
    _environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    _environment.ambient_light_color = Color("#B8C4BA")
    _environment.ambient_light_energy = 0.40
    _environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    _environment.glow_enabled = true
    _environment.glow_intensity = 0.20
    var render_method := str(RenderingServer.get_current_rendering_method())
    if render_method == "forward_plus":
        _environment.ssao_enabled = true
        _environment.ssao_radius = 1.25
        _environment.ssao_intensity = 1.65
        _environment.ssao_power = 1.35
        _environment.ssil_enabled = true
        _environment.ssil_radius = 3.0
        _environment.ssil_intensity = 0.72
    _world_environment.environment = _environment
    add_child(_world_environment)

    var key_light := DirectionalLight3D.new()
    key_light.name = "CampusKeyLight"
    key_light.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
    key_light.light_energy = 0.82
    key_light.shadow_enabled = true
    key_light.shadow_blur = 1.2
    key_light.light_angular_distance = 0.35
    add_child(key_light)

    var fill_light := OmniLight3D.new()
    fill_light.name = "CampusAtriumFill"
    fill_light.position = Vector3(0.0, 5.8, 1.0)
    fill_light.light_color = Color("#B7D0C7")
    fill_light.light_energy = 0.24
    fill_light.omni_range = 22.0
    fill_light.shadow_enabled = false
    add_child(fill_light)


func _build_campus_world() -> void:
    _campus = CampusWorldScript.new() as RigorCampusWorld
    _campus.name = "RIGORResearchCampus"
    add_child(_campus)
    _campus.mission_requested.connect(_open_mission)
    # Restore previously mastered wing states from this device's local record.
    for mission: RigorMissionDefinition in MissionCatalogScript.get_all():
        var record := LearningProgressScript.get_record(mission.mission_id)
        _campus.set_mission_powered(mission.mission_id, bool(record.get("completed", false)))


func _build_desktop_researcher() -> void:
    _player = PlayerScript.new() as RigorFirstPersonController
    _player.name = "DesktopResearcher"
    add_child(_player)
    _player.mission_library_requested.connect(_toggle_directory)
    _player.field_guide_requested.connect(_show_field_guide)
    _player.interact_target_changed.connect(_on_interaction_target_changed)
    _player.interact_requested.connect(_on_world_interaction)
    _player.run_requested.connect(_on_run_model_requested)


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
    _xr_origin.add_child(left_controller)
    var left_pointer := XRPointerScript.new() as RigorXRUIPointer
    left_pointer.name = "UIFunctionPointer"
    left_controller.add_child(left_pointer)

    var right_controller := XRController3D.new()
    right_controller.name = "RightHand"
    right_controller.tracker = &"right_hand"
    _xr_origin.add_child(right_controller)
    var right_pointer := XRPointerScript.new() as RigorXRUIPointer
    right_pointer.name = "UIFunctionPointer"
    right_controller.add_child(right_pointer)

    _build_xr_world_panel()
    left_pointer.configure(_xr_viewport, _xr_screen_body, XR_SCREEN_SIZE)
    right_pointer.configure(_xr_viewport, _xr_screen_body, XR_SCREEN_SIZE)

    var left_teleport := XRTeleportScript.new() as RigorXRTeleportController
    left_teleport.name = "LeftTeleportController"
    left_controller.add_child(left_teleport)
    left_teleport.configure(_xr_origin)
    left_teleport.interact_requested.connect(_on_world_interaction)
    left_teleport.target_changed.connect(_on_interaction_target_changed)

    var right_teleport := XRTeleportScript.new() as RigorXRTeleportController
    right_teleport.name = "RightTeleportController"
    right_controller.add_child(right_teleport)
    right_teleport.configure(_xr_origin)
    right_teleport.interact_requested.connect(_on_world_interaction)
    right_teleport.target_changed.connect(_on_interaction_target_changed)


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
    var shape := BoxShape3D.new()
    shape.size = Vector3(XR_SCREEN_SIZE.x, XR_SCREEN_SIZE.y, 0.02)
    collision.shape = shape
    _xr_screen_body.add_child(collision)
    _xr_screen.visible = false


func _build_desktop_canvas() -> void:
    _desktop_canvas = CanvasLayer.new()
    _desktop_canvas.name = "DesktopOverlay"
    _desktop_canvas.layer = 10
    add_child(_desktop_canvas)


func _build_campus_hud() -> void:
    _campus_hud = CampusHUDScript.new() as RigorCampusHUD
    _campus_hud.name = "CampusFieldHUD"
    _desktop_canvas.add_child(_campus_hud)
    _campus_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _campus_hud.mission_library_requested.connect(_toggle_directory)
    _campus_hud.field_guide_requested.connect(_show_field_guide)


func _build_mission_directory() -> void:
    _dashboard = DashboardScript.new() as RigorDashboard
    _dashboard.name = "MissionDirectory"
    _desktop_canvas.add_child(_dashboard)
    _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dashboard.mission_selected.connect(_open_mission)
    _dashboard.xr_requested.connect(_enter_xr_mode)
    _dashboard.desktop_requested.connect(_enter_desktop_mode)
    _dashboard.quit_requested.connect(_toggle_directory)
    _dashboard.hide()
    _directory_open = false



func _open_mission(mission_id: StringName) -> void:
    var mission := MissionCatalogScript.get_by_id(mission_id)
    if mission == null:
        _campus_hud.set_status("MISSION NOT FOUND  /  " + String(mission_id))
        return
    if is_instance_valid(_active_lab):
        _active_lab.queue_free()

    _active_mission_id = mission_id
    _active_lab = LabScene.instantiate() as RigorLabEnvironment
    _campus.visible = false
    _campus.set_facility_enabled(false)
    var room_transform := _campus.get_room_transform(mission_id)
    _active_lab.global_transform = room_transform
    add_child(_active_lab)
    var active_camera: Camera3D = _xr_camera if _xr_enabled else _player.get_camera()
    _active_lab.configure(mission, _xr_enabled, _xr_viewport, active_camera)
    var prior_record := LearningProgressScript.get_record(mission_id)
    _campus.set_mission_powered(mission_id, bool(prior_record.get("completed", false)))
    _active_lab.set_wing_powered(mission_id, bool(prior_record.get("completed", false)))
    _active_lab.exit_requested.connect(_return_to_campus)
    _active_lab.ar_requested.connect(_toggle_passthrough)
    _active_lab.mastery_completed.connect(_on_mastery_completed)

    if _xr_enabled:
        _player.set_control_enabled(false)
        _player.visible = false
        _xr_origin.global_transform = _campus.get_mission_spawn(mission_id)
        _xr_camera.current = true
        _xr_screen.visible = true
    else:
        var spawn := _campus.get_mission_spawn(mission_id)
        _player.visible = true
        _player.place_at(spawn.origin, spawn.basis * Vector3(0.0, 0.0, -1.0))
        _player.begin_first_person()
    
    _campus_hud.hide()
    _dashboard.hide()
    _directory_open = false
    _campus_hud.set_prompt("")
    _campus_hud.set_status("ENTERED  /  " + mission.discipline + "  /  " + mission.title.to_upper())


func _on_mastery_completed(mission_id: StringName, score: float, evidence: Dictionary) -> void:
    var result := LearningProgressScript.record_completion(mission_id, score, evidence)
    if bool(result.get("ok", false)):
        _dashboard.refresh_progress()
        _campus.set_mission_powered(mission_id, true)
        if is_instance_valid(_active_lab) and _active_mission_id == mission_id:
            _active_lab.set_wing_powered(mission_id, true)
        _campus_hud.set_status("WING POWER RESTORED  /  " + String(mission_id).replace("_", " ").to_upper())
    else:
        _campus_hud.set_status("MASTERY COMPLETE  /  LOCAL SAVE UNAVAILABLE")


func _return_to_campus() -> void:
    var return_transform := _campus.get_return_spawn(_active_mission_id) if _active_mission_id != &"" else Transform3D(Basis.IDENTITY, CAMPUS_START)
    if _ar_enabled:
        _xr_session.disable_passthrough(get_viewport())
        _ar_enabled = false
    if is_instance_valid(_active_lab):
        _active_lab.queue_free()
    _active_lab = null
    _active_mission_id = &""
    _campus.visible = true
    _campus.set_facility_enabled(true)
    _environment.background_color = Color("#07111C")
    if _xr_enabled:
        _xr_origin.global_transform = return_transform
        _xr_camera.current = true
        _xr_screen.visible = true
        _campus.visible = true
    else:
        _player.visible = true
        _player.end_first_person()
        _player.set_control_enabled(true)
        _player.place_at(return_transform.origin, return_transform.basis * Vector3(0.0, 0.0, -1.0))
        _player.get_camera().current = true
    _campus_hud.show()
    _dashboard.hide()
    _directory_open = false
    _campus_hud.set_prompt("")
    _campus_hud.set_status("CAMPUS RETURNED  /  " + str(_campus.get_visited_count()) + " LABS EXPLORED")


func _toggle_directory() -> void:
    _directory_open = not _directory_open
    if _directory_open:
        _dashboard.show()
        _campus_hud.hide()
        if not _xr_enabled:
            _player.set_control_enabled(false)
    else:
        _dashboard.hide()
        if not is_instance_valid(_active_lab):
            _campus_hud.show()
        if not _xr_enabled:
            _player.set_control_enabled(true)


func _show_field_guide() -> void:
    _campus_hud.show_field_guide()


func _on_interaction_target_changed(target: Object) -> void:
    if not is_instance_valid(_campus_hud):
        return
    if is_instance_valid(_active_lab):
        _active_lab.set_interaction_prompt(_active_lab.get_interaction_prompt(target) if target != null else "")
    elif target != null:
        _campus_hud.set_prompt(_campus.get_prompt_for_interactable(target))
    else:
        _campus_hud.set_prompt("")


func _on_world_interaction(target: Object) -> void:
    if target == null:
        return
    if is_instance_valid(_active_lab):
        _active_lab.interact_with(target)
    elif _campus != null:
        _campus.enter_interactable(target)
        _campus_hud.set_visited_count(_campus.get_visited_count())


func _on_run_model_requested() -> void:
    if is_instance_valid(_active_lab):
        _active_lab.run_current_experiment()


func _toggle_passthrough() -> void:
    if not _xr_enabled:
        _campus_hud.set_status("AR / PASSTHROUGH REQUIRES AN ACTIVE OPENXR HEADSET SESSION.")
        return
    if not is_instance_valid(_active_lab):
        _campus_hud.set_status("OPEN A SPECIALIST LAB FIRST  /  AR OVERLAYS ARE PRESENTED AS A BENCH-SIDE INSTRUMENT.")
        return
    if _ar_enabled:
        _xr_session.disable_passthrough(get_viewport())
        _active_lab.global_transform = _pre_ar_lab_transform
        _active_lab.set_ar_visual_mode(false)
        _ar_enabled = false
        _campus.visible = false
        _environment.background_color = Color("#07111C")
        _campus_hud.set_status("IMMERSIVE VR MODE  /  VIRTUAL LAB ENVIRONMENT RESTORED")
        return

    var result: Dictionary = _xr_session.enable_passthrough(get_viewport())
    if not bool(result.get("ok", false)):
        _campus_hud.set_status("PASSTHROUGH UNAVAILABLE  /  " + str(result.get("message", "The headset runtime does not support AR blend mode.")))
        return

    _pre_ar_lab_transform = _active_lab.global_transform
    var forward := -_xr_camera.global_transform.basis.z
    forward.y = 0.0
    if forward.length_squared() < 0.0001:
        forward = Vector3(0.0, 0.0, -1.0)
    forward = forward.normalized()
    var overlay_position := _xr_camera.global_position + forward * 1.45
    overlay_position.y = _xr_camera.global_position.y - 0.35
    var yaw := atan2(-forward.x, -forward.z)
    _active_lab.global_transform = Transform3D(Basis(Vector3.UP, yaw), overlay_position)
    _active_lab.set_ar_visual_mode(true)
    _ar_enabled = true
    _campus.visible = false
    var transparent_background := bool(result.get("transparent_background", false))
    _environment.background_color = Color(0.0, 0.0, 0.0, 0.0) if transparent_background else Color.BLACK
    _campus_hud.set_status("MIXED REALITY MODE  /  INSTRUMENT STAGE OVERLAID IN FRONT OF YOU")


func _enter_xr_mode() -> void:
    if _xr_enabled:
        _toggle_directory()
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
    _campus_hud.reparent(_xr_viewport)
    _campus_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dashboard.reparent(_xr_viewport)
    _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _dashboard.hide()
    _directory_open = false
    if not is_instance_valid(_active_lab):
        _campus_hud.show()
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(true, _xr_viewport)
    _player.set_control_enabled(false)
    if is_instance_valid(_active_lab):
        _xr_origin.global_transform = _campus.get_mission_spawn(_active_mission_id)
        _active_lab.set_xr_mode(true, _xr_viewport)
    else:
        _xr_origin.global_transform = Transform3D(Basis.IDENTITY, CAMPUS_START)
    _xr_camera.current = true
    _campus_hud.set_status("OPENXR ACTIVE  /  POINT AT THE GROUND TO TELEPORT  /  TRIGGER TO ENTER STATIONS")


func _enter_desktop_mode() -> void:
    if _ar_enabled:
        _xr_session.disable_passthrough(get_viewport())
        _ar_enabled = false
        if is_instance_valid(_active_lab):
            _active_lab.global_transform = _pre_ar_lab_transform
            _active_lab.set_ar_visual_mode(false)
        _environment.background_color = Color("#07111C")
    if _xr_enabled:
        _xr_session.stop(get_viewport())
    _xr_enabled = false
    _xr_screen.visible = false
    _desktop_canvas.visible = true
    if is_instance_valid(_campus_hud):
        _campus_hud.reparent(_desktop_canvas)
        _campus_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    if is_instance_valid(_dashboard):
        _dashboard.reparent(_desktop_canvas)
        _dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _xr_camera.current = false
    _player.visible = true
    _player.set_control_enabled(true)
    if is_instance_valid(_active_lab):
        _active_lab.set_xr_mode(false, _xr_viewport)
        if _ar_enabled:
            _active_lab.global_transform = _pre_ar_lab_transform
            _active_lab.set_ar_visual_mode(false)
        var desktop_spawn := _campus.get_mission_spawn(_active_mission_id)
        _player.place_at(desktop_spawn.origin, desktop_spawn.basis * Vector3(0.0, 0.0, -1.0))
        _player.begin_first_person()
    _ar_enabled = false
    _campus.visible = not is_instance_valid(_active_lab)
    _directory_open = false
    _dashboard.hide()
    if not is_instance_valid(_active_lab):
        _campus_hud.show()
    _campus_hud.set_status("DESKTOP EXPLORATION MODE  /  WASD MOVE  /  E INTERACT")


func _quit_or_return() -> void:
    if is_instance_valid(_active_lab):
        _return_to_campus()
        return
    if _directory_open:
        _toggle_directory()
        return
    if _xr_enabled:
        _enter_desktop_mode()
        return
    get_tree().quit()


func _exit_tree() -> void:
    if _ar_enabled and _xr_session != null:
        _xr_session.disable_passthrough(get_viewport())
    if _xr_enabled and _xr_session != null:
        _xr_session.stop(get_viewport())
