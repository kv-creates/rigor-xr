extends Node3D
class_name RigorXRTeleportController

signal interact_requested(target: Object)
signal target_changed(target: Object)

var _controller: XRController3D
var _origin: XROrigin3D
var _ray: RayCast3D
var _laser: MeshInstance3D
var _laser_mesh: ImmediateMesh
var _laser_material: StandardMaterial3D
var _target_ring: MeshInstance3D
var _teleport_point := Vector3.ZERO
var _has_teleport_point := false
var _interactable: Object
var _last_interactable: Object
var _turn_cooldown := 0.0
var _hand_is_right := false
var _stopcock_twist_tracking := false
var _last_stopcock_roll := 0.0
const STOPCOCK_WRIST_STEP := 0.41887902047864
var _held_body: RigidBody3D
var _held_collision_layer := 0
var _held_collision_mask := 0
var _held_original_gravity_scale := 1.0
var _held_original_linear_damp := 0.0
var _held_original_angular_damp := 0.0
var _held_original_can_sleep := true
var _held_original_freeze := false
var _held_controller_relative_rotation := Quaternion.IDENTITY
const HELD_SPRING_STRENGTH := 48.0
const HELD_SPRING_DAMPING := 13.0
const HELD_FORCE_LIMIT := 90.0


func _ready() -> void:
    _controller = get_parent() as XRController3D
    if _controller == null:
        set_process(false)
        return
    _hand_is_right = _controller.tracker == &"right_hand"

    _ray = RayCast3D.new()
    _ray.name = "WorldInteractionRay"
    _ray.target_position = Vector3(0.0, 0.0, -12.0)
    _ray.collision_mask = 7 # World/teleport surfaces, interaction targets and movable props.
    _ray.collide_with_areas = true
    _ray.collide_with_bodies = true
    _ray.enabled = true
    add_child(_ray)

    _laser_mesh = ImmediateMesh.new()
    _laser_material = StandardMaterial3D.new()
    _laser_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _laser_material.albedo_color = Color("#65D9E6")
    _laser = MeshInstance3D.new()
    _laser.name = "WorldLaser"
    _laser.mesh = _laser_mesh
    _laser.material_override = _laser_material
    _laser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_laser)

    var ring := TorusMesh.new()
    ring.inner_radius = 0.27
    ring.outer_radius = 0.34
    _target_ring = MeshInstance3D.new()
    _target_ring.name = "TeleportTarget"
    _target_ring.mesh = ring
    var ring_material := StandardMaterial3D.new()
    ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    ring_material.albedo_color = Color("#6AE3B7")
    ring_material.emission_enabled = true
    ring_material.emission = Color("#6AE3B7")
    ring_material.emission_energy_multiplier = 0.6
    _target_ring.material_override = ring_material
    _target_ring.visible = false
    add_child(_target_ring)

    _controller.button_pressed.connect(_on_button_pressed)


func configure(origin: XROrigin3D) -> void:
    _origin = origin


func _physics_process(_delta: float) -> void:
    _drive_held_body()


func _process(delta: float) -> void:
    if _controller == null or _ray == null:
        return
    _turn_cooldown = maxf(0.0, _turn_cooldown - delta)
    if _hand_is_right:
        _process_snap_turn()
    _ray.force_raycast_update()

    _has_teleport_point = false
    _interactable = null
    var laser_end := _ray.target_position
    if _ray.is_colliding():
        var collider := _ray.get_collider()
        laser_end = to_local(_ray.get_collision_point())
        if collider is Node and (collider as Node).is_in_group("rigor_interactable"):
            _interactable = collider
            _laser_material.albedo_color = Color("#F2C47F")
        elif collider is Node and (collider as Node).is_in_group("rigor_teleportable"):
            _teleport_point = _ray.get_collision_point()
            _has_teleport_point = true
            _laser_material.albedo_color = Color("#6AE3B7")
    else:
        _laser_material.albedo_color = Color("#65D9E6")

    if _interactable != _last_interactable:
        _last_interactable = _interactable
        target_changed.emit(_interactable)
    if _hand_is_right:
        _process_stopcock_twist()
    _target_ring.visible = _has_teleport_point
    if _has_teleport_point:
        _target_ring.global_position = _teleport_point + Vector3.UP * 0.035
        _target_ring.global_rotation = Vector3.ZERO
    _draw_laser(laser_end)


func _process_snap_turn() -> void:
    var stick := _controller.get_vector2(&"primary")
    if absf(stick.x) < 0.72:
        return
    if _turn_cooldown > 0.0 or _origin == null:
        return
    _origin.rotate_y(deg_to_rad(-30.0 if stick.x > 0.0 else 30.0))
    _turn_cooldown = 0.32


static func stopcock_twist_exceeded(previous_roll: float, current_roll: float) -> bool:
    return RigorStopcockWristMath.twist_exceeded(previous_roll, current_roll)


func _process_stopcock_twist() -> void:
    if not (_interactable is Node) or str((_interactable as Node).get_meta("rigor_station_action", "")) != "stopcock_rotate":
        _stopcock_twist_tracking = false
        return
    var grip_held := _controller.is_button_pressed(&"grip_click") or _controller.get_float(&"grip") > 0.35
    if not grip_held:
        _stopcock_twist_tracking = false
        return
    var relative_basis := _origin.global_basis.inverse() * _controller.global_basis if _origin != null else _controller.global_basis
    var current_roll := relative_basis.get_euler().z
    if not _stopcock_twist_tracking:
        _last_stopcock_roll = current_roll
        _stopcock_twist_tracking = true
        return
    if stopcock_twist_exceeded(_last_stopcock_roll, current_roll):
        interact_requested.emit(_interactable)
        _last_stopcock_roll = current_roll


func _draw_laser(end_point: Vector3) -> void:
    _laser_mesh.clear_surfaces()
    _laser_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _laser_material)
    _laser_mesh.surface_add_vertex(Vector3.ZERO)
    _laser_mesh.surface_add_vertex(end_point)
    _laser_mesh.surface_end()


func _on_button_pressed(action_name: String) -> void:
    if action_name == "grip_click":
        if is_instance_valid(_held_body):
            _release_held_body(false)
        elif _interactable is RigidBody3D and (_interactable as Node).is_in_group("rigor_grabbable"):
            _grab_body(_interactable as RigidBody3D)
        return

    if action_name != "trigger_click" and action_name != "trigger":
        return

    if _interactable != null:
        if _interactable is RigidBody3D:
            var sample := (_interactable as Node).find_child("ChemistrySenseSample", true, false)
            if sample != null and sample.has_method("interact_waft"):
                sample.call("interact_waft")
                return
        interact_requested.emit(_interactable)
    elif _has_teleport_point and _origin != null:
        var target := _teleport_point
        target.y = _origin.global_position.y
        _origin.global_position = target


func _grab_body(body: RigidBody3D) -> void:
    if not is_instance_valid(body) or is_instance_valid(_held_body) or not body.is_inside_tree():
        return

    _held_body = body
    _held_collision_layer = body.collision_layer
    _held_collision_mask = body.collision_mask
    _held_original_gravity_scale = body.gravity_scale
    _held_original_linear_damp = body.linear_damp
    _held_original_angular_damp = body.angular_damp
    _held_original_can_sleep = body.can_sleep
    _held_original_freeze = body.freeze
    _held_controller_relative_rotation = _controller.global_basis.get_rotation_quaternion().inverse() * body.global_basis.get_rotation_quaternion()

    # Preserve the object's world body, collision shape and contacts. A damped
    # spring follows the controller instead of turning the prop into a frozen
    # child of the tracked hand.
    body.freeze = false
    body.gravity_scale = 0.0
    body.linear_damp = maxf(body.linear_damp, 2.8)
    body.angular_damp = maxf(body.angular_damp, 3.0)
    body.can_sleep = false
    body.sleeping = false
    body.linear_velocity *= 0.35
    body.angular_velocity *= 0.45
    if body.name == "TitrationFlask":
        var mission := get_tree().get_first_node_in_group("rigor_titration_mission")
        if mission != null and mission.has_method("on_flask_grabbed"):
            mission.call("on_flask_grabbed", body)

    var signals := get_node_or_null("/root/GameSignals")
    if signals != null:
        signals.audio_cue_requested.emit(&"glass_pickup", {"position": body.global_position, "volume_scale": 0.45})


func _drive_held_body() -> void:
    if not is_instance_valid(_held_body) or not is_instance_valid(_controller):
        return

    var target_position := _controller.to_global(Vector3(0.0, -0.025, -0.22))
    var position_error := target_position - _held_body.global_position
    var desired_acceleration := position_error * HELD_SPRING_STRENGTH - _held_body.linear_velocity * HELD_SPRING_DAMPING
    var force := desired_acceleration * maxf(_held_body.mass, 0.05)
    if force.length() > HELD_FORCE_LIMIT:
        force = force.normalized() * HELD_FORCE_LIMIT
    _held_body.apply_central_force(force)

    # A quaternion spring makes the object follow hand rotation without
    # teleporting its transform or bypassing collision response.
    var target_rotation := _controller.global_basis.get_rotation_quaternion() * _held_controller_relative_rotation
    var current_rotation := _held_body.global_basis.get_rotation_quaternion()
    var rotation_error := target_rotation * current_rotation.inverse()
    if rotation_error.w < 0.0:
        rotation_error = Quaternion(-rotation_error.x, -rotation_error.y, -rotation_error.z, -rotation_error.w)
    var error_axis := Vector3(rotation_error.x, rotation_error.y, rotation_error.z)
    var error_length := error_axis.length()
    if error_length > 0.0001:
        var angle := 2.0 * atan2(error_length, clampf(rotation_error.w, -1.0, 1.0))
        var angular_acceleration := error_axis / error_length * angle * 18.0 - _held_body.angular_velocity * 7.0
        var torque := angular_acceleration * maxf(_held_body.mass, 0.05)
        if torque.length() > 36.0:
            torque = torque.normalized() * 36.0
        _held_body.apply_torque(torque)


func _release_held_body(throw: bool) -> void:
    if not is_instance_valid(_held_body):
        _held_body = null
        return

    var body := _held_body
    _held_body = null
    body.gravity_scale = _held_original_gravity_scale
    body.linear_damp = _held_original_linear_damp
    body.angular_damp = _held_original_angular_damp
    body.can_sleep = _held_original_can_sleep
    body.collision_layer = _held_collision_layer
    body.collision_mask = _held_collision_mask
    body.freeze = _held_original_freeze
    var snapped := false
    if body.name == "TitrationFlask":
        var mission := get_tree().get_first_node_in_group("rigor_titration_mission")
        if mission != null and mission.has_method("on_flask_released"):
            snapped = bool(mission.call("on_flask_released", body, not throw))
    if not snapped and not body.freeze:
        body.sleeping = false

    var signals := get_node_or_null("/root/GameSignals")
    if signals != null:
        signals.audio_cue_requested.emit(&"setdown", {"position": body.global_position, "volume_scale": 0.35})
    if throw and not snapped and not body.freeze:
        var launch_direction := -_controller.global_basis.z
        body.apply_central_impulse((launch_direction * 2.4 + Vector3.UP * 0.65) * maxf(body.mass, 0.05))


func _exit_tree() -> void:
    if is_instance_valid(_held_body):
        _release_held_body(false)
    if is_instance_valid(_controller) and _controller.button_pressed.is_connected(_on_button_pressed):
        _controller.button_pressed.disconnect(_on_button_pressed)
