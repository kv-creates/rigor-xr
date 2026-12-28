extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")
const ICON_ARROW_CIRCLE := "res://assets/dashboard/icons/icon_arrow_circle.svg"

const CARD_BG := Color(0.080, 0.096, 0.126, 0.92)
const CARD_BG_HOVER := Color(0.108, 0.128, 0.168, 0.97)
const CARD_BORDER := Color("#232A37")
const CARD_BORDER_HOVER := Color("#3E495D")

const ART_PATHS := {
    &"pendulum": "res://assets/dashboard/mission_pendulum.png",
    &"beam": "res://assets/dashboard/mission_beam.jpg",
    &"reaction_landscape": "res://assets/dashboard/mission_reaction_landscape.png",
    &"diffusion": "res://assets/dashboard/mission_diffusion.png",
    &"climate_co2": "res://assets/dashboard/mission_climate_co2.png",
    &"earthquake_catalog": "res://assets/dashboard/mission_earthquake_catalog.jpg",
    &"openflume_piv": "res://assets/dashboard/mission_openflume_piv.png",
    &"exoplanet_population": "res://assets/dashboard/mission_exoplanet_population.png",
    &"battery_ocv": "res://assets/dashboard/mission_battery_ocv.jpg",
}

var _mission: RigorMissionDefinition
var _accent: Color
var _launch_button: Button
var _arrow_rect: TextureRect


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _build()


func _make_custom_tooltip(_for_text: String) -> Object:
    if _mission == null:
        return null
    # Bounded, word-wrapped tooltip card — prevents Godot's default single-line
    # tooltip label from stretching horizontally across the entire dashboard grid.
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(340, 0)
    panel.add_theme_stylebox_override(
        "panel",
        ThemeTokens.make_box(Color(0.068, 0.082, 0.108, 0.98), Color("#364152"), 10, 1, 14, 12)
    )
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 6)
    panel.add_child(stack)

    var heading := Label.new()
    heading.text = _mission.title
    heading.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    heading.add_theme_font_size_override("font_size", 12)
    heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    heading.custom_minimum_size = Vector2(312, 0)
    stack.add_child(heading)

    var desc := Label.new()
    desc.text = _mission.description
    desc.add_theme_color_override("font_color", Color("#B5BECC"))
    desc.add_theme_font_size_override("font_size", 11)
    desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desc.custom_minimum_size = Vector2(312, 0)
    stack.add_child(desc)

    var ev := Label.new()
    ev.text = "Evidence: " + _mission.evidence_note
    ev.add_theme_color_override("font_color", _accent.lightened(0.14))
    ev.add_theme_font_size_override("font_size", 10)
    ev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    ev.custom_minimum_size = Vector2(312, 0)
    stack.add_child(ev)

    var src := Label.new()
    src.text = "Source: " + _mission.source_label
    src.add_theme_color_override("font_color", Color("#8E99A9"))
    src.add_theme_font_size_override("font_size", 10)
    src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    src.custom_minimum_size = Vector2(312, 0)
    stack.add_child(src)

    var out_lbl := Label.new()
    out_lbl.text = "Outcome: " + _mission.learning_outcome
    out_lbl.add_theme_color_override("font_color", Color("#A8B2C2"))
    out_lbl.add_theme_font_size_override("font_size", 10)
    out_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    out_lbl.custom_minimum_size = Vector2(312, 0)
    stack.add_child(out_lbl)
    return panel


func _build() -> void:
    _accent = ThemeTokens.discipline_accent(_mission.discipline)
    clip_contents = true
    add_theme_stylebox_override("panel", _card_style(false))
    mouse_entered.connect(_on_hover.bind(true))
    mouse_exited.connect(_on_hover.bind(false))

    # Non-empty trigger so Godot invokes _make_custom_tooltip()
    tooltip_text = _mission.title

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 0)
    row.clip_contents = true
    add_child(row)

    # Slim vertical domain color marker along left edge
    var marker := ColorRect.new()
    marker.color = Color(_accent.r, _accent.g, _accent.b, 0.85)
    marker.custom_minimum_size = Vector2(3, 0)
    marker.size_flags_vertical = Control.SIZE_EXPAND_FILL
    row.add_child(marker)

    # Left bespoke discipline artwork thumbnail
    var art_path := str(ART_PATHS.get(_mission.mission_id, ""))
    if not art_path.is_empty() and ResourceLoader.exists(art_path):
        var tex_rect := TextureRect.new()
        tex_rect.texture = load(art_path) as Texture2D
        tex_rect.custom_minimum_size = Vector2(126, 0)
        tex_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
        tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.add_child(tex_rect)

    # Right content column (strictly clipped inside the card)
    var content_margin := MarginContainer.new()
    content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content_margin.clip_contents = true
    content_margin.add_theme_constant_override("margin_left", 15)
    content_margin.add_theme_constant_override("margin_right", 14)
    content_margin.add_theme_constant_override("margin_top", 12)
    content_margin.add_theme_constant_override("margin_bottom", 12)
    row.add_child(content_margin)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 5)
    content_margin.add_child(content)

    # Meta row: tiny colored dot + discipline name + right code pill
    var meta := HBoxContainer.new()
    meta.add_theme_constant_override("separation", 6)
    meta.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(meta)

    var dot := PanelContainer.new()
    dot.custom_minimum_size = Vector2(7, 7)
    dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    dot.add_theme_stylebox_override("panel", ThemeTokens.make_box(_accent, Color.TRANSPARENT, 4, 0, 0, 0))
    meta.add_child(dot)

    var category := Label.new()
    category.text = _mission.discipline
    category.add_theme_color_override("font_color", _accent.lightened(0.08))
    category.add_theme_font_size_override("font_size", 10)
    category.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    meta.add_child(category)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meta.add_child(spacer)

    var code_pill := PanelContainer.new()
    code_pill.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color("#1A202B"), Color("#2B3342"), 5, 1, 6, 2))
    meta.add_child(code_pill)
    var code := Label.new()
    code.text = ThemeTokens.discipline_code(_mission.discipline)
    code.add_theme_color_override("font_color", Color("#939EAE"))
    code.add_theme_font_size_override("font_size", 9)
    code_pill.add_child(code)

    # Stronger title hierarchy
    var title := Label.new()
    title.text = _mission.title
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.max_lines_visible = 1
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    title.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    title.add_theme_font_size_override("font_size", 16)
    content.add_child(title)

    # Short scannable description
    var description := Label.new()
    description.text = _mission.description
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.max_lines_visible = 2
    description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    description.add_theme_color_override("font_color", Color("#A4AEBC"))
    description.add_theme_font_size_override("font_size", 11)
    content.add_child(description)

    # Quiet source cue
    var source_cue := Label.new()
    source_cue.text = _mission.source_label
    source_cue.max_lines_visible = 1
    source_cue.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    source_cue.add_theme_color_override("font_color", Color("#707C8E"))
    source_cue.add_theme_font_size_override("font_size", 9)
    content.add_child(source_cue)

    var push := Control.new()
    push.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(push)

    # Pill "Enter lab →" button with right-aligned circular arrow icon
    _launch_button = Button.new()
    _launch_button.text = "Enter lab  →"
    _launch_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _launch_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
    _launch_button.custom_minimum_size.y = 35.0
    _launch_button.focus_mode = Control.FOCUS_ALL
    _launch_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    _launch_button.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    _launch_button.add_theme_color_override("font_hover_color", ThemeTokens.TEXT_ON_ACCENT)
    _launch_button.add_theme_color_override("font_pressed_color", ThemeTokens.TEXT_ON_ACCENT)
    _launch_button.add_theme_color_override("font_focus_color", ThemeTokens.ACCENT_PRIMARY)
    _launch_button.add_theme_font_size_override("font_size", 11)
    _launch_button.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color("#1A202B"), Color("#2B3442"), 8, 1, 13, 6))
    _launch_button.add_theme_stylebox_override("hover", ThemeTokens.make_box(ThemeTokens.ACCENT_PRIMARY, Color.TRANSPARENT, 8, 0, 13, 6))
    _launch_button.add_theme_stylebox_override("pressed", ThemeTokens.make_box(ThemeTokens.ACCENT_PRIMARY_PRESSED, Color.TRANSPARENT, 8, 0, 13, 6))
    _launch_button.add_theme_stylebox_override("focus", ThemeTokens.make_box(Color("#212836"), ThemeTokens.BORDER_FOCUS, 8, 2, 13, 6))
    _launch_button.pressed.connect(_on_launch_pressed)
    content.add_child(_launch_button)

    if ResourceLoader.exists(ICON_ARROW_CIRCLE):
        _arrow_rect = TextureRect.new()
        _arrow_rect.texture = load(ICON_ARROW_CIRCLE) as Texture2D
        _arrow_rect.anchor_left = 1.0
        _arrow_rect.anchor_right = 1.0
        _arrow_rect.anchor_top = 0.5
        _arrow_rect.anchor_bottom = 0.5
        _arrow_rect.offset_left = -26.0
        _arrow_rect.offset_right = -10.0
        _arrow_rect.offset_top = -8.0
        _arrow_rect.offset_bottom = 8.0
        _arrow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        _arrow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        _arrow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _launch_button.add_child(_arrow_rect)


func _card_style(hovered: bool) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = CARD_BG_HOVER if hovered else CARD_BG
    box.border_color = CARD_BORDER_HOVER if hovered else CARD_BORDER
    box.set_border_width_all(1)
    box.set_corner_radius_all(12)
    box.content_margin_left = 0
    box.content_margin_right = 0
    box.content_margin_top = 0
    box.content_margin_bottom = 0
    return box


func _on_hover(hovered: bool) -> void:
    add_theme_stylebox_override("panel", _card_style(hovered))


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
