extends Control
class_name RigorCampusHUD

signal mission_library_requested
signal field_guide_requested

const PANEL := Color("#0C1826")
const EDGE := Color("#294357")
const TEXT := Color("#EEF4F8")
const MUTED := Color("#9BB0C1")
const CYAN := Color("#9ADFD8")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
var _world_total := 4

var _prompt_panel: PanelContainer
var _prompt_label: Label
var _status: Label
var _room_count: Label
var _objective_panel: PanelContainer
var _objective: Label
var _guide_open := false


func _ready() -> void:
    _world_total = MissionCatalogScript.get_all().size()
    _build()


func set_prompt(message: String) -> void:
    if is_instance_valid(_prompt_label):
        _prompt_label.text = message
    if is_instance_valid(_prompt_panel):
        _prompt_panel.visible = not message.is_empty()


func set_status(message: String) -> void:
    if is_instance_valid(_status):
        _status.text = message


func set_visited_count(count: int) -> void:
    if is_instance_valid(_room_count):
        _room_count.text = "%02d / %02d WORLDS EXPLORED" % [count, _world_total]


func show_field_guide() -> void:
    _guide_open = not _guide_open
    if is_instance_valid(_objective_panel):
        _objective_panel.visible = _guide_open


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    var brand_panel := _panel(Vector2(350, 78), Vector2(22, 18), false)
    var brand := VBoxContainer.new()
    brand.position = Vector2(15, 11)
    brand.add_theme_constant_override("separation", 3)
    brand_panel.add_child(brand)
    brand.add_child(_label("RIGOR  /  SPATIAL LEARNING STUDIO", 14, TEXT, true))
    _status = _label("LEARN BY EXPLORING, BUILDING AND TESTING", 9, CYAN, true)
    brand.add_child(_status)
    _room_count = _label("00 / %02d WORLDS EXPLORED" % _world_total, 8, MUTED)
    brand.add_child(_room_count)

    var controls_panel := _panel(Vector2(286, 70), Vector2(-308, 18), true)
    var controls := VBoxContainer.new()
    controls.position = Vector2(13, 10)
    controls.add_theme_constant_override("separation", 4)
    controls_panel.add_child(controls)
    controls.add_child(_label("MOVE THROUGH THE WORLD", 9, CYAN, true))
    controls.add_child(_label("WASD MOVE   /   MOUSE LOOK", 9, TEXT))
    controls.add_child(_label("E INTERACT   /   TAB DIRECTORY", 9, MUTED))

    var menu_button := _button("LEARNING WORLDS   [ TAB ]", true)
    menu_button.position = Vector2(22, -68)
    menu_button.anchor_top = 1.0
    menu_button.anchor_bottom = 1.0
    menu_button.pressed.connect(func() -> void: mission_library_requested.emit())
    add_child(menu_button)

    var guide_button := _button("FIELD GUIDE   [ F1 ]", false)
    guide_button.position = Vector2(248, -68)
    guide_button.anchor_top = 1.0
    guide_button.anchor_bottom = 1.0
    guide_button.pressed.connect(func() -> void: field_guide_requested.emit())
    add_child(guide_button)

    _prompt_panel = PanelContainer.new()
    _prompt_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    _prompt_panel.position = Vector2(-260, -112)
    _prompt_panel.custom_minimum_size = Vector2(520, 48)
    _prompt_panel.add_theme_stylebox_override("panel", _style(Color("#101E2C"), Color("#9B8456"), 10, 10))
    _prompt_label = _label("", 11, Color("#FFE3B0"), true)
    _prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _prompt_panel.add_child(_prompt_label)
    _prompt_panel.visible = false
    add_child(_prompt_panel)

    _objective_panel = PanelContainer.new()
    _objective_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
    _objective_panel.position = Vector2(-420, -150)
    _objective_panel.custom_minimum_size = Vector2(398, 126)
    _objective_panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 12, 12))
    _objective = _label("FIELD GUIDE\nWASD  Move through the learning hub\nRight mouse + move  Look around\nE  Enter a learning world\nTAB  Open the world library\nF1  Toggle this guide", 10, TEXT)
    _objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _objective_panel.add_child(_objective)
    _objective_panel.visible = false
    add_child(_objective_panel)

    var crosshair := _label("·", 28, Color("#D2F2F4"), true)
    crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.position = Vector2(-7, -12)
    crosshair.size = Vector2(14, 24)
    add_child(crosshair)


func _panel(minimum_size: Vector2, offset: Vector2, right_anchored: bool) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.custom_minimum_size = minimum_size
    panel.position = offset
    if right_anchored:
        panel.anchor_left = 1.0
        panel.anchor_right = 1.0
    panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 12, 10))
    add_child(panel)
    return panel


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.35))
        label.add_theme_constant_override("shadow_offset_x", 1)
        label.add_theme_constant_override("shadow_offset_y", 1)
    return label


func _button(value: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(214 if primary else 176, 42)
    button.add_theme_font_size_override("font_size", 9)
    button.add_theme_color_override("font_color", Color("#07151D") if primary else TEXT)
    var base := CYAN if primary else PANEL
    button.add_theme_stylebox_override("normal", _button_style(base, primary))
    button.add_theme_stylebox_override("hover", _button_style(base.lightened(0.13), primary))
    button.add_theme_stylebox_override("pressed", _button_style(base.darkened(0.12), primary))
    return button


func _button_style(background: Color, primary: bool) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.border_color = CYAN if primary else EDGE
    style.set_border_width_all(1)
    style.set_corner_radius_all(9)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style


func _style(background: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(radius)
    style.content_margin_left = padding
    style.content_margin_right = padding
    style.content_margin_top = padding
    style.content_margin_bottom = padding
    return style
