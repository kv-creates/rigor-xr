extends Node
class_name RigorStirringResistance

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — Nemotron stirring resistance
#
# When stirring a thickening liquid, the *displayed* hand lags slightly behind
# the motion-tracked controller, giving a physical sense of viscosity.
#
#   * Off by option (enabled = false).
#   * Limited in VR (set_xr(true) caps the lag so it never fights the user's
#     vestibular system and causes discomfort).
#
# Feed it the controller's raw position each frame and read back the displayed
# hand position to render. Returns the smoothed/delayed hand position.
# ---------------------------------------------------------------------------

signal resistance_changed(thickness: float, enabled: bool)

var _enabled := false
var _xr_mode := false
var _thickness := 0.0   # 0..1  (0 = water-thin, 1 = very thick)
var _display_position := Vector3.ZERO
var _target_position := Vector3.ZERO
var _has_initialized := false

# Maximum lag seconds at full thickness. In VR this is capped lower.
const MAX_LAG_SECONDS := 0.18
const VR_MAX_LAG_SECONDS := 0.06

# Spring stiffness: higher = displayed hand catches up faster.
const STIFFNESS := 12.0
const DAMPING := 6.0

func set_enabled(enabled: bool) -> void:
    _enabled = enabled
    _has_initialized = false
    if not enabled:
        _display_position = _target_position
    resistance_changed.emit(_thickness, _enabled)

func set_xr_mode(xr: bool) -> void:
    _xr_mode = xr

func set_liquid_thickness(thickness: float) -> void:
    _thickness = clampf(thickness, 0.0, 1.0)
    resistance_changed.emit(_thickness, _enabled)

func get_liquid_thickness() -> float:
    return _thickness

func is_enabled() -> bool:
    return _enabled

# update(delta, controller_position) -> Vector3 displayed_hand_position
# Call once per physics/process frame with the tracked controller position.
func update(delta: float, controller_position: Vector3) -> Vector3:
    _target_position = controller_position
    if not _enabled:
        _display_position = _target_position
        _has_initialized = true
        return _display_position
    if not _has_initialized:
        _display_position = _target_position
        _has_initialized = true
        return _display_position
    var lag := _effective_lag_seconds()
    if lag <= 0.0:
        _display_position = _target_position
        return _display_position
    # Stable first-order lag; VR mode caps the simulated delay at 60 ms.
    var step := clampf(delta, 0.0, 0.05)
    var blend := 1.0 - exp(-step / maxf(lag, 0.001))
    _display_position = _display_position.lerp(_target_position, blend)
    return _display_position

func _effective_lag_seconds() -> float:
    var lag = MAX_LAG_SECONDS * _thickness
    if _xr_mode:
        lag = min(lag, VR_MAX_LAG_SECONDS)
    return lag
