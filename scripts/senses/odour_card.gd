extends Node3D
class_name RigorOdourCard

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — world-space odour card revealed by the waft gesture
#
# A small card floating just above the sampled beaker/flask. Built from 3D
# nodes (MeshInstance3D back + Label3D text) so it can be parented directly to
# a Node3D sample in the 3D scene tree. Dismissed with E / click / trigger.
# ---------------------------------------------------------------------------

signal card_dismissed

var _sample_name: String = ""
var _odour: Dictionary = {}
var _labels: Array[Label3D] = []

func configure(sample_name: String, odour: Dictionary) -> void:
    _sample_name = sample_name
    _odour = odour
    _build_card()

func _build_card() -> void:
    # Card back: a thin, slightly glowing panel facing the viewer.
    var back := MeshInstance3D.new()
    back.name = "CardBack"
    var plane := BoxMesh.new()
    plane.size = Vector3(0.9, 0.62, 0.02)
    back.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.10, 0.14, 0.16, 0.92)
    mat.roughness = 0.4
    mat.emission_enabled = true
    mat.emission = Color(0.16, 0.22, 0.26)
    mat.emission_energy_multiplier = 0.6
    back.material_override = mat
    add_child(back)

    # Make the card clickable/pickable so it can be dismissed with a click.
    var pickable := StaticBody3D.new()
    pickable.name = "CardPickable"
    pickable.collision_layer = 2
    pickable.collision_mask = 1
    var cs := CollisionShape3D.new()
    cs.name = "CardCollision"
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.92, 0.64, 0.04)
    cs.shape = shape
    pickable.add_child(cs)
    add_child(pickable)

    var title_color := Color("#D9E8E5")
    var body_color := Color("#B7C9C6")
    var cue_color := Color("#F5E6C9")
    var warn_color := Color("#F0A080")
    var danger_color := Color("#F08080")
    var hint_color := Color("#8FA7A4")

    var _add_label := func(text: String, size: float, tint: Color) -> void:
        var lbl := Label3D.new()
        lbl.text = text
        lbl.add_theme_font_size_override("font_size", int(size * 40))
        lbl.modulate = tint
        lbl.position = Vector3(0.0, _card_y, 0.02)
        add_child(lbl)
        _labels.append(lbl)
        _card_y -= 0.14

    var _card_y := 0.20
    _add_label(str(_odour.get("name", _sample_name)).to_upper(), 1.1, title_color)
    _add_label("ODOUR / " + str(_odour.get("odour_description", "a faint chemical vapour")), 0.7, body_color)
    _add_label(str(_odour.get("caption", "Detected by wafting.")), 0.7, cue_color)
    var heat := float(_odour.get("heat_level", 0.0))
    if heat > 0.0:
        _add_label("HEAT / warm surface — controller heat haptics", 0.6, warn_color)
    if bool(_odour.get("dangerous_to_sniff", true)):
        _add_label("SAFETY / do not sniff directly — waft instead", 0.6, danger_color)
    _add_label("E / CLICK · DISMISS", 0.55, hint_color)

    look_at(global_position + Vector3(0, 0, -1), Vector3.UP)

func _input_event(_camera: Camera3D, event: InputEvent, _position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        dismiss()
    if event is InputEventKey and event.pressed and (event.keycode == KEY_E or event.keycode == KEY_ENTER):
        dismiss()

func dismiss() -> void:
    card_dismissed.emit()
    queue_free()
