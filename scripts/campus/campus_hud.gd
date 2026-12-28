extends Control
class_name RigorCampusHUD

signal mission_library_requested
signal field_guide_requested

const PANEL := Color(0.035, 0.075, 0.12, 0.9)
const EDGE := Color("#38556D")
const TEXT := Color("#EEF5FA")
const MUTED := Color("#9FB4C5")
const CYAN := Color("#67D6E4")

var _prompt: Label
var _status: Label
var _room_count: Label
var _objective: Label


func _ready() -> void:
    _build()


func set_prompt(message: String) -> void:
    _prompt.text = message
    _prompt.visible = not message.is_empty()


func set_status(message: String) -> void:
    _status.text = message


func set_visited_count(count: int) -> void:
    _room_count.text = "%d / 9 LABS EXPLORED" % count


func show_field_guide() -> void:
    _objective.text = "FIELD GUIDE  /  WASD MOVE  ·  SHIFT SPRINT  ·  SPACE STEP  ·  HOLD RIGHT MOUSE + MOVE TO LOOK  ·  AIM AT A LAB DOOR AND PRESS E.\nInside a lab: interact with the instrument, inspect the evidence locker, adjust the real experiment controls, lock a prediction, then run. Tab opens the mission directory."
    _objective.visible = true


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    var top_left := _panel(Vector2(370.0, 88.0), Vector2(24.0, 20.0), 15)
    var brand := VBoxContainer.new()
    brand.position = Vector2(16.0, 12.0)
    brand.add_theme_constant_override("separation", 2)
    top_left.add_child(brand)
    var title := _label("RIGOR  /  RESEARCH CAMPUS", 15, TEXT, true)
    brand.add_child(title)
    _status = _label("FACILITY ONLINE  ·  OFFLINE SCIENCE CORE", 10, CYAN)
    brand.add_child(_status)
    _room_count = _label("0 / 9 LABS EXPLORED", 10, MUTED)
    brand.add_child(_room_count)

    var top_right := _panel(Vector2(305.0, 75.0), Vector2(-329.0, 20.0), 15)
    top_right.anchor_left = 1.0
    top_right.anchor_right = 1.0
    var controls := VBoxContainer.new()
    controls.position = Vector2(14.0, 11.0)
    controls.add_theme_constant_override("separation", 4)
    controls.add_child(_label("FIELD CONTROLS", 10, CYAN, true))
    controls.add_child(_label("WASD MOVE  /  E INTERACT", 10, TEXT))
    controls.add_child(_label("TAB DIRECTORY  /  F1 GUIDE", 10, MUTED))
    top_right.add_child(controls)

    var menu_button := _button("MISSION DIRECTORY   [ TAB ]", true)
    menu_button.position = Vector2(24.0, -76.0)
    menu_button.anchor_top = 1.0
    menu_button.anchor_bottom = 1.0
    menu_button.pressed.connect(func() -> void: mission_library_requested.emit())
    add_child(menu_button)

    var guide_button := _button("FIELD GUIDE   [ F1 ]", false)
    guide_button.position = Vector2(270.0, -76.0)
    guide_button.anchor_top = 1.0
    guide_button.anchor_bottom = 1.0
    guide_button.pressed.connect(func() -> void: field_guide_requested.emit())
    add_child(guide_button)

    _prompt = _label("", 13, Color("#FFE1A9"), true)
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    _prompt.position = Vector2(-260.0, -116.0)
    _prompt.size = Vector2(520.0, 54.0)
    _prompt.add_theme_stylebox_override("normal", _style(Color(0.05, 0.09, 0.13, 0.94), Color("#936F44"), 10))
    _prompt.visible = false
    add_child(_prompt)

    _objective = _label("", 11, TEXT)
    _objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _objective.position = Vector2(24.0, 122.0)
    _objective.size = Vector2(520.0, 90.0)
    _objective.add_theme_stylebox_override("normal", _style(PANEL, EDGE, 12))
    _objective.visible = false
    add_child(_objective)

    var crosshair := _label("·", 30, Color("#B7E8EF"), true)
    crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-8.0, -12.0)
    crosshair.size = Vector2(16.0, 24.0)
    add_child(crosshair)


func _panel(minimum_size: Vector2, position: Vector2, radius: int) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.custom_minimum_size = minimum_size
    panel.position = position
    panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, radius))
    add_child(panel)
    return panel


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.5))
        label.add_theme_constant_override("shadow_offset_x", 1)
        label.add_theme_constant_override("shadow_offset_y", 1)
    return label


func _button(value: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(228.0 if primary else 176.0, 44.0)
    button.add_theme_font_size_override("font_size", 11)
    button.add_theme_color_override("font_color", TEXT if not primary else Color("#07131C"))
    var normal := _style(CYAN if primary else PANEL, CYAN if primary else EDGE, 10)
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", _style(Color("#A1EAF0") if primary else Color("#1D3448"), Color("#A1EAF0"), 10))
    button.add_theme_stylebox_override("pressed", _style(Color("#347B89"), CYAN, 10))
    return button


func _style(background: Color, border: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style
