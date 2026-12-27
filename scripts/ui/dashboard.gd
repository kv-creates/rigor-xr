extends Control
class_name RigorDashboard

signal mission_selected(mission_id: StringName)
signal xr_requested
signal desktop_requested
signal quit_requested

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MissionCardScript = preload("res://scripts/ui/mission_card.gd")

const BG := Color("#080F1B")
const PANEL := Color("#111B2C")
const TEXT_MAIN := Color("#F1F5FB")
const TEXT_MUTED := Color("#A0AEC1")
const ACCENT := Color("#66D9E8")

var _notice_label: Label


func _ready() -> void:
    _build()


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 42)
    margin.add_theme_constant_override("margin_right", 42)
    margin.add_theme_constant_override("margin_top", 26)
    margin.add_theme_constant_override("margin_bottom", 22)
    add_child(margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 18)
    margin.add_child(page)

    page.add_child(_build_header())

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(scroll)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 22)
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(content)

    content.add_child(_build_hero())
    content.add_child(_build_stats())

    var section_header := VBoxContainer.new()
    section_header.add_theme_constant_override("separation", 4)
    content.add_child(section_header)

    var section_title := Label.new()
    section_title.text = "Choose your expedition"
    section_title.add_theme_color_override("font_color", TEXT_MAIN)
    section_title.add_theme_font_size_override("font_size", 24)
    section_header.add_child(section_title)

    var section_subtitle := Label.new()
    section_subtitle.text = "Four disciplines. One scientific workflow. Your work stays on this device."
    section_subtitle.add_theme_color_override("font_color", TEXT_MUTED)
    section_subtitle.add_theme_font_size_override("font_size", 13)
    section_header.add_child(section_subtitle)

    var grid := GridContainer.new()
    grid.columns = 2
    grid.add_theme_constant_override("h_separation", 16)
    grid.add_theme_constant_override("v_separation", 16)
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(grid)

    for mission: RigorMissionDefinition in MissionCatalogScript.get_all():
        var card := MissionCardScript.new() as RigorMissionCard
        card.custom_minimum_size = Vector2(420, 236)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission)
        card.launch_requested.connect(_on_mission_selected)
        grid.add_child(card)

    page.add_child(_build_footer())


func _build_header() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    var mark := PanelContainer.new()
    mark.custom_minimum_size = Vector2(42, 42)
    var mark_style := StyleBoxFlat.new()
    mark_style.bg_color = ACCENT
    mark_style.set_corner_radius_all(12)
    mark.add_theme_stylebox_override("panel", mark_style)
    row.add_child(mark)

    var mark_text := Label.new()
    mark_text.text = "R"
    mark_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark_text.add_theme_color_override("font_color", Color("#06131D"))
    mark_text.add_theme_font_size_override("font_size", 24)
    mark.add_child(mark_text)

    var brand := VBoxContainer.new()
    brand.add_theme_constant_override("separation", 0)
    row.add_child(brand)

    var brand_name := Label.new()
    brand_name.text = "RIGOR"
    brand_name.add_theme_color_override("font_color", TEXT_MAIN)
    brand_name.add_theme_font_size_override("font_size", 19)
    brand.add_child(brand_name)

    var brand_subtitle := Label.new()
    brand_subtitle.text = "SCIENTIFIC DISCOVERY LAB"
    brand_subtitle.add_theme_color_override("font_color", TEXT_MUTED)
    brand_subtitle.add_theme_font_size_override("font_size", 9)
    brand.add_child(brand_subtitle)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    var privacy_chip := Label.new()
    privacy_chip.text = "●  LOCAL FIRST  /  NO ACCOUNT"
    privacy_chip.add_theme_color_override("font_color", Color("#8BD9B5"))
    privacy_chip.add_theme_font_size_override("font_size", 10)
    row.add_child(privacy_chip)

    var desktop_button := Button.new()
    desktop_button.text = "Desktop"
    desktop_button.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop_button)

    var headset_button := Button.new()
    headset_button.text = "Enter headset mode"
    headset_button.add_theme_color_override("font_color", Color("#06131D"))
    headset_button.add_theme_stylebox_override("normal", _button_style(ACCENT))
    headset_button.add_theme_stylebox_override("hover", _button_style(Color("#91E7F0")))
    headset_button.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset_button)

    return row


func _build_hero() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 24)

    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.add_theme_constant_override("separation", 9)
    row.add_child(copy)

    var eyebrow := Label.new()
    eyebrow.text = "THE LAB BEGINS WITH A QUESTION"
    eyebrow.add_theme_color_override("font_color", ACCENT)
    eyebrow.add_theme_font_size_override("font_size", 11)
    copy.add_child(eyebrow)

    var title := Label.new()
    title.text = "Make a prediction.\nFind where the model breaks."
    title.add_theme_color_override("font_color", TEXT_MAIN)
    title.add_theme_font_size_override("font_size", 34)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "RIGOR turns virtual experiments into evidence you can question, reproduce, and share."
    subtitle.add_theme_color_override("font_color", TEXT_MUTED)
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(subtitle)

    var feature := PanelContainer.new()
    feature.custom_minimum_size = Vector2(280, 132)
    var feature_style := StyleBoxFlat.new()
    feature_style.bg_color = PANEL
    feature_style.border_color = Color("#2A415A")
    feature_style.set_border_width_all(1)
    feature_style.set_corner_radius_all(16)
    feature_style.content_margin_left = 18
    feature_style.content_margin_right = 18
    feature_style.content_margin_top = 16
    feature_style.content_margin_bottom = 16
    feature.add_theme_stylebox_override("panel", feature_style)
    row.add_child(feature)

    var feature_content := VBoxContainer.new()
    feature_content.add_theme_constant_override("separation", 7)
    feature.add_child(feature_content)

    var feature_kicker := Label.new()
    feature_kicker.text = "THE RIGOR LOOP"
    feature_kicker.add_theme_color_override("font_color", ACCENT)
    feature_kicker.add_theme_font_size_override("font_size", 10)
    feature_content.add_child(feature_kicker)

    var feature_title := Label.new()
    feature_title.text = "Predict  →  Experiment\n→  Replicate  →  Compare"
    feature_title.add_theme_color_override("font_color", TEXT_MAIN)
    feature_title.add_theme_font_size_override("font_size", 17)
    feature_content.add_child(feature_title)

    var feature_note := Label.new()
    feature_note.text = "A result is stronger when another learner can reproduce it."
    feature_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    feature_note.add_theme_color_override("font_color", TEXT_MUTED)
    feature_note.add_theme_font_size_override("font_size", 11)
    feature_content.add_child(feature_note)

    return row


func _build_stats() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)

    row.add_child(_stat_card("04", "CORE DISCIPLINES"))
    row.add_child(_stat_card("02", "DEVICE PATHS"))
    row.add_child(_stat_card("01", "REPRODUCIBILITY LOOP"))

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)
    return row


func _stat_card(value: String, caption: String) -> Control:
    var panel := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#0D1726")
    style.border_color = Color("#1E2C40")
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    panel.add_theme_stylebox_override("panel", style)

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 9)
    panel.add_child(row)

    var value_label := Label.new()
    value_label.text = value
    value_label.add_theme_color_override("font_color", ACCENT)
    value_label.add_theme_font_size_override("font_size", 19)
    row.add_child(value_label)

    var caption_label := Label.new()
    caption_label.text = caption
    caption_label.add_theme_color_override("font_color", TEXT_MUTED)
    caption_label.add_theme_font_size_override("font_size", 9)
    caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(caption_label)
    return panel


func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    _notice_label = Label.new()
    _notice_label.text = "READY  /  OFFLINE-CAPABLE SHELL  /  SCIENCE ADAPTER CONNECTS AT RUN TIME"
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _notice_label.add_theme_color_override("font_color", Color("#8295AC"))
    _notice_label.add_theme_font_size_override("font_size", 10)
    row.add_child(_notice_label)

    var quit_button := Button.new()
    quit_button.text = "Quit"
    quit_button.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(quit_button)
    return row


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(9)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style


func _on_mission_selected(mission_id: StringName) -> void:
    mission_selected.emit(mission_id)
