extends Control
class_name RigorDashboard

signal mission_selected(mission_id: StringName)
signal xr_requested
signal desktop_requested
signal quit_requested

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MissionCardScript = preload("res://scripts/ui/mission_card.gd")

const BG := Color("#07111C")
const SURFACE := Color("#101C2B")
const SURFACE_RAISED := Color("#142437")
const BORDER := Color("#263D52")
const TEXT_MAIN := Color("#F3F6F9")
const TEXT_MUTED := Color("#9BAFC0")
const TEXT_FAINT := Color("#70879B")
const ACCENT := Color("#73D8E3")
const ACCENT_DARK := Color("#173B47")

var _notice_label: Label
var _search_input: LineEdit
var _discipline_filter: OptionButton
var _mission_grid: GridContainer
var _count_label: Label
var _scroll: ScrollContainer
var _page_margin: MarginContainer
var _all_missions: Array[RigorMissionDefinition] = []
var _selected_discipline := "ALL DISCIPLINES"


func _ready() -> void:
    _all_missions = MissionCatalogScript.get_all()
    _all_missions.sort_custom(func(a: RigorMissionDefinition, b: RigorMissionDefinition) -> bool:
        return a.mission_id == &"monsoon_city" and b.mission_id != &"monsoon_city"
    )
    _build()
    if not get_viewport().size_changed.is_connected(_refresh_layout):
        get_viewport().size_changed.connect(_refresh_layout)
    _refresh_missions()


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP

    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var ambient := ColorRect.new()
    ambient.color = Color(0.09, 0.25, 0.31, 0.10)
    ambient.position = Vector2(-180.0, -260.0)
    ambient.size = Vector2(780.0, 520.0)
    ambient.rotation = deg_to_rad(-11.0)
    ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ambient)

    _page_margin = MarginContainer.new()
    _page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _page_margin.add_theme_constant_override("margin_left", 48)
    _page_margin.add_theme_constant_override("margin_right", 48)
    _page_margin.add_theme_constant_override("margin_top", 25)
    _page_margin.add_theme_constant_override("margin_bottom", 20)
    add_child(_page_margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 15)
    _page_margin.add_child(page)
    page.add_child(_build_header())

    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    _scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    page.add_child(_scroll)

    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 19)
    _scroll.add_child(content)

    content.add_child(_build_hero())
    content.add_child(_build_metrics())
    content.add_child(_build_library_heading())
    content.add_child(_build_filters())

    _mission_grid = GridContainer.new()
    _mission_grid.columns = 3
    _mission_grid.add_theme_constant_override("h_separation", 13)
    _mission_grid.add_theme_constant_override("v_separation", 13)
    _mission_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(_mission_grid)

    page.add_child(_build_footer())
    _refresh_layout()


func _build_header() -> Control:
    var row := HBoxContainer.new()
    row.custom_minimum_size.y = 48
    row.add_theme_constant_override("separation", 12)

    var brand_mark := PanelContainer.new()
    brand_mark.custom_minimum_size = Vector2(42, 42)
    brand_mark.add_theme_stylebox_override("panel", _panel_style(ACCENT, ACCENT, 12, 0))
    row.add_child(brand_mark)

    var mark := Label.new()
    mark.text = "R"
    mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark.add_theme_color_override("font_color", Color("#07151D"))
    mark.add_theme_font_size_override("font_size", 25)
    brand_mark.add_child(mark)

    var brand := VBoxContainer.new()
    brand.add_theme_constant_override("separation", 0)
    brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(brand)
    brand.add_child(_label("RIGOR XR", 18, TEXT_MAIN, true))
    brand.add_child(_label("THE EXPERIENTIAL SCIENCE STUDIO", 9, TEXT_FAINT, true))

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    var local_badge := PanelContainer.new()
    local_badge.add_theme_stylebox_override("panel", _panel_style(Color("#10271F"), Color("#285342"), 20, 1))
    row.add_child(local_badge)
    var local_label := _label("●  LOCAL SCIENCE CORE", 9, Color("#A4E2BE"), true)
    local_label.add_theme_constant_override("outline_size", 0)
    local_badge.add_child(local_label)

    var desktop := _action_button("DESKTOP", false, Color("#1A2A3C"))
    desktop.custom_minimum_size = Vector2(94, 40)
    desktop.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop)

    var headset := _action_button("ENTER XR  ↗", true, ACCENT)
    headset.custom_minimum_size = Vector2(132, 40)
    headset.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset)
    return row


func _build_hero() -> Control:
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", _panel_style(Color("#102033"), Color("#2A4B60"), 20, 22))

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 22)
    card.add_child(row)

    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    copy.add_theme_constant_override("separation", 8)
    row.add_child(copy)

    copy.add_child(_eyebrow("FEATURED INVESTIGATION  /  MONSOON CITY"))
    var headline := _label("Step inside the systems\nthat shape our world.", 31, TEXT_MAIN, true)
    headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(headline)

    var description := _label("Investigate real observations, change the conditions, and see what follows. Every lab keeps measured evidence, model outputs and assumptions distinct.", 13, TEXT_MUTED)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.custom_minimum_size.y = 42
    copy.add_child(description)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 9)
    copy.add_child(actions)
    var explore := _action_button("ENTER MONSOON CITY  ↗", true, ACCENT)
    explore.pressed.connect(func() -> void: mission_selected.emit(&"monsoon_city"))
    actions.add_child(explore)
    var browse := _action_button("BROWSE LIBRARY", false, SURFACE_RAISED)
    browse.pressed.connect(_focus_library)
    actions.add_child(browse)

    var method := PanelContainer.new()
    method.custom_minimum_size = Vector2(258, 165)
    method.add_theme_stylebox_override("panel", _panel_style(Color("#0B1826"), Color("#244154"), 15, 15))
    row.add_child(method)

    var method_stack := VBoxContainer.new()
    method_stack.add_theme_constant_override("separation", 9)
    method.add_child(method_stack)
    method_stack.add_child(_eyebrow("THE RIGOR METHOD"))
    method_stack.add_child(_method_step("01", "FORM A QUESTION", "Start with a testable idea."))
    method_stack.add_child(_method_step("02", "CHANGE ONE THING", "Control the conditions."))
    method_stack.add_child(_method_step("03", "READ THE EVIDENCE", "Compare, explain, repeat."))

    return card


func _method_step(number: String, heading: String, detail: String) -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 9)
    var number_label := _label(number, 11, ACCENT, true)
    number_label.custom_minimum_size.x = 20
    row.add_child(number_label)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 1)
    row.add_child(stack)
    stack.add_child(_label(heading, 9, TEXT_MAIN, true))
    stack.add_child(_label(detail, 9, TEXT_FAINT))
    return row


func _build_metrics() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    row.add_child(_metric_card("%02d" % _all_missions.size(), "INVESTIGATIONS"))
    row.add_child(_metric_card("%02d" % _get_discipline_count(), "SCIENTIFIC DOMAINS"))
    row.add_child(_metric_card("LOCAL", "RUNS WITHOUT CLOUD"))
    row.add_child(_metric_card("CITED", "SOURCE RECORDS"))
    return row


func _get_discipline_count() -> int:
    var disciplines: Dictionary = {}
    for mission: RigorMissionDefinition in _all_missions:
        disciplines[mission.discipline] = true
    return disciplines.size()


func _metric_card(value: String, caption: String) -> Control:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _panel_style(SURFACE, BORDER, 12, 12))
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 1)
    panel.add_child(stack)
    stack.add_child(_label(value, 19, ACCENT, true))
    stack.add_child(_label(caption, 8, TEXT_FAINT, true))
    return panel


func _build_library_heading() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    var stack := VBoxContainer.new()
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation", 3)
    row.add_child(stack)
    stack.add_child(_eyebrow("CHOOSE YOUR NEXT INVESTIGATION"))
    stack.add_child(_label("The expedition library", 21, TEXT_MAIN, true))
    stack.add_child(_label("Each workspace combines a scientific question, an explicit method and traceable evidence.", 11, TEXT_MUTED))

    _count_label = _label("", 10, ACCENT, true)
    _count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(_count_label)
    return row


func _build_filters() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)

    _search_input = LineEdit.new()
    _search_input.custom_minimum_size = Vector2(270, 40)
    _search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _search_input.placeholder_text = "Search topics, methods or datasets"
    _search_input.clear_button_enabled = true
    _search_input.add_theme_font_size_override("font_size", 12)
    _search_input.add_theme_color_override("font_color", TEXT_MAIN)
    _search_input.add_theme_color_override("font_placeholder_color", TEXT_FAINT)
    _search_input.add_theme_stylebox_override("normal", _input_style())
    _search_input.add_theme_stylebox_override("focus", _input_style(true))
    _search_input.text_changed.connect(_on_search_changed)
    row.add_child(_search_input)

    _discipline_filter = OptionButton.new()
    _discipline_filter.custom_minimum_size = Vector2(210, 40)
    _discipline_filter.add_theme_font_size_override("font_size", 11)
    _discipline_filter.add_theme_stylebox_override("normal", _input_style())
    _discipline_filter.add_theme_stylebox_override("hover", _input_style(true))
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
    row.add_child(_discipline_filter)
    return row


func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.custom_minimum_size.y = 25
    row.add_theme_constant_override("separation", 10)
    _notice_label = _label("READY  /  SCIENTIFIC MODELS RUN LOCALLY  /  SOURCE LIMITS ARE SHOWN IN EACH LAB", 8, TEXT_FAINT, true)
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_notice_label)
    var return_button := Button.new()
    return_button.text = "RETURN TO CAMPUS"
    return_button.flat = true
    return_button.add_theme_font_size_override("font_size", 9)
    return_button.add_theme_color_override("font_color", TEXT_MUTED)
    return_button.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(return_button)
    return row


func _refresh_layout() -> void:
    if not is_instance_valid(_mission_grid):
        return
    var width := get_viewport_rect().size.x
    _mission_grid.columns = 3 if width >= 1320.0 else 2 if width >= 820.0 else 1
    var horizontal_margin := 48 if width >= 1100.0 else 28 if width >= 720.0 else 14
    if is_instance_valid(_page_margin):
        _page_margin.add_theme_constant_override("margin_left", horizontal_margin)
        _page_margin.add_theme_constant_override("margin_right", horizontal_margin)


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
        card.custom_minimum_size = Vector2(340, 304)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission)
        card.launch_requested.connect(_on_mission_selected)
        _mission_grid.add_child(card)
        visible_count += 1

    if visible_count == 0:
        var empty := PanelContainer.new()
        empty.custom_minimum_size = Vector2(0, 110)
        empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        empty.add_theme_stylebox_override("panel", _panel_style(SURFACE, BORDER, 12, 18))
        var empty_label := _label("NO MATCHES  /  Try another keyword or choose a different discipline.", 12, TEXT_MUTED)
        empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        empty.add_child(empty_label)
        _mission_grid.add_child(empty)

    if is_instance_valid(_count_label):
        _count_label.text = "%02d  /  %02d SHOWN" % [visible_count, _all_missions.size()]


func _focus_library() -> void:
    if is_instance_valid(_search_input):
        _search_input.grab_focus()
    if is_instance_valid(_scroll):
        _scroll.scroll_vertical = 0


func _on_search_changed(_value: String) -> void:
    _refresh_missions()


func _on_discipline_selected(index: int) -> void:
    _selected_discipline = str(_discipline_filter.get_item_metadata(index))
    _refresh_missions()


func _on_mission_selected(mission_id: StringName) -> void:
    mission_selected.emit(mission_id)


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.35))
        label.add_theme_constant_override("shadow_offset_x", 1)
        label.add_theme_constant_override("shadow_offset_y", 1)
    return label


func _eyebrow(value: String) -> Label:
    var label := _label(value, 9, ACCENT, true)
    label.add_theme_constant_override("outline_size", 0)
    return label


func _action_button(value: String, primary: bool, color: Color) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size = Vector2(0, 39)
    button.add_theme_font_size_override("font_size", 10)
    button.add_theme_color_override("font_color", Color("#07151D") if primary else TEXT_MAIN)
    button.add_theme_color_override("font_hover_color", Color("#07151D") if primary else TEXT_MAIN)
    button.add_theme_stylebox_override("normal", _button_style(color, primary))
    button.add_theme_stylebox_override("hover", _button_style(color.lightened(0.13), primary))
    button.add_theme_stylebox_override("pressed", _button_style(color.darkened(0.14), primary))
    button.add_theme_stylebox_override("focus", _button_style(color.lightened(0.08), primary))
    return button


func _button_style(color: Color, primary: bool) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = color.lightened(0.14) if primary else BORDER
    style.set_border_width_all(1)
    style.set_corner_radius_all(9)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style


func _panel_style(background: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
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


func _input_style(focused: bool = false) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = SURFACE_RAISED
    style.border_color = ACCENT if focused else BORDER
    style.set_border_width_all(1)
    style.set_corner_radius_all(9)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 8
    style.content_margin_bottom = 8
    return style
