extends Node3D
## Boots directly into the furnished Chemistry Wing. No campus or mission directory is created.

const PlayerScript = preload("res://scripts/player/first_person_controller.gd")
const LabScene = preload("res://scenes/lab/lab_environment.tscn")
const ChemistryMissionScript = preload("res://scripts/game/chemistry_mission.gd")
const LearningProgressScript = preload("res://scripts/core/learning_progress.gd")
const XRSessionScript = preload("res://scripts/xr/xr_session.gd")
const XRPointerScript = preload("res://scripts/xr/xr_ui_pointer.gd")
const XRTeleportScript = preload("res://scripts/xr/xr_teleport_controller.gd")
const SenseScene = preload("res://scenes/senses/chemistry_sense_layer.tscn")
const SenseSampleScript = preload("res://scripts/senses/sense_sample.gd")
const SystemMenuScript = preload("res://scripts/ui/chemistry_system_menu.gd")

const CHEMISTRY_MISSION_ID: StringName = &"reaction_landscape"
const PLAYER_START := Vector3(0.0, 0.0, -3.65)
const PLAYER_FORWARD := Vector3(0.0, 0.0, 1.0)
const XR_SCREEN_SIZE := Vector2(1.6, 1.0)
const XR_VIEWPORT_SIZE := Vector2i(1440, 900)

var _player: CharacterBody3D
var _lab: Node3D
var _hud: Control
var _run_sequence := 0

var _xr_session: RigorXRSession
var _xr_enabled := false
var _ar_enabled := false
var _pre_ar_lab_transform := Transform3D.IDENTITY
var _xr_origin: XROrigin3D
var _xr_camera: XRCamera3D
var _xr_screen: Node3D
var _xr_screen_body: StaticBody3D
var _xr_viewport: SubViewport
var _sense_layer: Node3D
var _stirring: Node
var _system_menu: CanvasLayer
var _seated_mode := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    _build_desktop_player()
    _build_lab()
    _mount_sense_layer()
    _build_xr_rig()
    _build_system_menu()
    _ensure_xr_toggle_action()

    GameSignals.lab_entered.emit(CHEMISTRY_MISSION_ID)
    GameSignals.caption_requested.emit(&"lab_entry", "Chemistry Wing. Predict first. Then test the reaction.", &"important")

    # Android OpenXR builds enter immersive mode immediately. Desktop builds stay
    # in first-person unless the player requests headset mode with F8.
    if OS.has_feature("android"):
        call_deferred("_enter_xr_mode")


func _process(delta: float) -> void:
    if not _xr_enabled or _stirring == null or _xr_origin == null:
        return
    var right_controller := _xr_origin.get_node_or_null("RightHand") as XRController3D
    if right_controller == null:
        return
    var glove := right_controller.get_node_or_null("RIGORVirtualHand") as Node3D
    if glove == null:
        return
    var display_position: Vector3 = _stirring.call("update", delta, right_controller.global_position)
    glove.global_position = display_position
    glove.global_basis = right_controller.global_basis


func _build_desktop_player() -> void:
    _player = PlayerScript.new() as CharacterBody3D
    _player.name = "Player"
    _player.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(_player)
    _player.connect("interact_target_changed", _on_interaction_target_changed)
    _player.connect("interact_requested", _on_world_interaction)
    _player.connect("run_requested", _on_run_model_requested)
    _player.call("place_at", PLAYER_START, PLAYER_FORWARD)
    _player.call("begin_first_person")


func _build_lab() -> void:
    var mission := ChemistryMissionScript.build()
    if mission == null:
        push_error("RIGOR XR could not create the Chemistry Wing mission definition.")
        return

    _lab = LabScene.instantiate() as Node3D
    _lab.name = "Lab"
    _lab.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(_lab)
    _lab.call("configure", mission, false, null, _player.call("get_camera"))

    _lab.connect("exit_requested", _on_lab_exit_requested)
    _lab.connect("ar_requested", _on_ar_requested)
    _lab.connect("mastery_completed", _on_mastery_completed)

    _hud = _lab.get("_hud") as Control
    if _hud != null:
        _hud.connect("prediction_locked", _on_prediction_locked)
        _hud.connect("run_requested", _on_hud_run_requested)


func _mount_sense_layer() -> void:
    var mount := get_node_or_null("SenseLayer") as Node3D
    if mount == null:
        push_error("Stable SenseLayer mount is missing from scenes/main.tscn.")
        return
    _sense_layer = SenseScene.instantiate() as Node3D
    _sense_layer.name = "ChemistrySenseRuntime"
    mount.add_child(_sense_layer)
    _stirring = _sense_layer.get_node_or_null("StirringResistance")
    if _stirring != null:
        _stirring.call("set_liquid_thickness", 0.45)
    var apparatus := _lab.get_node_or_null("ExperimentApparatus") if is_instance_valid(_lab) else null
    var beaker := apparatus.get_node_or_null("ChemistryPrepBeaker") as RigidBody3D if apparatus != null else null
    if beaker == null:
        push_error("Chemistry Prep Beaker not found; SenseSample could not be attached.")
        return
    var sample := SenseSampleScript.new()
    sample.name = "ChemistrySenseSample"
    sample.odour_name = "Simulated training sample"
    sample.odour_description = "visual and sound cue only; no real substance"
    sample.odour_caption = "Simulated cue only. Practise wafting from a distance; no real vapour is present."
    sample.vapour_color = Color(0.62, 0.30, 0.82, 0.5)
    sample.heat_level = 0.35
    sample.dangerous_to_sniff = true
    beaker.add_child(sample)
    if GameSignals:
        GameSignals.audio_cue_requested.emit(&"buttons", {"position": beaker.global_position, "volume_scale": 0.25})


func _build_system_menu() -> void:
    _system_menu = SystemMenuScript.new()
    _system_menu.name = "ChemistrySystemMenu"
    _system_menu.connect("control_lock_changed", _on_menu_control_lock_changed)
    _system_menu.connect("settings_changed", _apply_settings)
    _system_menu.connect("restart_requested", _restart_session)
    _system_menu.connect("teacher_report_requested", _export_teacher_report)
    add_child(_system_menu)
    _apply_settings(_system_menu.call("get_settings"))


func _build_xr_rig() -> void:
    _xr_origin = XROrigin3D.new()
    _xr_origin.name = "XROrigin"
    add_child(_xr_origin)

    _xr_camera = XRCamera3D.new()
    _xr_camera.name = "XRCamera"
    _xr_camera.position = Vector3(0.0, 1.65, 0.0)
    _xr_camera.current = false
    _xr_origin.add_child(_xr_camera)

    _xr_viewport = SubViewport.new()
    _xr_viewport.name = "Viewport"
    _xr_viewport.size = XR_VIEWPORT_SIZE
    _xr_viewport.disable_3d = true
    _xr_viewport.transparent_bg = true
    _xr_viewport.gui_embed_subwindows = true
    _xr_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS

    _xr_screen = Node3D.new()
    _xr_screen.name = "XRWorldSpaceInterface"
    _xr_screen.position = Vector3(-1.1, 1.5, -1.25)
    _xr_origin.add_child(_xr_screen)
    _xr_screen.add_child(_xr_viewport)

    var screen_mesh := MeshInstance3D.new()
    screen_mesh.name = "ScreenMesh"
    var quad := QuadMesh.new()
    quad.size = XR_SCREEN_SIZE
    screen_mesh.mesh = quad
    var panel_material := StandardMaterial3D.new()
    panel_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    panel_material.cull_mode = BaseMaterial3D.CULL_DISABLED
    panel_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
    panel_material.albedo_texture = _xr_viewport.get_texture()
    screen_mesh.material_override = panel_material
    _xr_screen.add_child(screen_mesh)

    _xr_screen_body = StaticBody3D.new()
    _xr_screen_body.name = "UIHitTarget"
    _xr_screen_body.collision_layer = 1
    _xr_screen_body.collision_mask = 0
    _xr_screen.add_child(_xr_screen_body)
    var screen_collision := CollisionShape3D.new()
    var screen_shape := BoxShape3D.new()
    screen_shape.size = Vector3(XR_SCREEN_SIZE.x, XR_SCREEN_SIZE.y, 0.02)
    screen_collision.shape = screen_shape
    _xr_screen_body.add_child(screen_collision)
    _xr_screen.visible = false

    var left_controller := _build_controller(&"left_hand", "LeftHand")
    var right_controller := _build_controller(&"right_hand", "RightHand")
    _build_controller_tools(left_controller, false)
    _build_controller_tools(right_controller, true)


func _build_controller(tracker_name: StringName, node_name: String) -> XRController3D:
    var controller := XRController3D.new()
    controller.name = node_name
    controller.tracker = tracker_name
    controller.add_to_group("rigor_xr_controller_" + str(tracker_name))
    controller.button_pressed.connect(_on_xr_button_pressed.bind(tracker_name))
    var virtual_hand := Node3D.new()
    virtual_hand.name = "RIGORVirtualHand"
    var palm := MeshInstance3D.new()
    var palm_mesh := SphereMesh.new()
    palm_mesh.radius = 0.065
    palm_mesh.height = 0.13
    palm.mesh = palm_mesh
    var glove := StandardMaterial3D.new()
    glove.albedo_color = Color("#1765B6")
    glove.roughness = 0.62
    palm.material_override = glove
    virtual_hand.add_child(palm)
    var cuff := MeshInstance3D.new()
    var cuff_mesh := CylinderMesh.new()
    cuff_mesh.top_radius = 0.045
    cuff_mesh.bottom_radius = 0.058
    cuff_mesh.height = 0.18
    cuff_mesh.radial_segments = 12
    cuff.mesh = cuff_mesh
    cuff.material_override = glove
    cuff.rotation_degrees.x = 90.0
    cuff.position.z = 0.105
    virtual_hand.add_child(cuff)
    controller.add_child(virtual_hand)
    _xr_origin.add_child(controller)

    var pointer := XRPointerScript.new()
    pointer.name = "UIFunctionPointer"
    controller.add_child(pointer)
    pointer.call("configure", _xr_viewport, _xr_screen_body, XR_SCREEN_SIZE)
    return controller


func _on_xr_button_pressed(action_name: StringName, hand: StringName) -> void:
    if hand != &"right_hand":
        return
    if action_name in [&"menu_button", &"secondary_click", &"by_button"]:
        if is_instance_valid(_system_menu):
            _system_menu.call("toggle_pause")


func _build_controller_tools(controller: XRController3D, is_right: bool) -> void:
    var teleport := XRTeleportScript.new()
    teleport.name = "RightTeleportController" if is_right else "LeftTeleportController"
    controller.add_child(teleport)
    teleport.call("configure", _xr_origin)
    teleport.connect("interact_requested", _on_world_interaction)
    teleport.connect("target_changed", _on_interaction_target_changed)


func _ensure_xr_toggle_action() -> void:
    if InputMap.has_action("rigor_toggle_xr"):
        return
    InputMap.add_action("rigor_toggle_xr")
    var event := InputEventKey.new()
    event.keycode = KEY_F8
    InputMap.action_add_event("rigor_toggle_xr", event)


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey:
        var key_event := event as InputEventKey
        if key_event.pressed and not key_event.echo and key_event.keycode == KEY_F8:
            if _xr_enabled:
                _leave_xr_mode()
            else:
                _enter_xr_mode()
            get_viewport().set_input_as_handled()
        elif key_event.pressed and not key_event.echo and key_event.keycode == KEY_ESCAPE:
            if is_instance_valid(_system_menu):
                _system_menu.call("toggle_pause")
            get_viewport().set_input_as_handled()


func _enter_xr_mode() -> void:
    if _xr_enabled or _lab == null:
        return
    _xr_session = XRSessionScript.new()
    var result: Dictionary = _xr_session.start(get_viewport())
    if not bool(result.get("ok", false)):
        if _hud != null:
            _hud.call("show_notice", "HEADSET MODE UNAVAILABLE  /  " + str(result.get("message", "OpenXR initialisation failed.")))
        GameSignals.caption_requested.emit(&"xr_unavailable", "Headset mode is unavailable. Desktop first-person remains active.", &"important")
        return

    _xr_enabled = true
    _player.call("end_first_person")
    _player.visible = false
    _xr_origin.global_transform = Transform3D(Basis.IDENTITY, PLAYER_START)
    _xr_origin.position.y = -0.30 if _seated_mode else 0.0
    _xr_screen.visible = true
    _lab.call("set_xr_mode", true, _xr_viewport)
    if _stirring != null:
        _stirring.call("set_xr_mode", true)
    if is_instance_valid(_system_menu) and _system_menu.get_parent() != _xr_viewport:
        _system_menu.reparent(_xr_viewport, true)
    _xr_camera.current = true
    GameSignals.caption_requested.emit(&"xr_entered", "Headset mode active. Point at the floor to teleport; use the trigger to interact.", &"normal")


func _leave_xr_mode() -> void:
    if not _xr_enabled:
        return
    if _ar_enabled:
        _xr_session.disable_passthrough(get_viewport())
        _ar_enabled = false
        _lab.global_transform = _pre_ar_lab_transform
        _lab.call("set_ar_visual_mode", false)
    _lab.call("set_xr_mode", false, _xr_viewport)
    if _stirring != null:
        _stirring.call("set_xr_mode", false)
    if is_instance_valid(_system_menu) and _system_menu.get_parent() != self:
        _system_menu.reparent(self, true)
    _xr_session.stop(get_viewport())
    _xr_enabled = false
    _xr_screen.visible = false
    _player.visible = true
    _player.call("place_at", PLAYER_START, PLAYER_FORWARD)
    _player.call("begin_first_person")


func _on_interaction_target_changed(target: Object) -> void:
    if not is_instance_valid(_lab):
        return
    var prompt := ""
    if target != null:
        prompt = str(_lab.call("get_interaction_prompt", target))
    _lab.call("set_interaction_prompt", prompt)


func _on_world_interaction(target: Object) -> void:
    if target != null and is_instance_valid(_lab):
        _lab.call("interact_with", target)


func _on_run_model_requested() -> void:
    if is_instance_valid(_hud) and _hud.has_method("_on_run_experiment"):
        _hud.call("_on_run_experiment")
    elif is_instance_valid(_lab):
        _lab.call("run_current_experiment")


func _on_prediction_locked(mission_id: StringName, prediction: Dictionary) -> void:
    GameSignals.prediction_committed.emit(mission_id, prediction.duplicate(true))


func _on_hud_run_requested(mission_id: StringName, parameters: Dictionary) -> void:
    _run_sequence += 1
    var run_id := _run_sequence
    var snapshot := parameters.duplicate(true)
    GameSignals.experiment_run_started.emit(run_id, mission_id, snapshot)
    call_deferred("_emit_experiment_result", run_id, mission_id, snapshot)


func _emit_experiment_result(run_id: int, mission_id: StringName, parameters: Dictionary) -> void:
    if not is_instance_valid(_lab):
        return
    var result: Dictionary = _lab.get("_last_result")
    if result.is_empty():
        return
    GameSignals.experiment_run_completed.emit(run_id, mission_id, result.duplicate(true))


func _on_mastery_completed(mission_id: StringName, score: float, evidence: Dictionary) -> void:
    GameSignals.mastery_completed.emit(score, evidence.duplicate(true))
    var saved: Dictionary = LearningProgressScript.record_completion(mission_id, score, evidence)
    if bool(saved.get("ok", false)):
        _lab.call("set_wing_powered", mission_id, true)
        GameSignals.power_restored.emit(evidence.duplicate(true))
        GameSignals.caption_requested.emit(&"power_restored", "Chemistry Wing power restored. Your evidence is saved on this device.", &"important")
    elif _hud != null:
        _hud.call("show_notice", "MASTERY COMPLETE  /  LOCAL SAVE COULD NOT BE WRITTEN")


func _on_ar_requested() -> void:
    if not _xr_enabled or _xr_session == null:
        if _hud != null:
            _hud.call("show_notice", "PASSTHROUGH REQUIRES AN ACTIVE OPENXR HEADSET SESSION.")
        return
    if _ar_enabled:
        _xr_session.disable_passthrough(get_viewport())
        _lab.global_transform = _pre_ar_lab_transform
        _lab.call("set_ar_visual_mode", false)
        _ar_enabled = false
        return

    var result: Dictionary = _xr_session.enable_passthrough(get_viewport())
    if not bool(result.get("ok", false)):
        if _hud != null:
            _hud.call("show_notice", "PASSTHROUGH UNAVAILABLE  /  " + str(result.get("message", "Runtime capability not available.")))
        return

    _pre_ar_lab_transform = _lab.global_transform
    var forward := -_xr_camera.global_transform.basis.z
    forward.y = 0.0
    if forward.length_squared() < 0.0001:
        forward = Vector3(0.0, 0.0, -1.0)
    forward = forward.normalized()
    var overlay_position := _xr_camera.global_position + forward * 1.45
    overlay_position.y = _xr_camera.global_position.y - 0.35
    var yaw := atan2(-forward.x, -forward.z)
    _lab.global_transform = Transform3D(Basis(Vector3.UP, yaw), overlay_position)
    _lab.call("set_ar_visual_mode", true)
    _ar_enabled = true


func _on_menu_control_lock_changed(locked: bool) -> void:
    if not is_instance_valid(_player):
        return
    if locked:
        _player.call("set_control_enabled", false)
    else:
        _player.call("begin_first_person")


func _apply_settings(settings: Dictionary) -> void:
    var audio := get_node_or_null("/root/AudioManager")
    if audio != null:
        audio.call("set_music_volume", float(settings.get("music", 0.65)))
        audio.call("set_sfx_volume", float(settings.get("sfx", 0.8)))
        audio.call("set_ambience_volume", float(settings.get("ambience", 0.45)))
    var senses := get_node_or_null("/root/SenseManager")
    if senses != null:
        senses.call("set_captions_enabled", bool(settings.get("captions", true)))
    _seated_mode = bool(settings.get("seated_mode", false))
    if is_instance_valid(_player):
        _player.call("set_seated_mode", _seated_mode)
        if _player.has_method("set_hand_smoothing_enabled"):
            _player.call("set_hand_smoothing_enabled", bool(settings.get("hand_smoothing", true)))
    if _xr_origin != null:
        _xr_origin.position.y = -0.30 if _seated_mode else 0.0
    if _stirring != null:
        _stirring.call("set_enabled", bool(settings.get("hand_smoothing", true)))
        _stirring.call("set_xr_mode", _xr_enabled)


func _export_teacher_report() -> void:
    var report: Dictionary = LearningProgressScript.export_teacher_report()
    if is_instance_valid(_system_menu):
        if bool(report.get("ok", false)):
            _system_menu.call("show_notice", "TEACHER REPORT EXPORTED\n" + str(report.get("csv_path", "")) + "\n" + str(report.get("html_path", "")))
        else:
            _system_menu.call("show_notice", "REPORT EXPORT FAILED\n" + str(report.get("message", "Unknown file error.")))


func _restart_session() -> void:
    get_tree().paused = false
    get_tree().reload_current_scene()


func _on_lab_exit_requested() -> void:
    GameSignals.lab_exit_requested.emit()
    if _xr_enabled:
        _leave_xr_mode()
    get_tree().quit()


func _exit_tree() -> void:
    if _ar_enabled and _xr_session != null:
        _xr_session.disable_passthrough(get_viewport())
    if _xr_enabled and _xr_session != null:
        _xr_session.stop(get_viewport())
