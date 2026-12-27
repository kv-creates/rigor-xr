extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const BG := Color("#111B2C")
const BORDER := Color("#26364D")
const TEXT_MAIN := Color("#F1F5FB")
const TEXT_MUTED := Color("#A0AEC1")
const ACCENT := Color("#66D9E8")

var _mission: RigorMissionDefinition


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _build()


func _build() -> void:
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = BG
    panel_style.border_color = BORDER
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 22.0
    panel_style.content_margin_right = 22.0
    panel_style.content_margin_top = 20.0
    panel_style.content_margin_bottom = 18.0
    add_theme_stylebox_override("panel", panel_style)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 10)
    add_child(content)

    var top_row := HBoxContainer.new()
    content.add_child(top_row)

    var category := Label.new()
    category.text = _mission.discipline
    category.add_theme_color_override("font_color", ACCENT)
    category.add_theme_font_size_override("font_size", 11)
    top_row.add_child(category)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(spacer)

    var level := Label.new()
    level.text = _mission.level
    level.add_theme_color_override("font_color", TEXT_MUTED)
    level.add_theme_font_size_override("font_size", 10)
    top_row.add_child(level)

    var title := Label.new()
    title.text = _mission.title
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.add_theme_color_override("font_color", TEXT_MAIN)
    title.add_theme_font_size_override("font_size", 21)
    content.add_child(title)

    var description := Label.new()
    description.text = _mission.description
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_color_override("font_color", TEXT_MUTED)
    description.add_theme_font_size_override("font_size", 13)
    content.add_child(description)

    var outcome := Label.new()
    outcome.text = "YOU WILL LEARN  /  " + _mission.learning_outcome
    outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    outcome.add_theme_color_override("font_color", Color("#C5D0DF"))
    outcome.add_theme_font_size_override("font_size", 11)
    content.add_child(outcome)

    var bottom_row := HBoxContainer.new()
    bottom_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
    bottom_row.alignment = BoxContainer.ALIGNMENT_END
    content.add_child(bottom_row)

    var mission_code := Label.new()
    mission_code.text = "MISSION  /  " + String(_mission.mission_id).to_upper()
    mission_code.add_theme_color_override("font_color", Color("#71849C"))
    mission_code.add_theme_font_size_override("font_size", 10)
    bottom_row.add_child(mission_code)

    var bottom_spacer := Control.new()
    bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom_row.add_child(bottom_spacer)

    var launch_button := Button.new()
    launch_button.text = "Open lab  →"
    launch_button.focus_mode = Control.FOCUS_ALL
    launch_button.add_theme_color_override("font_color", Color("#06131D"))
    launch_button.add_theme_color_override("font_hover_color", Color("#06131D"))
    launch_button.add_theme_stylebox_override("normal", _button_style(Color("#66D9E8")))
    launch_button.add_theme_stylebox_override("hover", _button_style(Color("#91E7F0")))
    launch_button.add_theme_stylebox_override("pressed", _button_style(Color("#44B9CA")))
    launch_button.pressed.connect(_on_launch_pressed)
    bottom_row.add_child(launch_button)


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(9)
    style.content_margin_left = 14.0
    style.content_margin_right = 14.0
    style.content_margin_top = 8.0
    style.content_margin_bottom = 8.0
    return style


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
