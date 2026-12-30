extends CharacterBody3D
class_name RigorFirstPersonController

signal interact_target_changed(target: Object)
signal interact_requested(target: Object)
signal mission_library_requested
signal field_guide_requested
signal run_requested
signal waft_requested

@export var walk_speed := 3.8
@export var sprint_speed := 5.8
@export var acceleration := 18.0
@export var jump_velocity := 4.2
@export var mouse_sensitivity := 0.0019
@export var interaction_distance := 4.2

var _camera: Camera3D
var _interaction_ray: RayCast3D
var _control_enabled := true
var _look_enabled := true
var _last_interaction_target: Object
var _gravity := 9.8
var _pitch := -0.025
var _left_hand: Node3D
var _right_hand: Node3D
var _hand_tween: Tween
var _head_bob_time := 0.0
var _camera_rest_position := Vector3(0.0, 1.68, 0.0)
var _held_body: RigidBody3D
var _held_body_parent: Node
var _held_collision_layer := 0
var _held_collision_mask := 0
var _seated_mode := false
var _hand_smoothing_enabled := true


func _ready() -> void:
    floor_snap_length = 0.24
    floor_max_angle = deg_to_rad(48.0)
    floor_stop_on_slope = true
    _ensure_input_actions()

    var capsule := CollisionShape3D.new()
    capsule.name = "BodyCollider"
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.76
    capsule.shape = shape
    capsule.position.y = 0.88
    collision_layer = 1
    collision_mask = 3
    add_child(capsule)

    _camera = Camera3D.new()
    _camera.name = "FirstPersonCamera"
    _camera.position = _camera_rest_position
    _camera.current = true
    _camera.fov = 86.0
    _camera.near = 0.045
    _camera.far = 140.0
    add_child(_camera)

    _interaction_ray = RayCast3D.new()
    _interaction_ray.name = "HandReachRay"
    _interaction_ray.target_position = Vector3(0.0, 0.0, -interaction_distance)
    _interaction_ray.collision_mask = 2
    _interaction_ray.collide_with_areas = true
    _interaction_ray.collide_with_bodies = true
    _interaction_ray.enabled = true
    _camera.add_child(_interaction_ray)

    _build_hands()
    add_to_group("rigor_player")


func set_seated_mode(enabled: bool) -> void:
    _seated_mode = enabled
    _camera_rest_position.y = 1.24 if enabled else 1.68
    var body_collider := get_node_or_null("BodyCollider") as CollisionShape3D
    if body_collider != null:
        var capsule := body_collider.shape as CapsuleShape3D
        if capsule != null:
            capsule.height = 1.42 if enabled else 1.76
            body_collider.position.y = capsule.height * 0.5
    if is_instance_valid(_camera):
        _camera.position = _camera_rest_position


func set_hand_smoothing_enabled(enabled: bool) -> void:
    _hand_smoothing_enabled = enabled


func get_right_hand_global_position() -> Vector3:
    return _right_hand.global_position if is_instance_valid(_right_hand) else global_position


func set_right_hand_global_position(position: Vector3) -> void:
    if not _hand_smoothing_enabled or not is_instance_valid(_right_hand):
        return
    _right_hand.global_position = position


func get_camera() -> Camera3D:
    return _camera


func set_control_enabled(enabled: bool) -> void:
    _control_enabled = enabled
    set_physics_process(enabled)
    if not enabled:
        velocity = Vector3.ZERO
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _set_interaction_target(null)


func begin_first_person() -> void:
    visible = true
    set_control_enabled(true)
    if is_instance_valid(_camera):
        _camera.current = true
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func end_first_person() -> void:
    if is_instance_valid(_held_body):
        _release_held_body(false)
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    set_control_enabled(false)


func is_control_enabled() -> bool:
    return _control_enabled


func place_at(position: Vector3, facing: Vector3 = Vector3(0.0, 0.0, -1.0)) -> void:
    global_position = position
    var flat_facing := Vector3(facing.x, 0.0, facing.z)
    if flat_facing.length_squared() > 0.0001:
        flat_facing = flat_facing.normalized()
        rotation.y = atan2(-flat_facing.x, -flat_facing.z)
    _pitch = -0.025
    if is_instance_valid(_camera):
        _camera.rotation.x = _pitch
        _camera.position = _camera_rest_position
        _camera.current = true
    velocity = Vector3.ZERO
    _head_bob_time = 0.0
    reset_physics_interpolation()


func _physics_process(delta: float) -> void:
    if not _control_enabled:
        return

    if not is_on_floor():
        velocity.y -= _gravity * delta
    elif Input.is_action_just_pressed("rigor_jump"):
        velocity.y = jump_velocity
    else:
        velocity.y = minf(velocity.y, 0.0)

    var focus_owner := get_viewport().gui_get_focus_owner()
    var typing := focus_owner is LineEdit or focus_owner is TextEdit
    var input_vector := Vector2.ZERO
    if not typing:
        input_vector = Input.get_vector("rigor_move_left", "rigor_move_right", "rigor_move_forward", "rigor_move_back")
        # Physical-key fallback keeps movement reliable if a saved InputMap is
        # missing or a keyboard layout does not expose the expected action.
        if input_vector.length_squared() < 0.001:
            input_vector.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
            input_vector.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
            input_vector = input_vector.limit_length(1.0)

    var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
    var world_direction := (global_basis * local_direction).normalized()
    var speed := sprint_speed if Input.is_action_pressed("rigor_sprint") else walk_speed
    var target_velocity := world_direction * speed
    velocity.x = move_toward(velocity.x, target_velocity.x, acceleration * delta)
    velocity.z = move_toward(velocity.z, target_velocity.z, acceleration * delta)
    if world_direction.length_squared() < 0.001:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    move_and_slide()
    _update_head_bob(delta, input_vector)

    _interaction_ray.force_raycast_update()
    var target: Object = null
    if _interaction_ray.is_colliding():
        var collider := _interaction_ray.get_collider()
        if collider is Node and (collider as Node).is_in_group("rigor_interactable"):
            target = collider
    _set_interaction_target(target)

    if not typing and Input.is_action_just_pressed("rigor_interact") and target != null:
        _use_hand(target, false)

    if not typing and Input.is_action_just_pressed("rigor_mission_library"):
        mission_library_requested.emit()
    if not typing and Input.is_action_just_pressed("rigor_field_guide"):
        field_guide_requested.emit()
    if not typing and Input.is_action_just_pressed("rigor_grab"):
        if is_instance_valid(_held_body):
            _release_held_body(true)
        elif target is RigidBody3D and (target as Node).is_in_group("rigor_grabbable"):
            _grab_body(target as RigidBody3D)
    if not typing and Input.is_action_just_pressed("rigor_run_model"):
        run_requested.emit()
    if not typing and Input.is_action_just_pressed("rigor_waft") and target != null:
        var sample := (target as Node).find_child("ChemistrySenseSample", true, false)
        if sample != null and sample.has_method("interact_waft"):
            sample.call("interact_waft")
            waft_requested.emit()


func _input(event: InputEvent) -> void:
    if not _control_enabled or not _look_enabled:
        return

    if event is InputEventMouseButton:
        var mouse_event := event as InputEventMouseButton
        if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
        elif mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
            if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
                _interaction_ray.force_raycast_update()
                if _interaction_ray.is_colliding():
                    var collider := _interaction_ray.get_collider()
                    if collider is Node and (collider as Node).is_in_group("rigor_interactable"):
                        _use_hand(collider, true)

    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
        var motion := event as InputEventMouseMotion
        if is_instance_valid(_held_body) and Input.is_key_pressed(KEY_N):
            # Hold N while moving the mouse to tilt a grabbed beaker or rotate
            # an instrument. Camera look is intentionally paused during tilt.
            _held_body.rotate_object_local(Vector3.UP, -motion.relative.x * mouse_sensitivity)
            _held_body.rotate_object_local(Vector3.RIGHT, -motion.relative.y * mouse_sensitivity)
        else:
            rotation.y -= motion.relative.x * mouse_sensitivity
            _pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, deg_to_rad(-82.0), deg_to_rad(78.0))
            _camera.rotation.x = _pitch


func _use_hand(target: Object, right_hand: bool) -> void:
    if target == null:
        return
    if target is RigidBody3D and (target as Node).is_in_group("rigor_grabbable"):
        _grab_body(target as RigidBody3D)
        _animate_hand(right_hand)
        return
    interact_requested.emit(target)
    _animate_hand(right_hand)


func _grab_body(body: RigidBody3D) -> void:
    if not is_instance_valid(body) or is_instance_valid(_held_body):
        return
    _held_body = body
    _held_body_parent = body.get_parent()
    _held_collision_layer = body.collision_layer
    _held_collision_mask = body.collision_mask
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    body.freeze = true
    if GameSignals:
        GameSignals.audio_cue_requested.emit(&"glass_pickup", {"position": body.global_position, "volume_scale": 0.45})
    body.collision_layer = 0
    body.collision_mask = 0
    body.reparent(_camera, true)
    body.position = Vector3(0.28, -0.26, -0.92)
    body.rotation = Vector3.ZERO
    _animate_hand(true)


func _release_held_body(throw: bool) -> void:
    if not is_instance_valid(_held_body):
        _held_body = null
        _held_body_parent = null
        return
    var body := _held_body
    var parent := _held_body_parent
    _held_body = null
    _held_body_parent = null
    if is_instance_valid(parent):
        body.reparent(parent, true)
    else:
        body.reparent(get_tree().current_scene, true)
    body.collision_layer = _held_collision_layer
    body.collision_mask = _held_collision_mask
    body.freeze = false
    body.sleeping = false
    if GameSignals:
        GameSignals.audio_cue_requested.emit(&"setdown", {"position": body.global_position, "volume_scale": 0.35})
    body.linear_velocity = Vector3.ZERO
    body.angular_velocity = Vector3.ZERO
    if throw:
        var launch_direction := -_camera.global_basis.z
        body.apply_central_impulse(launch_direction * 6.5 + Vector3.UP * 1.6)


func _set_interaction_target(target: Object) -> void:
    if target == _last_interaction_target:
        return
    _last_interaction_target = target
    interact_target_changed.emit(target)


func _build_hands() -> void:
    _left_hand = _make_hand("LeftReachHand", -1.0)
    _right_hand = _make_hand("RightReachHand", 1.0)


func _make_hand(hand_name: String, side: float) -> Node3D:
    var hand := Node3D.new()
    hand.name = hand_name
    hand.position = Vector3(side * 0.34, -0.63, -0.64)
    hand.rotation_degrees = Vector3(-5.0, side * -6.0, side * -3.0)
    _camera.add_child(hand)

    var sleeve_material := StandardMaterial3D.new()
    sleeve_material.albedo_color = Color("#142B47")
    sleeve_material.roughness = 0.78
    var cuff_material := StandardMaterial3D.new()
    cuff_material.albedo_color = Color("#0B3D78")
    cuff_material.roughness = 0.58
    var glove_material := StandardMaterial3D.new()
    glove_material.albedo_color = Color("#155FC0")
    glove_material.roughness = 0.62
    var glove_highlight := StandardMaterial3D.new()
    glove_highlight.albedo_color = Color("#4B9BEB")
    glove_highlight.roughness = 0.48

    # Navy sleeve and blue reinforced cuff create a distinct laboratory glove
    # silhouette, rather than the old olive workwear hand.
    var sleeve := MeshInstance3D.new()
    sleeve.name = "WorkwearSleeve"
    var sleeve_mesh := CylinderMesh.new()
    sleeve_mesh.top_radius = 0.050
    sleeve_mesh.bottom_radius = 0.067
    sleeve_mesh.height = 0.30
    sleeve_mesh.radial_segments = 16
    sleeve.mesh = sleeve_mesh
    sleeve.material_override = sleeve_material
    sleeve.rotation_degrees.x = 90.0
    sleeve.position = Vector3(0.0, 0.0, 0.075)
    hand.add_child(sleeve)

    var cuff := MeshInstance3D.new()
    cuff.name = "ReinforcedBlueCuff"
    var cuff_mesh := CylinderMesh.new()
    cuff_mesh.top_radius = 0.068
    cuff_mesh.bottom_radius = 0.070
    cuff_mesh.height = 0.085
    cuff_mesh.radial_segments = 20
    cuff.mesh = cuff_mesh
    cuff.material_override = cuff_material
    cuff.rotation_degrees.x = 90.0
    cuff.position = Vector3(0.0, 0.0, -0.052)
    hand.add_child(cuff)

    var palm := MeshInstance3D.new()
    palm.name = "GripGlove"
    var palm_mesh := SphereMesh.new()
    palm_mesh.radius = 0.071
    palm_mesh.height = 0.128
    palm.mesh = palm_mesh
    palm.material_override = glove_material
    palm.position = Vector3(0.0, -0.005, -0.115)
    hand.add_child(palm)

    var dorsal_guard := MeshInstance3D.new()
    dorsal_guard.name = "GloveDorsalGuard"
    var guard_mesh := BoxMesh.new()
    guard_mesh.size = Vector3(0.12, 0.026, 0.095)
    dorsal_guard.mesh = guard_mesh
    dorsal_guard.material_override = cuff_material
    dorsal_guard.position = Vector3(0.0, 0.033, -0.14)
    hand.add_child(dorsal_guard)

    # Each finger is an independent pivot with a proximal capsule and a
    # highlighted knuckle. The pivots can flex together during reach/grab.
    for finger_index in range(4):
        var finger_rig := Node3D.new()
        finger_rig.name = "GloveFingerRig_%02d" % finger_index
        finger_rig.position = Vector3(-0.043 + float(finger_index) * 0.029, -0.035, -0.175)
        hand.add_child(finger_rig)

        var finger := MeshInstance3D.new()
        finger.name = "GloveFinger"
        var finger_mesh := CapsuleMesh.new()
        finger_mesh.radius = 0.015
        finger_mesh.height = 0.075
        finger.mesh = finger_mesh
        finger.material_override = glove_material
        finger.position = Vector3(0.0, -0.030, 0.0)
        finger_rig.add_child(finger)

        var knuckle := MeshInstance3D.new()
        knuckle.name = "GloveKnuckle"
        var knuckle_mesh := SphereMesh.new()
        knuckle_mesh.radius = 0.016
        knuckle_mesh.height = 0.026
        knuckle.mesh = knuckle_mesh
        knuckle.material_override = glove_highlight
        knuckle.position = Vector3(0.0, -0.005, -0.003)
        finger_rig.add_child(knuckle)

    var thumb_rig := Node3D.new()
    thumb_rig.name = "GloveThumbRig"
    thumb_rig.position = Vector3(side * -0.073, -0.035, -0.145)
    hand.add_child(thumb_rig)

    var thumb := MeshInstance3D.new()
    thumb.name = "GloveThumb"
    var thumb_mesh := CapsuleMesh.new()
    thumb_mesh.radius = 0.018
    thumb_mesh.height = 0.077
    thumb.mesh = thumb_mesh
    thumb.material_override = glove_material
    thumb.rotation_degrees = Vector3(12.0, 0.0, side * -42.0)
    thumb.position = Vector3(0.0, -0.005, 0.0)
    thumb_rig.add_child(thumb)
    return hand


func _animate_hand(right_hand: bool) -> void:
    var hand := _right_hand if right_hand else _left_hand
    if not is_instance_valid(hand):
        return
    if is_instance_valid(_hand_tween):
        _hand_tween.kill()
    var rest := Vector3(0.34 if right_hand else -0.34, -0.63, -0.64)
    var reach := Vector3(0.22 if right_hand else -0.22, -0.42, -1.02)
    _hand_tween = create_tween()
    _hand_tween.tween_property(hand, "position", reach, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    for finger_index in range(4):
        var finger_rig := hand.get_node_or_null("GloveFingerRig_%02d" % finger_index) as Node3D
        if finger_rig != null:
            _hand_tween.parallel().tween_property(finger_rig, "rotation:x", -0.48, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    var thumb_rig := hand.get_node_or_null("GloveThumbRig") as Node3D
    if thumb_rig != null:
        _hand_tween.parallel().tween_property(thumb_rig, "rotation:z", -0.35 if right_hand else 0.35, 0.12)
    _hand_tween.tween_interval(0.05)
    _hand_tween.tween_property(hand, "position", rest, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    for finger_index in range(4):
        var finger_rig := hand.get_node_or_null("GloveFingerRig_%02d" % finger_index) as Node3D
        if finger_rig != null:
            _hand_tween.parallel().tween_property(finger_rig, "rotation", Vector3.ZERO, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if thumb_rig != null:
        _hand_tween.parallel().tween_property(thumb_rig, "rotation", Vector3.ZERO, 0.16)


func _update_head_bob(delta: float, input_vector: Vector2) -> void:
    if not is_instance_valid(_camera):
        return
    if input_vector.length_squared() > 0.01 and is_on_floor():
        var speed_factor := 1.0 if Input.is_action_pressed("rigor_sprint") else 0.72
        _head_bob_time += delta * 9.0 * speed_factor
        _camera.position.y = _camera_rest_position.y + sin(_head_bob_time) * 0.018 * speed_factor
        _camera.position.x = _camera_rest_position.x + cos(_head_bob_time * 0.5) * 0.008
    else:
        _camera.position = _camera.position.lerp(_camera_rest_position, minf(delta * 8.0, 1.0))


func _ensure_input_actions() -> void:
    _add_key_action("rigor_move_forward", KEY_W)
    _add_key_action("rigor_move_back", KEY_S)
    _add_key_action("rigor_move_left", KEY_A)
    _add_key_action("rigor_move_right", KEY_D)
    _add_key_action("rigor_sprint", KEY_SHIFT)
    _add_key_action("rigor_jump", KEY_SPACE)
    _add_key_action("rigor_interact", KEY_E)
    _add_key_action("rigor_mission_library", KEY_TAB)
    _add_key_action("rigor_field_guide", KEY_F1)
    _add_key_action("rigor_run_model", KEY_R)
    _add_key_action("rigor_grab", KEY_F)
    _add_key_action("rigor_waft", KEY_Q)


func _add_key_action(action_name: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for existing: InputEvent in InputMap.action_get_events(action_name):
        if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
            return
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    InputMap.action_add_event(action_name, event)
