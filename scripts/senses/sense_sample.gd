extends Node3D
class_name RigorSenseSample

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — a sense-enabled sample (e.g. the chemistry beaker)
#
# Registers itself with the SenseManager autoload and exposes waft / sniff /
# heat / stopcock interactions. Attach this to a beaker/flask and fill in the
# odour data in the Inspector.
#
# SenseManager is a project autoload registered by GPT (see
# docs/handoff/nemotron.md); it is resolved at runtime via the SceneTree autoload path
# so this script parses cleanly even before the autoload line is added.
# ---------------------------------------------------------------------------

signal wafted()
signal sniffed(direct: bool)
signal stopcock_turned()

@export var odour_name: String = "Simulated vapour cue"
@export var odour_description: String = "visual training cue; no real chemical is present"
@export var odour_caption: String = "Simulated cue only. Waft gently from a distance; no real vapour is present."
@export var vapour_color: Color = Color(0.5, 0.4, 0.8, 0.45)
@export var heat_level: float = 0.0        # 0..1
@export var dangerous_to_sniff: bool = true
@export var has_stopcock: bool = false
@export var sfx_pickup: String = "glass_pickup"
@export var sfx_setdown: String = "setdown"
@export var sfx_break: String = "break"

var _odour: Dictionary = {}

func _sense() -> RigorSenseManager:
    var s := get_node_or_null("/root/SenseManager")
    return s as RigorSenseManager

func _ensure_odour_data() -> void:
    if not _odour.is_empty():
        return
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


func _ready() -> void:
    _ensure_odour_data()
    var sense_manager := _sense()
    if sense_manager != null:
        sense_manager.register_sample(self, _odour)

func _exit_tree() -> void:
    var sm := _sense()
    if sm:
        sm.unregister_sample(self)

# Called by the player controller when the user performs a waft gesture.
func interact_waft() -> void:
    _ensure_odour_data()
    var sm := _sense()
    if sm:
        if not sm.is_sample_registered(self):
            sm.register_sample(self, _odour)
        sm.trigger_waft(self)
    wafted.emit()

# Called by the player controller when the user attempts a direct sniff.
func interact_sniff() -> void:
    _ensure_odour_data()
    var sm := _sense()
    if sm:
        if not sm.is_sample_registered(self):
            sm.register_sample(self, _odour)
        sm.trigger_sniff(self)
    sniffed.emit(_is_direct_sniff())

func _is_direct_sniff() -> bool:
    var sm := _sense()
    if sm == null:
        return false
    var players := get_tree().get_nodes_in_group("rigor_player")
    if players.is_empty():
        return false
    return global_position.distance_to((players[0] as Node3D).global_position) <= sm.SNIFF_DISTANCE

# Stopcock: call while the user is turning this sample's stopcock valve.
func interact_stopcock(delta: float) -> void:
    if not has_stopcock:
        return
    var sm := _sense()
    if sm:
        sm.update_stopcock(delta)
    stopcock_turned.emit()

func set_focus(focused: bool) -> void:
    var sm := _sense()
    if sm:
        if focused:
            sm.set_focus(self)
        elif sm.get_focus() == self:
            sm.set_focus(null)
