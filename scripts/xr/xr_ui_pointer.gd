extends Node3D
class_name RigorXRUIPointer

const SCREEN_COLLISION_MASK := 1

var _controller: XRController3D
var _ray: RayCast3D
var _line: MeshInstance3D
var _line_mesh: ImmediateMesh
var _line_material: StandardMaterial3D
var _viewport: SubViewport
var _screen_body: StaticBody3D
var _screen_size := Vector2(2.4, 1.5)
var _hovered := false
var _pressed := false
var _last_position := Vector2.ZERO


func _ready() -> void:
    _controller = get_parent() as XRController3D
    _ray = RayCast3D.new()
    _ray.name = "UIRay"
    _ray.target_position = Vector3(0.0, 0.0, -10.0)
    _ray.collision_mask = SCREEN_COLLISION_MASK
    _ray.collide_with_areas = false
    _ray.collide_with_bodies = true
    _ray.enabled = true
    add_child(_ray)

    _line_mesh = ImmediateMesh.new()
    _line_material = StandardMaterial3D.new()
    _line_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    _line_material.albedo_color = Color("#66D9E8")
    _line = MeshInstance3D.new()
    _line.name = "Laser"
    _line.mesh = _line_mesh
    _line.material_override = _line_material
    _line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(_line)

    if _controller != null:
        _controller.button_pressed.connect(_on_button_pressed)
        _controller.button_released.connect(_on_button_released)


func configure(viewport: SubViewport, screen_body: StaticBody3D, screen_size: Vector2) -> void:
    _viewport = viewport
    _screen_body = screen_body
    _screen_size = screen_size


func _process(_delta: float) -> void:
    if _ray == null or _viewport == null or _screen_body == null:
        return
    _ray.force_raycast_update()
    var laser_end := _ray.target_position
    var is_over_screen := false
    if _ray.is_colliding() and _ray.get_collider() == _screen_body:
        var local_hit := _screen_body.global_transform.affine_inverse() * _ray.get_collision_point()
        var x := (local_hit.x / _screen_size.x + 0.5) * float(_viewport.size.x)
        var y := (0.5 - local_hit.y / _screen_size.y) * float(_viewport.size.y)
        if x >= 0.0 and x <= float(_viewport.size.x) and y >= 0.0 and y <= float(_viewport.size.y):
            var position := Vector2(x, y)
            _push_mouse_motion(position)
            _last_position = position
            is_over_screen = true
        laser_end = to_local(_ray.get_collision_point())
    if _hovered and not is_over_screen and _pressed:
        _push_mouse_button(_last_position, false)
        _pressed = false
    _hovered = is_over_screen
    _draw_laser(laser_end)


func _draw_laser(end_point: Vector3) -> void:
    _line_mesh.clear_surfaces()
    _line_mesh.surface_begin(Mesh.PRIMITIVE_LINES, _line_material)
    _line_mesh.surface_add_vertex(Vector3.ZERO)
    _line_mesh.surface_add_vertex(end_point)
    _line_mesh.surface_end()


func _push_mouse_motion(position: Vector2) -> void:
    var event := InputEventMouseMotion.new()
    event.position = position
    event.global_position = position
    event.relative = position - _last_position
    event.button_mask = MOUSE_BUTTON_MASK_LEFT if _pressed else 0
    _viewport.push_input(event, true)


func _push_mouse_button(position: Vector2, pressed: bool) -> void:
    var event := InputEventMouseButton.new()
    event.button_index = MOUSE_BUTTON_LEFT
    event.pressed = pressed
    event.position = position
    event.global_position = position
    event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
    _viewport.push_input(event, true)


func _on_button_pressed(button: StringName) -> void:
    if button != &"trigger_click" and button != &"trigger":
        return
    if _hovered and not _pressed:
        _pressed = true
        _push_mouse_button(_last_position, true)


func _on_button_released(button: StringName) -> void:
    if button != &"trigger_click" and button != &"trigger":
        return
    if _pressed:
        _pressed = false
        _push_mouse_button(_last_position, false)


func _exit_tree() -> void:
    if _pressed and _viewport != null:
        _push_mouse_button(_last_position, false)
    if is_instance_valid(_controller):
        if _controller.button_pressed.is_connected(_on_button_pressed):
            _controller.button_pressed.disconnect(_on_button_pressed)
        if _controller.button_released.is_connected(_on_button_released):
            _controller.button_released.disconnect(_on_button_released)
