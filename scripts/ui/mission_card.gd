extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const TEXT_MAIN := Color("#F2F6FA")
const TEXT_MUTED := Color("#B4C2CE")
const TEXT_FAINT := Color("#7890A3")
const ACCENT := Color("#9ADFD8")
const SURFACE := Color("#101D2A")
const BORDER := Color("#2B4052")

var _mission: RigorMissionDefinition
var _progress: Dictionary = {}


func configure(mission: RigorMissionDefinition, progress: Dictionary = {}) -> void:
    _mission = mission
    _progress = progress.duplicate(true)
    _build()


func _build() -> void:
    if _mission == null:
        return
    var accent := _discipline_accent(_mission.discipline)
    var style := StyleBoxFlat.new()
    style.bg_color = SURFACE
    style.border_color = BORDER
    style.set_border_width_all(1)
    style.set_corner_radius_all(20)
    style.content_margin_left = 20
    style.content_margin_right = 20
    style.content_margin_top = 18
    style.content_margin_bottom = 17
    add_theme_stylebox_override("panel", style)
    size_flags_vertical = Control.SIZE_EXPAND_FILL

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 8)
    add_child(content)

    var meta := HBoxContainer.new()
    content.add_child(meta)
    var category := _label(_mission.discipline.to_upper(), 9, accent, true)
    category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meta.add_child(category)
    var status_text := "COMPLETED" if bool(_progress.get("completed", false)) else _mission.level.to_upper()
    var status := _label(status_text, 9, Color("#A8E0C0") if bool(_progress.get("completed", false)) else TEXT_FAINT, true)
    meta.add_child(status)

    var graphic := PanelContainer.new()
    graphic.custom_minimum_size = Vector2(0, 46)
    graphic.add_theme_stylebox_override("panel", _graphic_style(accent))
    content.add_child(graphic)
    var graphic_row := HBoxContainer.new()
    graphic_row.add_theme_constant_override("separation", 8)
    graphic.add_child(graphic_row)
    graphic_row.add_child(_label(_symbol_for(_mission.mission_id), 25, accent, true))
    var graphic_copy := VBoxContainer.new()
    graphic_copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    graphic_copy.add_theme_constant_override("separation", 1)
    graphic_row.add_child(graphic_copy)
    graphic_copy.add_child(_label("SPATIAL CHALLENGE", 8, accent, true))
    graphic_copy.add_child(_label("Explore · change · discover", 10, TEXT_MUTED))

    var title := _label(_mission.title, 20, TEXT_MAIN, true)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.custom_minimum_size.y = 48
    content.add_child(title)

    var description := _label(_mission.description, 11, TEXT_MUTED)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.custom_minimum_size.y = 48
    description.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(description)

    var separator := ColorRect.new()
    separator.color = BORDER
    separator.custom_minimum_size.y = 1
    content.add_child(separator)

    var bottom := HBoxContainer.new()
    bottom.add_theme_constant_override("separation", 10)
    content.add_child(bottom)
    var objective := _label(_mission.learning_outcome, 10, TEXT_FAINT)
    objective.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bottom.add_child(objective)

    var launch := Button.new()
    launch.text = "ENTER WORLD  ↗"
    launch.custom_minimum_size = Vector2(132, 38)
    launch.add_theme_font_size_override("font_size", 10)
    launch.add_theme_color_override("font_color", Color("#081A20"))
    launch.add_theme_stylebox_override("normal", _button_style(accent))
    launch.add_theme_stylebox_override("hover", _button_style(accent.lightened(0.12)))
    launch.pressed.connect(_on_launch_pressed)
    bottom.add_child(launch)


func _symbol_for(mission_id: StringName) -> String:
    match mission_id:
        &"monsoon_city": return "◈"
        &"beam": return "╱"
        &"pendulum": return "◎"
        &"diffusion": return "⁙"
    return "◇"


func _discipline_accent(discipline: String) -> Color:
    match discipline.to_upper():
        "ENVIRONMENT": return Color("#80D9BD")
        "ENGINEERING": return Color("#E2B17D")
        "PHYSICS": return Color("#80CEE2")
        "LIFE SCIENCE": return Color("#B9A5EA")
    return ACCENT


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_constant_override("outline_size", 0)
    return label


func _graphic_style(accent: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(accent.r, accent.g, accent.b, 0.08)
    style.border_color = Color(accent.r, accent.g, accent.b, 0.22)
    style.set_border_width_all(1)
    style.set_corner_radius_all(12)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 3
    style.content_margin_bottom = 3
    return style


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(10)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
