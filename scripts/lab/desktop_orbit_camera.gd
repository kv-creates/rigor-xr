extends Camera3D
class_name RigorDesktopOrbitCamera

@export var target := Vector3(0.0, 1.0, 0.0)
@export_range(2.5, 12.0, 0.1) var distance := 6.2
@export_range(0.05, 1.2, 0.01) var mouse_sensitivity := 0.006

var _yaw := 0.0
var _pitch := -0.12
var _dragging := false


func _ready() -> void:
    current = true
    _sync_transform()


func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mouse_button := event as InputEventMouseButton
        if mouse_button.button_index == MOUSE_BUTTON_LEFT:
            _dragging = mouse_button.pressed
        elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
            distance = maxf(2.5, distance - 0.35)
            _sync_transform()
        elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            distance = minf(12.0, distance + 0.35)
            _sync_transform()
    elif event is InputEventMouseMotion and _dragging:
        var motion := event as InputEventMouseMotion
        _yaw -= motion.relative.x * mouse_sensitivity
        _pitch = clampf(_pitch + motion.relative.y * mouse_sensitivity, -0.65, 0.90)
        _sync_transform()


func focus_on(point: Vector3) -> void:
    target = point
    _sync_transform()


func _sync_transform() -> void:
    var direction := Vector3(
        cos(_pitch) * sin(_yaw),
        sin(_pitch),
        cos(_pitch) * cos(_yaw)
    )
    position = target + direction * distance
    look_at(get_parent().to_global(target), Vector3.UP)


func set_overview(point: Vector3, distance_value: float, pitch_value: float, yaw_value: float = 0.0) -> void:
    target = point
    distance = clampf(distance_value, 2.5, 12.0)
    _pitch = clampf(pitch_value, -0.65, 0.90)
    _yaw = yaw_value
    _sync_transform()
