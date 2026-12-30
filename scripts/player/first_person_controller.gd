extends CharacterBody3D
class_name RigorFirstPersonController

signal interact_target_changed(target: Object)
signal interact_requested(target: Object)

@export_group("Movement")
@export_range(1.0, 5.0, 0.1) var walk_speed := 2.6
@export_range(2.0, 7.0, 0.1) var sprint_speed := 3.7
@export_range(2.0, 24.0, 0.5) var acceleration := 9.5
@export_range(4.0, 30.0, 0.5) var braking := 18.5
@export_range(0.0, 1.0, 0.05) var air_control := 0.28
@export var jump_velocity := 4.0

@export_group("Camera")
@export_range(0.0005, 0.004, 0.0001) var mouse_sensitivity := 0.0014
@export_range(0.0, 0.03, 0.001) var camera_bob_amount := 0.004
@export_range(65.0, 100.0, 1.0) var camera_base_fov := 78.0
@export_range(65.0, 100.0, 1.0) var camera_sprint_fov := 80.0

@export_group("Interaction")
@export var interaction_distance := 3.6
@export var held_spring_strength := 30.0
@export var held_spring_damping := 10.0
@export var held_force_limit := 36.0
@export var held_local_offset := Vector3(0.18, -0.18, -0.68)

var _camera: Camera3D
var _interaction_ray: RayCast3D
var _control_enabled := true
var _look_enabled := true
var _last_interaction_target: Object
# Also exposed for the lab environment's mouse-wheel stopcock interaction path.
var _look_target: Object
var _gravity := 9.8
var _pitch := -0.025
var _left_hand: Node3D
var _right_hand: Node3D
var _hands_motion_root: Node3D
var _left_hand_tween: Tween
var _right_hand_tween: Tween
var _head_bob_time := 0.0
var _landing_recoil := 0.0
var _was_on_floor := false
var _has_floor_sample := false
var _camera_rest_position := Vector3(0.0, 1.68, 0.0)
var _held_body: RigidBody3D
var _held_collision_layer := 0
var _held_collision_mask := 0
var _held_original_gravity_scale := 1.0
var _held_original_linear_damp := 0.0
var _held_original_can_sleep := true
var _held_original_freeze := false
var _seated_mode := false
var _hand_smoothing_enabled := true


func _ready() -> void:
    floor_snap_length = 0.30
    floor_max_angle = deg_to_rad(48.0)
    floor_stop_on_slope = true
    motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
    _gravity = float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
    _ensure_input_actions()

    var capsule := CollisionShape3D.new()
    capsule.name = "BodyCollider"
    var shape := CapsuleShape3D.new()
    shape.radius = 0.32
    shape.height = 1.76
    capsule.shape = shape
    capsule.position.y = 0.88
    # Layer 1 = world, layer 2 = interaction-only targets, layer 3 = movable props.
    # This keeps invisible interaction hitboxes from physically blocking the player.
    collision_layer = 1
    collision_mask = 5
    add_child(capsule)

    _camera = Camera3D.new()
    _camera.name = "FirstPersonCamera"
    _camera.position = _camera_rest_position
    _camera.current = true
    _camera.fov = camera_base_fov
    _camera.near = 0.045
    _camera.far = 140.0
    add_child(_camera)

    _interaction_ray = RayCast3D.new()
    _interaction_ray.name = "HandReachRay"
    _interaction_ray.target_position = Vector3(0.0, 0.0, -interaction_distance)
    _interaction_ray.collision_mask = 7 # World occlusion + interaction targets + movable props.
    _interaction_ray.collide_with_areas = true
    _interaction_ray.collide_with_bodies = true
    _interaction_ray.enabled = true
    _camera.add_child(_interaction_ray)

    _hands_motion_root = Node3D.new()
    _hands_motion_root.name = "HandsMotionRoot"
    _camera.add_child(_hands_motion_root)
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
        if is_instance_valid(_held_body):
            _release_held_body(false)
        velocity = Vector3.ZERO
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _set_interaction_target(null)


func begin_first_person() -> void:
    collision_layer = 1
    collision_mask = 5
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
    # The hidden desktop capsule must not block physical props in OpenXR mode.
    collision_layer = 0
    collision_mask = 0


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

    var grounded_before_move := is_on_floor()
    if not grounded_before_move:
        velocity.y -= _gravity * delta
    elif Input.is_action_just_pressed("rigor_jump"):
        velocity.y = jump_velocity
    elif velocity.y < 0.0:
        velocity.y = -0.35

    var focus_owner := get_viewport().gui_get_focus_owner()
    var typing := focus_owner is LineEdit or focus_owner is TextEdit
    var input_vector := Vector2.ZERO
    if not typing:
        input_vector = Input.get_vector("rigor_move_left", "rigor_move_right", "rigor_move_forward", "rigor_move_back")
        # Keep a physical-key fallback for keyboard layouts and imported projects
        # whose InputMap was edited outside the game.
        if input_vector.length_squared() < 0.001:
            input_vector.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
            input_vector.y = float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
            input_vector = input_vector.limit_length(1.0)

    var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
    var world_direction := global_basis * local_direction
    world_direction.y = 0.0
    if world_direction.length_squared() > 0.0001:
        world_direction = world_direction.normalized()
    else:
        world_direction = Vector3.ZERO

    var sprinting := not typing and Input.is_action_pressed("rigor_sprint") and input_vector.length_squared() > 0.01
    var target_speed := sprint_speed if sprinting else walk_speed
    var target_horizontal := world_direction * target_speed
    var current_horizontal := Vector3(velocity.x, 0.0, velocity.z)
    var rate := acceleration if world_direction.length_squared() > 0.001 else braking
    if not grounded_before_move:
        rate *= air_control
    current_horizontal = current_horizontal.move_toward(target_horizontal, rate * delta)
    velocity.x = current_horizontal.x
    velocity.z = current_horizontal.z

    move_and_slide()

    var grounded_after_move := is_on_floor()
    if _has_floor_sample and not _was_on_floor and grounded_after_move:
        _landing_recoil = -0.045
    _was_on_floor = grounded_after_move
    _has_floor_sample = true
    _update_camera_motion(delta, input_vector, sprinting)
    _drive_held_body()

    _interaction_ray.force_raycast_update()
    var target: Object = null
    if _interaction_ray.is_colliding():
        var collider := _interaction_ray.get_collider()
        if collider is Node:
            var collider_node := collider as Node
            if collider_node.is_in_group("rigor_interactable") or collider_node.is_in_group("rigor_grabbable"):
                target = collider
    _set_interaction_target(target)

    if not typing and Input.is_action_just_pressed("rigor_interact") and target != null:
        _use_hand(target, false)

    if not typing and Input.is_action_just_pressed("rigor_grab"):
        if is_instance_valid(_held_body):
            _release_held_body(false)
        elif target is RigidBody3D and (target as Node).is_in_group("rigor_grabbable"):
            _grab_body(target as RigidBody3D)

    if not typing and Input.is_action_just_pressed("rigor_throw") and is_instance_valid(_held_body):
        _release_held_body(true)


func _input(event: InputEvent) -> void:
    if not _control_enabled or not _look_enabled:
        return

    if event is InputEventMouseButton:
        var mouse_event := event as InputEventMouseButton
        if mouse_event.pressed and mouse_event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
            if _step_aimed_stopcock():
                get_viewport().set_input_as_handled()
                return
        if mouse_event.button_index == MOUSE_BUTTON_RIGHT and mouse_event.pressed:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
        elif mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
            if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
                _interaction_ray.force_raycast_update()
                if _interaction_ray.is_colliding():
                    var collider := _interaction_ray.get_collider()
                    if collider is Node:
                        var collider_node := collider as Node
                        if collider_node.is_in_group("rigor_interactable") or collider_node.is_in_group("rigor_grabbable"):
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
    # E / mouse click always performs the object's authored lab interaction.
    # F is reserved for picking up and releasing a grabbable rigid body.
    interact_requested.emit(target)
    _animate_hand(right_hand)


func _grab_body(body: RigidBody3D) -> void:
    if not is_instance_valid(body) or is_instance_valid(_held_body):
        return
    if not body.is_inside_tree() or body == self:
        return

    _held_body = body
    _held_collision_layer = body.collision_layer
    _held_collision_mask = body.collision_mask
    _held_original_gravity_scale = body.gravity_scale
    _held_original_linear_damp = body.linear_damp
    _held_original_can_sleep = body.can_sleep
    _held_original_freeze = body.freeze

    # Keep the body in the world and retain its collision shapes. A damped
    # spring moves it toward the hand socket, so benches, walls and other props
    # still constrain it instead of making it a ghost parented to the camera.
    body.freeze = false
    body.gravity_scale = 0.0
    body.linear_damp = maxf(body.linear_damp, 2.8)
    body.can_sleep = false
    body.sleeping = false
    body.linear_velocity *= 0.20
    body.angular_velocity *= 0.25
    body.add_collision_exception_with(self)
    if body.name == "TitrationFlask":
        var mission := get_tree().get_first_node_in_group("rigor_titration_mission")
        if mission != null and mission.has_method("on_flask_grabbed"):
            mission.call("on_flask_grabbed", body)

    if GameSignals:
        GameSignals.audio_cue_requested.emit(&"glass_pickup", {"position": body.global_position, "volume_scale": 0.45})
    _animate_hand(true)


func _drive_held_body() -> void:
    if not is_instance_valid(_held_body) or not is_instance_valid(_camera):
        return
    var target_position := _camera.to_global(held_local_offset)
    var position_error := target_position - _held_body.global_position
    var desired_acceleration := position_error * held_spring_strength - _held_body.linear_velocity * held_spring_damping
    var force := desired_acceleration * maxf(_held_body.mass, 0.05)
    if force.length() > held_force_limit:
        force = force.normalized() * held_force_limit
    _held_body.apply_central_force(force)


func _release_held_body(throw: bool) -> void:
    if not is_instance_valid(_held_body):
        _held_body = null
        return
    var body := _held_body
    _held_body = null

    body.remove_collision_exception_with(self)
    body.gravity_scale = _held_original_gravity_scale
    body.linear_damp = _held_original_linear_damp
    body.can_sleep = _held_original_can_sleep
    body.collision_layer = _held_collision_layer
    body.collision_mask = _held_collision_mask

    # A parked instrument is frozen only while resting on its authored bench spot.
    # Once picked up, release must return it to live physics; restoring its old
    # frozen flag here would suspend it in mid-air at the hand socket.
    var snapped := false
    if body.name == "TitrationFlask":
        var mission := get_tree().get_first_node_in_group("rigor_titration_mission")
        if mission != null and mission.has_method("on_flask_released"):
            snapped = bool(mission.call("on_flask_released", body, not throw))
    if not snapped:
        body.freeze = false
        body.sleeping = false

    if GameSignals:
        GameSignals.audio_cue_requested.emit(&"setdown", {"position": body.global_position, "volume_scale": 0.35})
    if throw and not snapped:
        var launch_direction := -_camera.global_basis.z
        # A deliberate, predictable toss; it does not inherit spring momentum.
        body.linear_velocity = launch_direction * 2.8 + Vector3.UP * 0.45
        body.angular_velocity = body.angular_velocity.limit_length(1.8)
    elif not snapped and _held_original_freeze:
        # A previously parked tool starts falling cleanly from the release point.
        body.linear_velocity = Vector3.ZERO
        body.angular_velocity = Vector3.ZERO
    elif not snapped:
        # Let go cleanly instead of preserving an accidental spring launch.
        body.linear_velocity = body.linear_velocity.limit_length(0.75)
        body.angular_velocity = body.angular_velocity.limit_length(1.25)


func _set_interaction_target(target: Object) -> void:
    if target == _last_interaction_target:
        return
    _last_interaction_target = target
    _look_target = target
    interact_target_changed.emit(target)


func _build_hands() -> void:
    _left_hand = _make_hand("LeftReachHand", -1.0)
    _right_hand = _make_hand("RightReachHand", 1.0)


func _make_hand(hand_name: String, side: float) -> Node3D:
    var hand := Node3D.new()
    hand.name = hand_name
    hand.position = Vector3(side * 0.31, -0.45, -0.60)
    hand.scale = Vector3.ONE * 0.84
    hand.rotation_degrees = Vector3(-3.0, side * -4.0, side * -2.0)
    _hands_motion_root.add_child(hand)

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

    var tween: Tween
    if right_hand:
        if is_instance_valid(_right_hand_tween):
            _right_hand_tween.kill()
        _right_hand_tween = create_tween()
        tween = _right_hand_tween
    else:
        if is_instance_valid(_left_hand_tween):
            _left_hand_tween.kill()
        _left_hand_tween = create_tween()
        tween = _left_hand_tween

    # Each hand has its own animation timeline. A two-handed action no longer
    # kills the opposite hand's reach halfway through.
    var rest := Vector3(0.31 if right_hand else -0.31, -0.45, -0.60)
    var reach := Vector3(0.24 if right_hand else -0.24, -0.36, -0.78)
    tween.set_parallel(false)
    tween.tween_property(hand, "position", reach, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    for finger_index in range(4):
        var finger_rig := hand.get_node_or_null("GloveFingerRig_%02d" % finger_index) as Node3D
        if finger_rig != null:
            tween.parallel().tween_property(finger_rig, "rotation:x", -0.30, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    var thumb_rig := hand.get_node_or_null("GloveThumbRig") as Node3D
    if thumb_rig != null:
        tween.parallel().tween_property(thumb_rig, "rotation:z", -0.22 if right_hand else 0.22, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_interval(0.035)
    tween.tween_property(hand, "position", rest, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    for finger_index in range(4):
        var finger_rig := hand.get_node_or_null("GloveFingerRig_%02d" % finger_index) as Node3D
        if finger_rig != null:
            tween.parallel().tween_property(finger_rig, "rotation", Vector3.ZERO, 0.21).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    if thumb_rig != null:
        tween.parallel().tween_property(thumb_rig, "rotation", Vector3.ZERO, 0.21).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _update_camera_motion(delta: float, input_vector: Vector2, sprinting: bool) -> void:
    if not is_instance_valid(_camera):
        return

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    var moving := is_on_floor() and horizontal_speed > 0.12
    var speed_factor := clampf(horizontal_speed / maxf(sprint_speed, 0.01), 0.0, 1.0)
    var bob_x := 0.0
    var bob_y := 0.0
    if moving:
        var cadence := lerpf(7.2, 9.4, speed_factor)
        _head_bob_time += delta * cadence
        bob_x = sin(_head_bob_time) * 0.0045 * speed_factor
        bob_y = sin(_head_bob_time * 0.5) * camera_bob_amount * speed_factor

    _landing_recoil = move_toward(_landing_recoil, 0.0, delta * 0.34)
    var target_position := _camera_rest_position + Vector3(bob_x, bob_y + _landing_recoil, 0.0)
    var follow := 1.0 - exp(-13.0 * delta)
    _camera.position = _camera.position.lerp(target_position, follow)

    var target_roll := -input_vector.x * 0.007 * speed_factor
    _camera.rotation.z = lerp_angle(_camera.rotation.z, target_roll, 1.0 - exp(-7.0 * delta))
    var target_fov := camera_sprint_fov if sprinting else camera_base_fov
    _camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-5.0 * delta))

    # Hands sit on a separate soft-follow pivot: sleeves lag slightly behind
    # turns and locomotion without adding jitter to the camera itself.
    if is_instance_valid(_hands_motion_root):
        var hand_sway := Vector3.ZERO
        var hand_tilt := Vector3.ZERO
        if _hand_smoothing_enabled:
            hand_sway = Vector3(
                -input_vector.x * 0.012 * speed_factor,
                -bob_y * 0.35 - (0.006 if sprinting else 0.0),
                sin(_head_bob_time * 0.5) * 0.004 * speed_factor
            )
            hand_tilt = Vector3(input_vector.y * 0.010, -input_vector.x * 0.012, target_roll * 0.45)
        var hand_follow := 1.0 - exp(-9.0 * delta)
        _hands_motion_root.position = _hands_motion_root.position.lerp(hand_sway, hand_follow)
        _hands_motion_root.rotation = _hands_motion_root.rotation.lerp(hand_tilt, hand_follow)


func _ensure_input_actions() -> void:
    _add_key_action("rigor_move_forward", KEY_W)
    _add_key_action("rigor_move_back", KEY_S)
    _add_key_action("rigor_move_left", KEY_A)
    _add_key_action("rigor_move_right", KEY_D)
    _add_key_action("rigor_sprint", KEY_SHIFT)
    _add_key_action("rigor_jump", KEY_SPACE)
    _add_key_action("rigor_interact", KEY_E)
    _add_key_action("rigor_grab", KEY_F)
    _add_key_action("rigor_throw", KEY_G)


func _add_key_action(action_name: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for existing: InputEvent in InputMap.action_get_events(action_name):
        if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
            return
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    InputMap.action_add_event(action_name, event)


func _step_aimed_stopcock() -> bool:
    if _interaction_ray == null:
        return false
    _interaction_ray.force_raycast_update()
    if not _interaction_ray.is_colliding():
        return false
    var target := _interaction_ray.get_collider()
    if not (target is Node):
        return false
    var node := target as Node
    if str(node.get_meta("rigor_station_action", "")) != "stopcock_rotate":
        return false
    _use_hand(node, true)
    return true
