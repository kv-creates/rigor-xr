extends PanelContainer
class_name RigorMissionCard

signal launch_requested(mission_id: StringName)

const TEXT_MAIN := Color("#F2F6FA")
const TEXT_MUTED := Color("#B4C2CE")
const TEXT_FAINT := Color("#7890A3")
const ACCENT := Color("#9ADFD8")
const SURFACE := Color("#101D2A")
const BORDER := Color("#2B4052")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")

const ART_PATHS := {
    &"monsoon_city": "res://assets/dashboard/world_city.svg",
    &"beam": "res://assets/dashboard/world_bridge.svg",
    &"pendulum": "res://assets/dashboard/world_swing.svg",
    &"diffusion": "res://assets/dashboard/world_particles.svg",
    &"reaction_landscape": "res://assets/dashboard/world_chemistry.svg",
    &"climate_co2": "res://assets/dashboard/world_climate.svg",
    &"earthquake_catalog": "res://assets/dashboard/world_earthquake.svg",
    &"openflume_piv": "res://assets/dashboard/world_fluid.svg",
    &"exoplanet_population": "res://assets/dashboard/world_exoplanet.svg",
    &"battery_ocv": "res://assets/dashboard/world_battery.svg"
}

const SHORT_COPY := {
    &"monsoon_city": "Shape a block that can take the storm.",
    &"beam": "Build for load. Watch the span bend.",
    &"pendulum": "Tune the swing. Find its rhythm.",
    &"diffusion": "Set particles moving. Watch the field spread.",
    &"reaction_landscape": "Change the heat. Observe reaction kinetics.",
    &"climate_co2": "Compare real atmospheric CO₂ measurements.",
    &"earthquake_catalog": "Explore real events across the globe.",
    &"openflume_piv": "Inspect measured flow velocity profiles.",
    &"exoplanet_population": "Explore the confirmed planet archive.",
    &"battery_ocv": "Investigate real battery recovery traces."
}

var _mission: RigorMissionDefinition
var _progress: Dictionary = {}
var _launch_button: Button


func configure(mission: RigorMissionDefinition, progress: Dictionary = {}) -> void:
    _mission = mission
    _progress = progress.duplicate(true)
    _build()


func _build() -> void:
    if _mission == null:
        return

    var accent := _discipline_accent(_mission.discipline)
    clip_contents = true
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_theme_stylebox_override("panel", _card_style(false))
    mouse_entered.connect(_on_hover.bind(true))
    mouse_exited.connect(_on_hover.bind(false))
    tooltip_text = _mission.title

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 0)
    row.clip_contents = true
    add_child(row)

    var artwork := Control.new()
    artwork.custom_minimum_size = Vector2(220, 0)
    artwork.size_flags_vertical = Control.SIZE_EXPAND_FILL
    artwork.clip_contents = true
    row.add_child(artwork)

    var image := TextureRect.new()
    image.name = "WorldArtwork"
    var art_path := str(ART_PATHS.get(_mission.mission_id, ""))
    if not art_path.is_empty() and ResourceLoader.exists(art_path):
        image.texture = load(art_path) as Texture2D
    image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    image.mouse_filter = Control.MOUSE_FILTER_IGNORE
    artwork.add_child(image)

    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.04, 0.05, 0.20)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    artwork.add_child(shade)

    var art_code := Label.new()
    art_code.text = _symbol_for(_mission.mission_id)
    art_code.anchor_left = 0.0
    art_code.anchor_right = 1.0
    art_code.anchor_top = 1.0
    art_code.anchor_bottom = 1.0
    art_code.offset_left = 16.0
    art_code.offset_right = -12.0
    art_code.offset_top = -62.0
    art_code.offset_bottom = -12.0
    art_code.add_theme_font_size_override("font_size", 42)
    art_code.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.92))
    art_code.mouse_filter = Control.MOUSE_FILTER_IGNORE
    artwork.add_child(art_code)

    var content_margin := MarginContainer.new()
    content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content_margin.add_theme_constant_override("margin_left", 16)
    content_margin.add_theme_constant_override("margin_right", 14)
    content_margin.add_theme_constant_override("margin_top", 13)
    content_margin.add_theme_constant_override("margin_bottom", 13)
    row.add_child(content_margin)

    var content := VBoxContainer.new()
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 6)
    content_margin.add_child(content)

    var meta := HBoxContainer.new()
    meta.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(meta)
    var category := Label.new()
    category.text = _mission.discipline.to_upper()
    category.add_theme_color_override("font_color", accent)
    category.add_theme_font_size_override("font_size", 8)
    category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    meta.add_child(category)

    if bool(_progress.get("completed", false)):
        var complete := ThemeTokens.make_badge("DONE", Color("#86D6B0"), true)
        meta.add_child(complete)
    else:
        var index := Label.new()
        index.text = "WORLD %02d" % _mission_order_index()
        index.add_theme_color_override("font_color", Color("#71818D"))
        index.add_theme_font_size_override("font_size", 8)
        meta.add_child(index)

    var title := Label.new()
    title.text = _mission.title
    title.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    title.add_theme_font_size_override("font_size", 19)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.max_lines_visible = 2
    content.add_child(title)

    var detail := Label.new()
    detail.text = str(SHORT_COPY.get(_mission.mission_id, "Explore the model."))
    detail.add_theme_color_override("font_color", Color("#A9B6BF"))
    detail.add_theme_font_size_override("font_size", 10)
    detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.max_lines_visible = 2
    content.add_child(detail)

    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_child(spacer)

    var bottom := HBoxContainer.new()
    bottom.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(bottom)

    var time_label := Label.new()
    var level := _mission.level.to_upper()
    time_label.text = level.replace(" CHALLENGE", "")
    time_label.add_theme_color_override("font_color", Color("#788A94"))
    time_label.add_theme_font_size_override("font_size", 8)
    time_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    bottom.add_child(time_label)

    _launch_button = Button.new()
    _launch_button.text = "OPEN  ↗"
    _launch_button.custom_minimum_size = Vector2(92, 34)
    _launch_button.focus_mode = Control.FOCUS_ALL
    _launch_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    ThemeTokens.apply_secondary_button(_launch_button, 34.0)
    _launch_button.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color("#1A282D"), Color("#385057"), 9, 1, 11, 5))
    _launch_button.add_theme_stylebox_override("hover", ThemeTokens.make_box(accent, Color.TRANSPARENT, 9, 0, 11, 5))
    _launch_button.add_theme_color_override("font_hover_color", Color("#101719"))
    _launch_button.pressed.connect(_on_launch_pressed)
    bottom.add_child(_launch_button)


func _mission_order_index() -> int:
    var missions := MissionCatalogScript.get_all()
    for index in range(missions.size()):
        if missions[index].mission_id == _mission.mission_id:
            return index + 1
    return 0


func _symbol_for(mission_id: StringName) -> String:
    match mission_id:
        &"monsoon_city": return "◈"
        &"beam": return "╱"
        &"pendulum": return "◎"
        &"diffusion": return "⁙"
        &"reaction_landscape": return "⚗"
        &"climate_co2": return "◉"
        &"earthquake_catalog": return "⌁"
        &"openflume_piv": return "≋"
        &"exoplanet_population": return "✦"
        &"battery_ocv": return "▣"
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


func _card_style(hovered: bool) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#101A20") if not hovered else Color("#17252B")
    style.border_color = Color("#30444A") if not hovered else Color("#79C7B7")
    style.set_border_width_all(1)
    style.set_corner_radius_all(16)
    style.content_margin_left = 0
    style.content_margin_right = 0
    style.content_margin_top = 0
    style.content_margin_bottom = 0
    return style


func _on_hover(hovered: bool) -> void:
    add_theme_stylebox_override("panel", _card_style(hovered))


func _on_launch_pressed() -> void:
    if _mission != null:
        launch_requested.emit(_mission.mission_id)
