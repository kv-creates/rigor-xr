extends CharacterBody3D
class_name RigorFirstPersonController

signal interact_target_changed(target: Object)
signal interact_requested(target: Object)
signal mission_library_requested
signal field_guide_requested

@export var walk_speed := 3.6
@export var sprint_speed := 5.6
@export var acceleration := 16.0
@export var jump_velocity := 4.2
@export var mouse_sensitivity := 0.0022
@export var interaction_distance := 4.5

var _camera: Camera3D
var _interaction_ray: RayCast3D
var _control_enabled := true
var _look_enabled := true
var _last_interaction_target: Object
var _gravity := 9.8
var _pitch := -0.04


func _ready() -> void:
    floor_snap_length = 0.2
    floor_max_angle = deg_to_rad(48.0)
    _ensure_input_actions()

    var capsule := CollisionShape3D.new()
    capsule.name = "BodyCollider"
    var shape := CapsuleShape3D.new()
    shape.radius = 0.34
    shape.height = 1.72
    capsule.shape = shape
    capsule.position.y = 0.86
    add_child(capsule)

    _camera = Camera3D.new()
    _camera.name = "FirstPersonCamera"
    _camera.position = Vector3(0.0, 1.57, 0.0)
    _camera.current = true
    _camera.fov = 76.0
    _camera.near = 0.06
    _camera.far = 100.0
    add_child(_camera)

    _interaction_ray = RayCast3D.new()
    _interaction_ray.name = "InteractionRay"
    _interaction_ray.target_position = Vector3(0.0, 0.0, -interaction_distance)
    _interaction_ray.collision_mask = 2
    _interaction_ray.collide_with_areas = true
    _interaction_ray.collide_with_bodies = true
    _interaction_ray.enabled = true
    _camera.add_child(_interaction_ray)

    add_to_group("rigor_player")
    _camera.current = true


func get_camera() -> Camera3D:
    return _camera


func set_control_enabled(enabled: bool) -> void:
    _control_enabled = enabled
    set_physics_process(enabled)
    if not enabled:
        velocity = Vector3.ZERO
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        _set_interaction_target(null)


func is_control_enabled() -> bool:
    return _control_enabled


func place_at(position: Vector3, facing: Vector3 = Vector3(0.0, 0.0, -1.0)) -> void:
    global_position = position
    var flat_facing := Vector3(facing.x, 0.0, facing.z)
    if flat_facing.length_squared() > 0.0001:
        flat_facing = flat_facing.normalized()
        rotation.y = atan2(-flat_facing.x, -flat_facing.z)
    _pitch = 0.0
    _camera.rotation.x = _pitch
    velocity = Vector3.ZERO
    reset_physics_interpolation()


func _physics_process(delta: float) -> void:
    if not _control_enabled:
        return

    if not is_on_floor():
        velocity.y -= _gravity * delta
    elif Input.is_action_just_pressed("rigor_jump"):
        velocity.y = jump_velocity

    var focus_owner := get_viewport().gui_get_focus_owner()
    var typing := focus_owner is LineEdit or focus_owner is TextEdit
    var input_vector := Vector2.ZERO
    if not typing:
        input_vector = Input.get_vector("rigor_move_left", "rigor_move_right", "rigor_move_forward", "rigor_move_back")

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

    _interaction_ray.force_raycast_update()
    var target: Object = null
    if _interaction_ray.is_colliding():
        var collider := _interaction_ray.get_collider()
        if collider is Node and (collider as Node).is_in_group("rigor_interactable"):
            target = collider
    _set_interaction_target(target)

    if not typing and Input.is_action_just_pressed("rigor_interact") and target != null:
        interact_requested.emit(target)

    if not typing and Input.is_action_just_pressed("rigor_mission_library"):
        mission_library_requested.emit()
    if not typing and Input.is_action_just_pressed("rigor_field_guide"):
        field_guide_requested.emit()


func _input(event: InputEvent) -> void:
    if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
        return
    if not _control_enabled or not _look_enabled:
        return
    if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if (event as InputEventMouseButton).pressed else Input.MOUSE_MODE_VISIBLE
    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
        var motion := event as InputEventMouseMotion
        rotation.y -= motion.relative.x * mouse_sensitivity
        _pitch = clampf(_pitch - motion.relative.y * mouse_sensitivity, deg_to_rad(-78.0), deg_to_rad(78.0))
        _camera.rotation.x = _pitch


func _set_interaction_target(target: Object) -> void:
    if target == _last_interaction_target:
        return
    _last_interaction_target = target
    interact_target_changed.emit(target)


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


func _add_key_action(action_name: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for existing: InputEvent in InputMap.action_get_events(action_name):
        if existing is InputEventKey and (existing as InputEventKey).physical_keycode == keycode:
            return
    var event := InputEventKey.new()
    event.physical_keycode = keycode
    InputMap.action_add_event(action_name, event)
