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


func _ready() -> void:
    _controller = get_parent() as XRController3D
    if _controller == null:
        set_process(false)
        return
    _hand_is_right = _controller.tracker == &"right_hand"

    _ray = RayCast3D.new()
    _ray.name = "WorldInteractionRay"
    _ray.target_position = Vector3(0.0, 0.0, -12.0)
    _ray.collision_mask = 3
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


func _draw_laser(end_point: Vector3) -> void:
    _laser_mesh.clear_surfaces()
    _laser_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _laser_material)
    _laser_mesh.surface_add_vertex(Vector3.ZERO)
    _laser_mesh.surface_add_vertex(end_point)
    _laser_mesh.surface_end()


func _on_button_pressed(action_name: String) -> void:
    if action_name != "trigger_click" and action_name != "trigger":
        return
    if _interactable != null:
        interact_requested.emit(_interactable)
    elif _has_teleport_point and _origin != null:
        var target := _teleport_point
        target.y = _origin.global_position.y
        _origin.global_position = target


func _exit_tree() -> void:
    if is_instance_valid(_controller) and _controller.button_pressed.is_connected(_on_button_pressed):
        _controller.button_pressed.disconnect(_on_button_pressed)
