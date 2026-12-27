extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const TEXT_MAIN := Color("#F1F5FB")
const TEXT_MUTED := Color("#A0AEC1")
const ACCENT := Color("#66D9E8")

var _mission: RigorMissionDefinition


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _build()


func _build() -> void:
    var accent := _discipline_accent(_mission.discipline)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#111B2C")
    style.border_color = Color("#26364D")
    style.set_border_width_all(1)
    style.set_corner_radius_all(15)
    style.content_margin_left = 17
    style.content_margin_right = 17
    style.content_margin_top = 13
    style.content_margin_bottom = 12
    add_theme_stylebox_override("panel", style)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 6)
    add_child(content)
    var meta := HBoxContainer.new()
    content.add_child(meta)
    var category := Label.new()
    category.text = _mission.discipline
    category.add_theme_color_override("font_color", accent)
    category.add_theme_font_size_override("font_size", 10)
    meta.add_child(category)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meta.add_child(spacer)
    var level := Label.new()
    level.text = _mission.level
    level.add_theme_color_override("font_color", TEXT_MUTED)
    level.add_theme_font_size_override("font_size", 9)
    meta.add_child(level)

    var title := Label.new()
    title.text = _mission.title
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.add_theme_color_override("font_color", TEXT_MAIN)
    title.add_theme_font_size_override("font_size", 18)
    content.add_child(title)

    var description := Label.new()
    description.text = _mission.description
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_color_override("font_color", TEXT_MUTED)
    description.add_theme_font_size_override("font_size", 11)
    description.max_lines_visible = 3
    content.add_child(description)

    var evidence_panel := PanelContainer.new()
    var evidence_style := StyleBoxFlat.new()
    evidence_style.bg_color = Color("#0B1624")
    evidence_style.border_color = Color("#253A4E")
    evidence_style.set_border_width_all(1)
    evidence_style.set_corner_radius_all(7)
    evidence_style.content_margin_left = 9
    evidence_style.content_margin_right = 9
    evidence_style.content_margin_top = 6
    evidence_style.content_margin_bottom = 6
    evidence_panel.add_theme_stylebox_override("panel", evidence_style)
    content.add_child(evidence_panel)
    var evidence_stack := VBoxContainer.new()
    evidence_stack.add_theme_constant_override("separation", 3)
    evidence_panel.add_child(evidence_stack)
    var evidence_heading := Label.new()
    evidence_heading.text = _mission.evidence_note
    evidence_heading.add_theme_color_override("font_color", accent)
    evidence_heading.add_theme_font_size_override("font_size", 9)
    evidence_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_stack.add_child(evidence_heading)
    var evidence_source := Label.new()
    evidence_source.text = _mission.source_label
    evidence_source.add_theme_color_override("font_color", Color("#9FB0C3"))
    evidence_source.add_theme_font_size_override("font_size", 8)
    evidence_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_stack.add_child(evidence_source)

    var outcome := Label.new()
    outcome.text = "LEARNING OUTCOME  /  " + _mission.learning_outcome
    outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    outcome.add_theme_color_override("font_color", Color("#C5D0DF"))
    outcome.add_theme_font_size_override("font_size", 9)
    outcome.max_lines_visible = 2
    content.add_child(outcome)

    var bottom := HBoxContainer.new()
    bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
    bottom.alignment = BoxContainer.ALIGNMENT_END
    content.add_child(bottom)
    var code := Label.new()
    code.text = "TRACK  /  " + String(_mission.mission_id).to_upper()
    code.add_theme_color_override("font_color", Color("#71849C"))
    code.add_theme_font_size_override("font_size", 9)
    bottom.add_child(code)
    var bottom_spacer := Control.new()
    bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(bottom_spacer)
    var launch := Button.new()
    launch.text = "Enter lab  →"
    launch.focus_mode = Control.FOCUS_ALL
    launch.add_theme_color_override("font_color", Color("#06131D"))
    launch.add_theme_color_override("font_hover_color", Color("#06131D"))
    launch.add_theme_stylebox_override("normal", _button_style(accent))
    launch.add_theme_stylebox_override("hover", _button_style(accent.lightened(0.16)))
    launch.add_theme_stylebox_override("pressed", _button_style(accent.darkened(0.14)))
    launch.pressed.connect(_on_launch_pressed)
    bottom.add_child(launch)


func _discipline_accent(discipline: String) -> Color:
    match discipline:
        "PHYSICS": return Color("#66D9E8")
        "ENGINEERING": return Color("#E5A36D")
        "CHEMISTRY": return Color("#BE9DF6")
        "BIOPHYSICS": return Color("#7FD6AA")
        "CLIMATE SCIENCE": return Color("#86C8E8")
        "GEOSCIENCE": return Color("#F1C47C")
        "HYDRAULICS": return Color("#54B4DC")
        _: return ACCENT


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(8)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
