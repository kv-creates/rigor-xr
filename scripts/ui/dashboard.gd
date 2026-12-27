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
var _search_input: LineEdit
var _discipline_filter: OptionButton
var _mission_grid: GridContainer
var _count_label: Label
var _all_missions: Array[RigorMissionDefinition] = []
var _selected_discipline := "ALL DISCIPLINES"


func _ready() -> void:
    _all_missions = MissionCatalogScript.get_all()
    _build()
    get_viewport().size_changed.connect(_refresh_layout)
    _refresh_missions()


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
    margin.add_theme_constant_override("margin_left", 38)
    margin.add_theme_constant_override("margin_right", 38)
    margin.add_theme_constant_override("margin_top", 22)
    margin.add_theme_constant_override("margin_bottom", 18)
    add_child(margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 15)
    margin.add_child(page)
    page.add_child(_build_header())

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(scroll)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 17)
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(content)
    content.add_child(_build_hero())
    content.add_child(_build_stats())

    var section := HBoxContainer.new()
    content.add_child(section)
    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.add_theme_constant_override("separation", 3)
    section.add_child(copy)
    var section_title := Label.new()
    section_title.text = "EXPEDITION LIBRARY"
    section_title.add_theme_color_override("font_color", TEXT_MAIN)
    section_title.add_theme_font_size_override("font_size", 18)
    copy.add_child(section_title)
    var section_subtitle := Label.new()
    section_subtitle.text = "Nine domain families. Traceable evidence. Independent replication."
    section_subtitle.add_theme_color_override("font_color", TEXT_MUTED)
    section_subtitle.add_theme_font_size_override("font_size", 11)
    copy.add_child(section_subtitle)

    var controls := HBoxContainer.new()
    controls.add_theme_constant_override("separation", 8)
    content.add_child(controls)
    _search_input = LineEdit.new()
    _search_input.custom_minimum_size = Vector2(280, 38)
    _search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _search_input.placeholder_text = "Search missions, methods or evidence..."
    _search_input.clear_button_enabled = true
    _search_input.text_changed.connect(_on_search_changed)
    controls.add_child(_search_input)

    _discipline_filter = OptionButton.new()
    _discipline_filter.custom_minimum_size = Vector2(210, 38)
    _discipline_filter.add_item("All disciplines")
    _discipline_filter.set_item_metadata(0, "ALL DISCIPLINES")
    var disciplines: Array[String] = []
    for mission: RigorMissionDefinition in _all_missions:
        if not disciplines.has(mission.discipline):
            disciplines.append(mission.discipline)
    disciplines.sort()
    for discipline in disciplines:
        _discipline_filter.add_item(discipline.capitalize())
        _discipline_filter.set_item_metadata(_discipline_filter.item_count - 1, discipline)
    _discipline_filter.item_selected.connect(_on_discipline_selected)
    controls.add_child(_discipline_filter)

    _count_label = Label.new()
    _count_label.custom_minimum_size = Vector2(100, 38)
    _count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _count_label.add_theme_color_override("font_color", ACCENT)
    _count_label.add_theme_font_size_override("font_size", 11)
    controls.add_child(_count_label)

    _mission_grid = GridContainer.new()
    _mission_grid.columns = 2
    _mission_grid.add_theme_constant_override("h_separation", 12)
    _mission_grid.add_theme_constant_override("v_separation", 12)
    _mission_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(_mission_grid)
    page.add_child(_build_footer())
    _refresh_layout()


func _build_header() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    var brand_mark := PanelContainer.new()
    brand_mark.custom_minimum_size = Vector2(40, 40)
    var mark_style := StyleBoxFlat.new()
    mark_style.bg_color = ACCENT
    mark_style.set_corner_radius_all(11)
    brand_mark.add_theme_stylebox_override("panel", mark_style)
    row.add_child(brand_mark)
    var mark := Label.new()
    mark.text = "R"
    mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark.add_theme_color_override("font_color", Color("#06131D"))
    mark.add_theme_font_size_override("font_size", 24)
    brand_mark.add_child(mark)

    var brand := VBoxContainer.new()
    brand.add_theme_constant_override("separation", 0)
    row.add_child(brand)
    var name := Label.new()
    name.text = "RIGOR XR"
    name.add_theme_color_override("font_color", TEXT_MAIN)
    name.add_theme_font_size_override("font_size", 18)
    brand.add_child(name)
    var subtitle := Label.new()
    subtitle.text = "SCIENTIFIC DISCOVERY & REPRODUCIBILITY LAB"
    subtitle.add_theme_color_override("font_color", TEXT_MUTED)
    subtitle.add_theme_font_size_override("font_size", 9)
    brand.add_child(subtitle)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)
    var privacy := Label.new()
    privacy.text = "●  LOCAL FIRST  /  OFFLINE SCIENCE"
    privacy.add_theme_color_override("font_color", Color("#8BD9B5"))
    privacy.add_theme_font_size_override("font_size", 10)
    row.add_child(privacy)
    var desktop := Button.new()
    desktop.text = "Desktop"
    desktop.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop)
    var headset := Button.new()
    headset.text = "Enter headset mode"
    headset.add_theme_color_override("font_color", Color("#06131D"))
    headset.add_theme_stylebox_override("normal", _button_style(ACCENT))
    headset.add_theme_stylebox_override("hover", _button_style(Color("#91E7F0")))
    headset.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset)
    return row


func _build_hero() -> Control:
    var card := PanelContainer.new()
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#101D2C")
    style.border_color = Color("#28465A")
    style.set_border_width_all(1)
    style.set_corner_radius_all(17)
    style.content_margin_left = 22
    style.content_margin_right = 22
    style.content_margin_top = 16
    style.content_margin_bottom = 16
    card.add_theme_stylebox_override("panel", style)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 18)
    card.add_child(row)

    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.add_theme_constant_override("separation", 5)
    row.add_child(copy)
    var eyebrow := Label.new()
    eyebrow.text = "THE QUESTION IS THE STARTING POINT"
    eyebrow.add_theme_color_override("font_color", ACCENT)
    eyebrow.add_theme_font_size_override("font_size", 10)
    copy.add_child(eyebrow)
    var headline := Label.new()
    headline.text = "Predict. Experiment. Challenge the evidence."
    headline.add_theme_color_override("font_color", TEXT_MAIN)
    headline.add_theme_font_size_override("font_size", 25)
    headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(headline)
    var description := Label.new()
    description.text = "Work with real published observations and transparent scientific models. Export a blind protocol so another learner can reproduce the investigation independently."
    description.add_theme_color_override("font_color", TEXT_MUTED)
    description.add_theme_font_size_override("font_size", 12)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(description)

    var loop := VBoxContainer.new()
    loop.custom_minimum_size = Vector2(250, 86)
    loop.add_theme_constant_override("separation", 5)
    row.add_child(loop)
    var loop_title := Label.new()
    loop_title.text = "THE RIGOR LOOP"
    loop_title.add_theme_color_override("font_color", ACCENT)
    loop_title.add_theme_font_size_override("font_size", 10)
    loop.add_child(loop_title)
    var loop_steps := Label.new()
    loop_steps.text = "01  PREDICT\n02  EXPERIMENT\n03  REPLICATE & COMPARE"
    loop_steps.add_theme_color_override("font_color", TEXT_MAIN)
    loop_steps.add_theme_font_size_override("font_size", 12)
    loop.add_child(loop_steps)
    return card


func _build_stats() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.add_child(_stat_card(str(_all_missions.size()).pad_zeros(2), "EVIDENCE TRACKS"))
    row.add_child(_stat_card("02", "DEVICE TARGETS"))
    row.add_theme_constant_override("separation", 8)
    row.add_child(_stat_card("09", "DOMAIN FAMILIES"))
    row.add_child(_stat_card("01", "BLIND REPLICATION WORKFLOW"))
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
    style.set_corner_radius_all(9)
    style.content_margin_left = 11
    style.content_margin_right = 11
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    panel.add_theme_stylebox_override("panel", style)
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 7)
    panel.add_child(row)
    var value_label := Label.new()
    value_label.text = value
    value_label.add_theme_color_override("font_color", ACCENT)
    value_label.add_theme_font_size_override("font_size", 18)
    row.add_child(value_label)
    var caption_label := Label.new()
    caption_label.text = caption
    caption_label.add_theme_color_override("font_color", TEXT_MUTED)
    caption_label.add_theme_font_size_override("font_size", 8)
    caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(caption_label)
    return panel


func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    _notice_label = Label.new()
    _notice_label.text = "READY  /  9 OFFLINE-CAPABLE EVIDENCE TRACKS  /  SOURCE ATTRIBUTION INCLUDED"
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _notice_label.add_theme_color_override("font_color", Color("#8295AC"))
    _notice_label.add_theme_font_size_override("font_size", 9)
    row.add_child(_notice_label)
    var quit := Button.new()
    quit.text = "Quit"
    quit.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(quit)
    return row


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(9)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style


func _on_search_changed(_value: String) -> void:
    _refresh_missions()


func _on_discipline_selected(index: int) -> void:
    _selected_discipline = str(_discipline_filter.get_item_metadata(index))
    _refresh_missions()


func _refresh_layout() -> void:
    if is_instance_valid(_mission_grid):
        _mission_grid.columns = 2 if get_viewport_rect().size.x >= 1000.0 else 1


func _refresh_missions() -> void:
    if not is_instance_valid(_mission_grid):
        return
    for child in _mission_grid.get_children():
        _mission_grid.remove_child(child)
        child.queue_free()
    var query := _search_input.text.strip_edges().to_lower() if is_instance_valid(_search_input) else ""
    var visible_count := 0
    for mission: RigorMissionDefinition in _all_missions:
        if _selected_discipline != "ALL DISCIPLINES" and mission.discipline != _selected_discipline:
            continue
        var searchable := (mission.title + " " + mission.discipline + " " + mission.description + " " + mission.learning_outcome + " " + mission.evidence_note + " " + mission.source_label).to_lower()
        if not query.is_empty() and not searchable.contains(query):
            continue
        var card := MissionCardScript.new() as RigorMissionCard
        card.custom_minimum_size = Vector2(420, 278)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission)
        card.launch_requested.connect(_on_mission_selected)
        _mission_grid.add_child(card)
        visible_count += 1
    if is_instance_valid(_count_label):
        _count_label.text = str(visible_count) + " / " + str(_all_missions.size()) + " TRACKS"


func _on_mission_selected(mission_id: StringName) -> void:
    mission_selected.emit(mission_id)
