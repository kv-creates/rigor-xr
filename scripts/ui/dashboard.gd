extends Control
class_name RigorDashboard

signal mission_selected(mission_id: StringName)
signal xr_requested
signal desktop_requested
signal quit_requested

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MissionCardScript = preload("res://scripts/ui/mission_card.gd")
const OrbitalGlowScript = preload("res://scripts/ui/orbital_glow.gd")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")

const HERO_BG_PATH := "res://assets/dashboard/hero_backdrop.jpg"
const ICON_DESKTOP := "res://assets/dashboard/icons/icon_desktop.svg"
const ICON_HEADSET := "res://assets/dashboard/icons/icon_headset.svg"
const ICON_FLASK := "res://assets/dashboard/icons/icon_flask.svg"
const ICON_SEARCH := "res://assets/dashboard/icons/icon_search.svg"
const ICON_POWER := "res://assets/dashboard/icons/icon_power.svg"

const CANVAS_BG := Color("#0B0E14")
const HAIRLINE := Color("#1E242F")
const WARM_GOLD := Color("#E4BA6C")

var _notice_label: Label
var _search_input: LineEdit
var _discipline_filter: OptionButton
var _mission_grid: GridContainer
var _empty_state: PanelContainer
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
    background.color = CANVAS_BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    # Subtle atmospheric planet-horizon backdrop (original local asset)
    if ResourceLoader.exists(HERO_BG_PATH):
        var bg_tex := TextureRect.new()
        bg_tex.texture = load(HERO_BG_PATH) as Texture2D
        bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        bg_tex.modulate = Color(1.0, 1.0, 1.0, 0.85)
        bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(bg_tex)

    # Luminous warm-gold orbital arc overlay behind & right of "Replicate."
    var glow := OrbitalGlowScript.new() as Control
    glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(glow)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 34)
    margin.add_theme_constant_override("margin_right", 34)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 14)
    add_child(margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 18)
    margin.add_child(page)

    page.add_child(_build_header())
    page.add_child(_build_hero())
    page.add_child(_build_controls_row())

    # Scrollable mission grid (all 9 fit comfortably on one 1440x900 screen)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(scroll)

    var grid_wrap := VBoxContainer.new()
    grid_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(grid_wrap)

    _mission_grid = GridContainer.new()
    _mission_grid.columns = 3
    _mission_grid.add_theme_constant_override("h_separation", 16)
    _mission_grid.add_theme_constant_override("v_separation", 14)
    _mission_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid_wrap.add_child(_mission_grid)

    _empty_state = _build_empty_state()
    _empty_state.visible = false
    grid_wrap.add_child(_empty_state)

    var footer_rule := ColorRect.new()
    footer_rule.color = HAIRLINE
    footer_rule.custom_minimum_size = Vector2(0, 1)
    page.add_child(footer_rule)

    page.add_child(_build_footer())
    _refresh_layout()


func _build_header() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    row.alignment = BoxContainer.ALIGNMENT_CENTER

    var brand_mark := PanelContainer.new()
    brand_mark.custom_minimum_size = Vector2(36, 36)
    brand_mark.add_theme_stylebox_override("panel", ThemeTokens.make_box(WARM_GOLD, Color.TRANSPARENT, 9, 0, 0, 0))
    row.add_child(brand_mark)

    var mark := Label.new()
    mark.text = "R"
    mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark.add_theme_color_override("font_color", Color("#16120B"))
    mark.add_theme_font_size_override("font_size", 20)
    brand_mark.add_child(mark)

    var name_label := Label.new()
    name_label.text = "RIGOR XR"
    name_label.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    name_label.add_theme_font_size_override("font_size", 17)
    row.add_child(name_label)

    var pipe := Label.new()
    pipe.text = "|"
    pipe.add_theme_color_override("font_color", Color("#39414E"))
    pipe.add_theme_font_size_override("font_size", 14)
    row.add_child(pipe)

    var tagline := Label.new()
    tagline.text = "Local-first science lab"
    tagline.add_theme_color_override("font_color", Color("#A4ADBC"))
    tagline.add_theme_font_size_override("font_size", 12)
    row.add_child(tagline)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    # Desktop control with crisp monitor icon
    var desktop := Button.new()
    desktop.text = " Desktop"
    if ResourceLoader.exists(ICON_DESKTOP):
        desktop.icon = load(ICON_DESKTOP) as Texture2D
    desktop.focus_mode = Control.FOCUS_ALL
    desktop.custom_minimum_size = Vector2(114, 38)
    desktop.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    desktop.add_theme_constant_override("h_separation", 6)
    desktop.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    desktop.add_theme_color_override("font_hover_color", WARM_GOLD)
    desktop.add_theme_font_size_override("font_size", 12)
    desktop.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color(0.11, 0.13, 0.17, 0.90), Color("#323B4B"), 19, 1, 16, 8))
    desktop.add_theme_stylebox_override("hover", ThemeTokens.make_box(Color("#1F2530"), WARM_GOLD, 19, 1, 16, 8))
    desktop.add_theme_stylebox_override("pressed", ThemeTokens.make_box(Color("#171B24"), WARM_GOLD, 19, 1, 16, 8))
    desktop.add_theme_stylebox_override("focus", ThemeTokens.make_box(Color("#1A202B"), ThemeTokens.BORDER_FOCUS, 19, 2, 16, 8))
    desktop.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop)

    # Headset CTA with crisp XR headset icon
    var headset := Button.new()
    headset.text = " Enter headset mode"
    if ResourceLoader.exists(ICON_HEADSET):
        headset.icon = load(ICON_HEADSET) as Texture2D
    ThemeTokens.apply_primary_button(headset, WARM_GOLD, 38.0)
    headset.add_theme_constant_override("h_separation", 6)
    headset.add_theme_stylebox_override("normal", ThemeTokens.make_box(WARM_GOLD, Color.TRANSPARENT, 19, 0, 18, 8))
    headset.add_theme_stylebox_override("hover", ThemeTokens.make_box(WARM_GOLD.lightened(0.12), Color.TRANSPARENT, 19, 0, 18, 8))
    headset.add_theme_stylebox_override("pressed", ThemeTokens.make_box(WARM_GOLD.darkened(0.14), Color.TRANSPARENT, 19, 0, 18, 8))
    headset.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset)
    return row


func _build_hero() -> Control:
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 6)

    var headline_row := HBoxContainer.new()
    headline_row.add_theme_constant_override("separation", 0)
    box.add_child(headline_row)

    var h1 := Label.new()
    h1.text = "Predict. Experiment. "
    h1.add_theme_color_override("font_color", Color("#F5F3EE"))
    h1.add_theme_font_size_override("font_size", 40)
    headline_row.add_child(h1)

    var h1_accent := Label.new()
    h1_accent.text = "Replicate."
    h1_accent.add_theme_color_override("font_color", WARM_GOLD)
    h1_accent.add_theme_font_size_override("font_size", 40)
    headline_row.add_child(h1_accent)

    var subtitle := Label.new()
    subtitle.text = "Explore real published observations alongside transparent models.\nLock a hypothesis before running, then export a blind protocol."
    subtitle.add_theme_color_override("font_color", Color("#B6BECA"))
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    box.add_child(subtitle)
    return box


func _build_controls_row() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    row.alignment = BoxContainer.ALIGNMENT_CENTER

    # Expeditions pill with flask icon
    var count_pill := PanelContainer.new()
    count_pill.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.10, 0.12, 0.15, 0.90), Color("#2A3240"), 19, 1, 14, 7))
    row.add_child(count_pill)

    var count_row := HBoxContainer.new()
    count_row.add_theme_constant_override("separation", 8)
    count_row.alignment = BoxContainer.ALIGNMENT_CENTER
    count_pill.add_child(count_row)

    if ResourceLoader.exists(ICON_FLASK):
        var flask := TextureRect.new()
        flask.texture = load(ICON_FLASK) as Texture2D
        flask.custom_minimum_size = Vector2(15, 15)
        flask.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        flask.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        count_row.add_child(flask)

    var exp_lbl := Label.new()
    exp_lbl.text = "Expeditions"
    exp_lbl.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    exp_lbl.add_theme_font_size_override("font_size", 12)
    count_row.add_child(exp_lbl)

    var sep := Label.new()
    sep.text = "|"
    sep.add_theme_color_override("font_color", Color("#39414E"))
    sep.add_theme_font_size_override("font_size", 11)
    count_row.add_child(sep)

    _count_label = Label.new()
    _count_label.add_theme_color_override("font_color", Color("#A4ADBC"))
    _count_label.add_theme_font_size_override("font_size", 12)
    count_row.add_child(_count_label)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    _search_input = LineEdit.new()
    _search_input.custom_minimum_size = Vector2(310, 38)
    _search_input.placeholder_text = "Search missions or sources..."
    _search_input.clear_button_enabled = true
    if ResourceLoader.exists(ICON_SEARCH):
        _search_input.right_icon = load(ICON_SEARCH) as Texture2D
    ThemeTokens.apply_input(_search_input, 38.0)
    _search_input.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color(0.08, 0.10, 0.13, 0.92), Color("#2A3240"), 19, 1, 16, 7))
    _search_input.add_theme_stylebox_override("focus", ThemeTokens.make_box(Color(0.09, 0.11, 0.14, 0.96), WARM_GOLD, 19, 2, 16, 7))
    _search_input.text_changed.connect(_on_search_changed)
    row.add_child(_search_input)

    _discipline_filter = OptionButton.new()
    _discipline_filter.custom_minimum_size = Vector2(196, 38)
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
    ThemeTokens.apply_option_button(_discipline_filter, 38.0)
    _discipline_filter.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color(0.08, 0.10, 0.13, 0.92), Color("#2A3240"), 19, 1, 16, 7))
    _discipline_filter.add_theme_stylebox_override("hover", ThemeTokens.make_box(Color("#1A202B"), WARM_GOLD, 19, 1, 16, 7))
    _discipline_filter.item_selected.connect(_on_discipline_selected)
    row.add_child(_discipline_filter)
    return row


func _build_empty_state() -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.08, 0.10, 0.13, 0.9), Color("#232A37"), 12, 1, 28, 32))
    var box := VBoxContainer.new()
    box.add_theme_constant_override("separation", 10)
    box.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(box)

    var heading := Label.new()
    heading.text = "No matching missions"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    heading.add_theme_font_size_override("font_size", 16)
    box.add_child(heading)

    var detail := Label.new()
    detail.text = "Try a different keyword or reset the discipline filter."
    detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    detail.add_theme_color_override("font_color", ThemeTokens.TEXT_MUTED)
    detail.add_theme_font_size_override("font_size", 12)
    box.add_child(detail)

    var reset_row := HBoxContainer.new()
    reset_row.alignment = BoxContainer.ALIGNMENT_CENTER
    box.add_child(reset_row)
    var reset_btn := Button.new()
    reset_btn.text = "Clear filters"
    ThemeTokens.apply_secondary_button(reset_btn, 36.0)
    reset_btn.pressed.connect(_clear_filters)
    reset_row.add_child(reset_btn)
    return panel


func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.alignment = BoxContainer.ALIGNMENT_CENTER

    var dot := PanelContainer.new()
    dot.custom_minimum_size = Vector2(7, 7)
    dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    dot.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.STATUS_SUCCESS, Color.TRANSPARENT, 4, 0, 0, 0))
    row.add_child(dot)

    _notice_label = Label.new()
    _notice_label.text = "Offline-ready — All scientific calculations run locally with full source attribution"
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _notice_label.add_theme_color_override("font_color", Color("#9CA5B4"))
    _notice_label.add_theme_font_size_override("font_size", 11)
    row.add_child(_notice_label)

    var quit_label := Label.new()
    quit_label.text = "Quit"
    quit_label.add_theme_color_override("font_color", Color("#B6BECA"))
    quit_label.add_theme_font_size_override("font_size", 11)
    quit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(quit_label)

    # Circular dark Quit button with centered power icon
    var quit := Button.new()
    quit.custom_minimum_size = Vector2(32, 32)
    quit.focus_mode = Control.FOCUS_ALL
    quit.tooltip_text = "Quit RIGOR XR"
    quit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    if ResourceLoader.exists(ICON_POWER):
        quit.icon = load(ICON_POWER) as Texture2D
        quit.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    quit.add_theme_stylebox_override("normal", ThemeTokens.make_box(Color("#1A202B"), Color("#303848"), 16, 1, 6, 6))
    quit.add_theme_stylebox_override("hover", ThemeTokens.make_box(Color("#2D2226"), Color("#E87C7C"), 16, 1, 6, 6))
    quit.add_theme_stylebox_override("pressed", ThemeTokens.make_box(Color("#3F282C"), Color("#E87C7C"), 16, 1, 6, 6))
    quit.add_theme_stylebox_override("focus", ThemeTokens.make_box(Color("#212836"), ThemeTokens.BORDER_FOCUS, 16, 2, 6, 6))
    quit.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(quit)
    return row


func _clear_filters() -> void:
    if is_instance_valid(_search_input):
        _search_input.text = ""
    if is_instance_valid(_discipline_filter):
        _discipline_filter.select(0)
    _selected_discipline = "ALL DISCIPLINES"
    _refresh_missions()


func _on_search_changed(_value: String) -> void:
    _refresh_missions()


func _on_discipline_selected(index: int) -> void:
    _selected_discipline = str(_discipline_filter.get_item_metadata(index))
    _refresh_missions()


func _refresh_layout() -> void:
    if not is_instance_valid(_mission_grid):
        return
    var w := get_viewport_rect().size.x
    if w >= 1220.0:
        _mission_grid.columns = 3
    elif w >= 860.0:
        _mission_grid.columns = 2
    else:
        _mission_grid.columns = 1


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
        card.custom_minimum_size = Vector2(310, 174)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission)
        card.launch_requested.connect(_on_mission_selected)
        _mission_grid.add_child(card)
        visible_count += 1

    if is_instance_valid(_empty_state):
        _empty_state.visible = visible_count == 0
    if is_instance_valid(_count_label):
        _count_label.text = str(visible_count) + " / " + str(_all_missions.size()) + " tracks"


func _on_mission_selected(mission_id: StringName) -> void:
    mission_selected.emit(mission_id)
