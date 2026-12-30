extends Node3D
class_name RigorSenseSample

# ---------------------------------------------------------------------------
# RIGOR XR — sense-enabled sample (e.g. the chemistry prep beaker)
#
# Registers with RigorSenseManager and exposes waft / sniff / heat /
# stopcock interactions. Attach to a beaker/flask and fill odour data in the
# Inspector.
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
@export var sfx_pickup: String = "glass_clink"
@export var sfx_setdown: String = "impact"
@export var sfx_break: String = "impact"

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
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        sm.register_sample(self, _odour)

func _exit_tree() -> void:
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        sm.unregister_sample(self)

func interact_waft() -> void:
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        sm.trigger_waft(self)
    wafted.emit()

func interact_sniff() -> void:
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        sm.trigger_sniff(self)
    sniffed.emit(_is_direct_sniff())

func _is_direct_sniff() -> bool:
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm == null:
        return false
    return global_position.distance_to(Vector3.ZERO) <= sm.SNIFF_DISTANCE

func interact_stopcock(delta: float) -> void:
    if not has_stopcock:
        return
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        sm.interact_stopcock(self, delta)
    stopcock_turned.emit()

func set_focus(focused: boolean) -> void:
    var sm := Engine.get_singleton("SenseManager") as RigorSenseManager
    if sm:
        if focused:
            sm.set_focus(self)
        elif sm.get_focus() == self:
            sm.set_focus(null)
