extends Node3D
class_name RigorSenseSample

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — a sense-enabled sample (e.g. the chemistry beaker)
#
# Registers itself with SenseManager and exposes waft / sniff / heat /
# stopcock interactions. Attach this to a beaker/flask and fill in the odour
# data in the Inspector.
# ---------------------------------------------------------------------------

signal wafted()
signal sniffed(direct: boolean)
signal stopcock_turned()

@export var odour_name: String = "Sample"
@export var odour_description: String = "a faint chemical vapour"
@export var odour_caption: String = "Detected by wafting."
@export var vapour_color: Color = Color(0.5, 0.4, 0.8, 0.45)
@export var heat_level: float = 0.0        # 0..1
@export var dangerous_to_sniff: bool = true
@export var has_stopcock: bool = false
@export var sfx_pickup: String = "glass_pickup"
@export var sfx_setdown: String = "setdown"
@export var sfx_break: String = "break"

var _odour: Dictionary = {}

func _ready() -> void:
    _odour = {
        "name": odour_name,
        "odour_description": odour_description,
        "caption": odour_caption,
        "vapour_color": vapour_color,
        "heat_level": heat_level,
        "dangerous_to_sniff": dangerous_to_sniff,
        "stopcock": has_stopcock,
        "sfx_pickup": sfx_pickup,
        "sfx_setdown": sfx_setdown,
        "sfx_break": sfx_break,
    }
    if SenseManager:
        SenseManager.register_sample(self, _odour)

func _exit_tree() -> void:
    if SenseManager:
        SenseManager.unregister_sample(self)

# Called by the player controller when the user performs a waft gesture.
func interact_waft() -> void:
    if SenseManager:
        SenseManager.trigger_waft(self)
    wafted.emit()

# Called by the player controller when the user attempts a direct sniff.
func interact_sniff() -> void:
    if SenseManager:
        SenseManager.trigger_sniff(self)
    sniffed.emit(SenseManager and _is_direct_sniff())

func _is_direct_sniff() -> bool:
    if SenseManager == null:
        return false
    return global_position.distance_to(Vector3.ZERO) <= SenseManager.SNIFF_DISTANCE

# Heat haptics: call each frame from the player with the player position.
func request_heat(player_position: Vector3, delta: float) -> void:
    # Forwarded to the sense manager globally (it evaluates all samples).
    pass

# Stopcock: call while the user is turning this sample's stopcock valve.
func interact_stopcock(delta: float) -> void:
    if not has_stopcock:
        return
    if SenseManager:
        SenseManager.update_stopcock(delta)
    stopcock_turned.emit()

func set_focus(focused: boolean) -> void:
    if SenseManager:
        if focused:
            SenseManager.set_focus(self)
        elif SenseManager.get_focus() == self:
            SenseManager.set_focus(null)
