extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const TEXT_MAIN := Color("#F2F6FA")
const TEXT_MUTED := Color("#9DB0C1")
const TEXT_FAINT := Color("#71889B")
const ACCENT := Color("#73D8E3")
const SURFACE := Color("#111F2F")
const BORDER := Color("#2A4055")

var _mission: RigorMissionDefinition


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _build()


func _build() -> void:
    if _mission == null:
        return
    var accent := _discipline_accent(_mission.discipline)
    var style := StyleBoxFlat.new()
    style.bg_color = SURFACE
    style.border_color = BORDER
    style.set_border_width_all(1)
    style.border_width_left = 3
    style.border_color = accent.darkened(0.18)
    style.set_corner_radius_all(13)
    style.content_margin_left = 15
    style.content_margin_right = 15
    style.content_margin_top = 13
    style.content_margin_bottom = 12
    add_theme_stylebox_override("panel", style)
    size_flags_vertical = Control.SIZE_EXPAND_FILL

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 7)
    add_child(content)

    var meta := HBoxContainer.new()
    meta.add_theme_constant_override("separation", 7)
    content.add_child(meta)
    var category := PanelContainer.new()
    category.add_theme_stylebox_override("panel", _pill_style(accent.darkened(0.75), accent.darkened(0.1)))
    meta.add_child(category)
    var category_label := _label(_discipline_short(_mission.discipline), 8, accent, true)
    category.add_child(category_label)
    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meta.add_child(spacer)
    meta.add_child(_label(_mission.level.to_upper(), 8, TEXT_FAINT, true))

    var title := _label(_mission.title, 18, TEXT_MAIN, true)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.custom_minimum_size.y = 44
    content.add_child(title)

    var description := _label(_mission.description, 10, TEXT_MUTED)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.custom_minimum_size.y = 48
    description.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(description)

    var separator := ColorRect.new()
    separator.color = Color("#27394B")
    separator.custom_minimum_size.y = 1
    content.add_child(separator)

    content.add_child(_label("QUESTION TO INVESTIGATE", 8, accent, true))
    var outcome := _label(_mission.learning_outcome, 10, Color("#D5DFE8"))
    outcome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    outcome.custom_minimum_size.y = 38
    content.add_child(outcome)

    var evidence := PanelContainer.new()
    evidence.add_theme_stylebox_override("panel", _pill_style(Color("#0B1724"), Color("#25384A")))
    content.add_child(evidence)
    var evidence_stack := VBoxContainer.new()
    evidence_stack.add_theme_constant_override("separation", 3)
    evidence.add_child(evidence_stack)
    var evidence_heading := _label(_mission.evidence_note, 9, accent, true)
    evidence_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_stack.add_child(evidence_heading)
    var evidence_source := _label(_mission.source_label, 8, TEXT_FAINT)
    evidence_source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_stack.add_child(evidence_source)

    var bottom := HBoxContainer.new()
    bottom.alignment = BoxContainer.ALIGNMENT_END
    bottom.add_theme_constant_override("separation", 8)
    content.add_child(bottom)
    var code := _label("FIELD NOTE  /  " + String(_mission.mission_id).to_upper(), 8, TEXT_FAINT, true)
    code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    code.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    bottom.add_child(code)
    var launch := Button.new()
    launch.text = "OPEN LAB  ↗"
    launch.custom_minimum_size = Vector2(104, 34)
    launch.add_theme_font_size_override("font_size", 9)
    launch.add_theme_color_override("font_color", Color("#07151D"))
    launch.add_theme_color_override("font_hover_color", Color("#07151D"))
    launch.add_theme_stylebox_override("normal", _button_style(accent))
    launch.add_theme_stylebox_override("hover", _button_style(accent.lightened(0.14)))
    launch.add_theme_stylebox_override("pressed", _button_style(accent.darkened(0.15)))
    launch.pressed.connect(_on_launch_pressed)
    bottom.add_child(launch)


func _discipline_short(discipline: String) -> String:
    match discipline.to_upper():
        "CLIMATE SCIENCE": return "EARTH SYSTEMS"
        "GEOSCIENCE": return "GEOSCIENCE"
        "BIOPHYSICS": return "LIFE SCIENCE"
        "ELECTROCHEMISTRY": return "ENERGY & MATERIALS"
        _: return discipline.to_upper()


func _discipline_accent(discipline: String) -> Color:
    match discipline.to_upper():
        "PHYSICS": return Color("#75D8E3")
        "ENGINEERING": return Color("#D9A879")
        "CHEMISTRY": return Color("#BEA4F1")
        "BIOPHYSICS": return Color("#85D4A8")
        "CLIMATE SCIENCE": return Color("#83BFE0")
        "GEOSCIENCE": return Color("#E4BD7A")
        "HYDRAULICS": return Color("#63B9E0")
        "ASTRONOMY": return Color("#B6A2EF")
        "ELECTROCHEMISTRY": return Color("#B0CB7A")
        "ENVIRONMENTAL SCIENCE": return Color("#69C5A6")
        _: return ACCENT


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.25))
        label.add_theme_constant_override("shadow_offset_x", 1)
        label.add_theme_constant_override("shadow_offset_y", 1)
    return label


func _pill_style(background: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = background
    style.border_color = border
    style.set_border_width_all(1)
    style.set_corner_radius_all(7)
    style.content_margin_left = 8
    style.content_margin_right = 8
    style.content_margin_top = 5
    style.content_margin_bottom = 5
    return style


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(8)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 6
    style.content_margin_bottom = 6
    return style


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
