extends Control
class_name RigorTitrationHUD
## Read-only instrument/status overlay. All mission input remains in the 3D world.

var _title: Label
var _objective: Label
var _prompt: Label
var _chemistry: Label
var _notice: Label
var _notice_time := 0.0


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    var panel := PanelContainer.new()
    panel.name = "InstrumentReadout"
    panel.anchor_left = 0.02
    panel.anchor_top = 0.035
    panel.anchor_right = 0.48
    panel.anchor_bottom = 0.19
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.075, 0.105, 0.78)
    style.border_color = Color(0.20, 0.70, 0.72, 0.75)
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.content_margin_left = 18
    style.content_margin_right = 18
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 4)
    panel.add_child(column)

    _title = Label.new()
    _title.text = "RIGOR  /  THE MYSTERY BOTTLE"
    _title.add_theme_font_size_override("font_size", 16)
    _title.add_theme_color_override("font_color", Color("#B9F2E9"))
    column.add_child(_title)

    _objective = Label.new()
    _objective.text = "Recover the unknown HCl concentration."
    _objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _objective.add_theme_font_size_override("font_size", 13)
    _objective.add_theme_color_override("font_color", Color("#E4EEF2"))
    column.add_child(_objective)

    _chemistry = Label.new()
    _chemistry.text = "pH  —    |    TITRANT  0.100 mol/L NaOH"
    _chemistry.add_theme_font_size_override("font_size", 12)
    _chemistry.add_theme_color_override("font_color", Color("#9BC7D1"))
    column.add_child(_chemistry)

    _prompt = Label.new()
    _prompt.text = "Look at a laboratory object to see its interaction prompt."
    _prompt.anchor_left = 0.26
    _prompt.anchor_top = 0.89
    _prompt.anchor_right = 0.74
    _prompt.anchor_bottom = 0.95
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.add_theme_font_size_override("font_size", 16)
    _prompt.add_theme_color_override("font_color", Color("#F0F7F7"))
    add_child(_prompt)

    _notice = Label.new()
    _notice.anchor_left = 0.20
    _notice.anchor_top = 0.78
    _notice.anchor_right = 0.80
    _notice.anchor_bottom = 0.85
    _notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice.add_theme_font_size_override("font_size", 17)
    _notice.add_theme_color_override("font_color", Color("#FFE1A7"))
    add_child(_notice)


func set_objective(message: String) -> void:
    if is_instance_valid(_objective):
        _objective.text = message


func set_prompt(message: String) -> void:
    if is_instance_valid(_prompt):
        _prompt.text = message


func set_chemistry(ph: float, pink: bool, delivered_ml: float, trial_index: int) -> void:
    if not is_instance_valid(_chemistry):
        return
    var indicator_text := "PINK" if pink else "COLOURLESS"
    var colour := Color("#F4A5D1") if pink else Color("#9BC7D1")
    _chemistry.text = "pH  %.2f   /   %s    ·    DELIVERED  %.2f mL    ·    TRIAL %d" % [ph, indicator_text, delivered_ml, trial_index]
    _chemistry.add_theme_color_override("font_color", colour)


func show_notice(message: String) -> void:
    if not is_instance_valid(_notice):
        return
    _notice.text = message
    _notice_time = 4.0


func _process(delta: float) -> void:
    if _notice_time > 0.0:
        _notice_time = maxf(0.0, _notice_time - delta)
        _notice.visible = _notice_time > 0.0
