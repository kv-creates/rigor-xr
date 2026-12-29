extends Control
class_name RigorDashboard

signal mission_selected(mission_id: StringName)
signal xr_requested
signal desktop_requested
signal quit_requested

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MissionCardScript = preload("res://scripts/ui/mission_card.gd")
const LearningProgressScript = preload("res://scripts/core/learning_progress.gd")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")

const BG := Color("#07111A")
const SURFACE := Color("#101D2A")
const RAISED := Color("#152535")
const BORDER := Color("#2A4154")
const TEXT_MAIN := Color("#F3F7FA")
const TEXT_MUTED := Color("#A9B9C7")
const TEXT_FAINT := Color("#758C9F")
const ACCENT := Color("#9ADFD8")

var _notice_label: Label
var _search_input: LineEdit
var _discipline_filter: OptionButton
var _mission_grid: GridContainer
var _count_label: Label
var _scroll: ScrollContainer
var _page_margin: MarginContainer
var _progress_label: Label
var _educator_overlay: Control
var _all_missions: Array[RigorMissionDefinition] = []
var _progress_records: Dictionary = {}
var _selected_discipline := "ALL DISCIPLINES"


func _ready() -> void:
    _all_missions = MissionCatalogScript.get_all()
    _all_missions.sort_custom(func(a: RigorMissionDefinition, b: RigorMissionDefinition) -> bool:
        return a.mission_id == &"monsoon_city" and b.mission_id != &"monsoon_city"
    )
    refresh_progress()
    _build()
    if not get_viewport().size_changed.is_connected(_refresh_layout):
        get_viewport().size_changed.connect(_refresh_layout)
    _refresh_missions()


func refresh_progress() -> void:
    _progress_records = LearningProgressScript.load_records()
    if is_instance_valid(_progress_label):
        _progress_label.text = "%02d / %02d DONE" % [LearningProgressScript.get_completed_count(), _all_missions.size()]
    if is_instance_valid(_mission_grid):
        _refresh_missions()


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func _build() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP

    var background := ColorRect.new()
    background.color = Color("#080D12")
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var atmosphere := ColorRect.new()
    atmosphere.color = Color(0.18, 0.40, 0.43, 0.10)
    atmosphere.position = Vector2(-180.0, -240.0)
    atmosphere.size = Vector2(900.0, 570.0)
    atmosphere.rotation = deg_to_rad(-14.0)
    atmosphere.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(atmosphere)

    _page_margin = MarginContainer.new()
    _page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _page_margin.add_theme_constant_override("margin_left", 34)
    _page_margin.add_theme_constant_override("margin_right", 34)
    _page_margin.add_theme_constant_override("margin_top", 18)
    _page_margin.add_theme_constant_override("margin_bottom", 14)
    add_child(_page_margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 12)
    _page_margin.add_child(page)
    page.add_child(_build_header())

    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(_scroll)

    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 12)
    _scroll.add_child(content)

    content.add_child(_build_hero())
    content.add_child(_build_learning_summary())

    var library_row := HBoxContainer.new()
    library_row.add_theme_constant_override("separation", 14)
    content.add_child(library_row)
    library_row.add_child(_build_world_heading())
    library_row.add_child(_build_search())

    _mission_grid = GridContainer.new()
    _mission_grid.name = "LearningWorldGrid"
    _mission_grid.columns = 2
    _mission_grid.add_theme_constant_override("h_separation", 14)
    _mission_grid.add_theme_constant_override("v_separation", 14)
    _mission_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(_mission_grid)

    page.add_child(_build_footer())
    _refresh_layout()

func _build_header() -> Control:
    var row := HBoxContainer.new()
    row.custom_minimum_size.y = 42
    row.add_theme_constant_override("separation", 10)
    row.alignment = BoxContainer.ALIGNMENT_CENTER

    var mark_panel := PanelContainer.new()
    mark_panel.custom_minimum_size = Vector2(36, 36)
    mark_panel.add_theme_stylebox_override("panel", _panel_style(Color("#B4DDD1"), Color("#B4DDD1"), 11, 0))
    row.add_child(mark_panel)
    var mark := Label.new()
    mark.text = "R"
    mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark.add_theme_color_override("font_color", Color("#0A1518"))
    mark.add_theme_font_size_override("font_size", 21)
    mark_panel.add_child(mark)

    row.add_child(_label("RIGOR XR", 16, TEXT_MAIN, true))
    var local_pill := PanelContainer.new()
    local_pill.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color("#152522"), Color("#31584E"), 12, 1, 9, 4))
    var local_label := _label("● LOCAL", 8, Color("#A7DCC3"), true)
    local_pill.add_child(local_label)
    row.add_child(local_pill)

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    var educator := _action_button("TEACHER", false)
    educator.tooltip_text = "Open local educator progress"
    educator.custom_minimum_size = Vector2(90, 34)
    educator.pressed.connect(_open_educator_view)
    row.add_child(educator)

    var desktop := _action_button("DESKTOP", false)
    desktop.custom_minimum_size = Vector2(86, 34)
    desktop.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop)

    var headset := _action_button("ENTER XR ↗", true)
    headset.custom_minimum_size = Vector2(104, 34)
    headset.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset)
    return row

func _build_hero() -> Control:
    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(0, 166)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", _panel_style(Color("#111D24"), Color("#334C52"), 22, 18))
    card.clip_contents = true

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 18)
    card.add_child(row)

    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    copy.add_theme_constant_override("separation", 7)
    row.add_child(copy)
    copy.add_child(_eyebrow("SPATIAL LEARNING · 10 WORLDS"))
    var headline := _label("MAKE THE WORLD\nMOVE.", 29, TEXT_MAIN, true)
    headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(headline)
    var subline := _label("Explore. Change one thing. See what happens.", 11, TEXT_MUTED)
    copy.add_child(subline)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 8)
    copy.add_child(actions)
    var explore := _action_button("START CITY ↗", true)
    explore.custom_minimum_size = Vector2(120, 34)
    explore.pressed.connect(func() -> void: mission_selected.emit(&"monsoon_city"))
    actions.add_child(explore)
    var browse := _action_button("ALL WORLDS", false)
    browse.custom_minimum_size = Vector2(102, 34)
    browse.pressed.connect(_focus_library)
    actions.add_child(browse)

    var art_frame := Control.new()
    art_frame.custom_minimum_size = Vector2(350, 128)
    art_frame.size_flags_horizontal = Control.SIZE_SHRINK_END
    art_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
    art_frame.clip_contents = true
    row.add_child(art_frame)
    var art := TextureRect.new()
    if ResourceLoader.exists("res://assets/dashboard/world_city.svg"):
        art.texture = load("res://assets/dashboard/world_city.svg") as Texture2D
    art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    art.modulate = Color(0.78, 0.91, 0.89, 0.96)
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art_frame.add_child(art)
    var shade := ColorRect.new()
    shade.color = Color(0.02, 0.05, 0.06, 0.18)
    shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
    art_frame.add_child(shade)
    return card

func _method_step(number: String, heading: String, detail: String) -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    var number_label := _label(number, 10, ACCENT, true)
    number_label.custom_minimum_size.x = 18
    row.add_child(number_label)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 0)
    row.add_child(stack)
    stack.add_child(_label(heading, 9, TEXT_MAIN, true))
    stack.add_child(_label(detail, 8, TEXT_FAINT))
    return row


func _build_learning_summary() -> Control:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#111A20"), Color("#293B43"), 13, 10))
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 11)
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    panel.add_child(row)

    var completed := LearningProgressScript.get_completed_count()
    var count := _label("%02d / %02d" % [completed, _all_missions.size()], 16, ACCENT, true)
    row.add_child(count)
    var path_label := _label("MASTERED", 8, TEXT_FAINT, true)
    row.add_child(path_label)

    var progress_track := HBoxContainer.new()
    progress_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    progress_track.add_theme_constant_override("separation", 5)
    row.add_child(progress_track)
    for index in range(_all_missions.size()):
        var segment := ColorRect.new()
        segment.custom_minimum_size = Vector2(0, 5)
        segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        var record: Dictionary = _progress_records.get(String(_all_missions[index].mission_id), {})
        segment.color = ACCENT if bool(record.get("completed", false)) else Color("#34434A")
        progress_track.add_child(segment)

    _progress_label = _label("KEEP GOING" if completed < _all_missions.size() else "ALL WORLDS COMPLETE", 8, TEXT_MUTED, true)
    row.add_child(_progress_label)
    return panel

func _build_world_heading() -> Control:
    var stack := VBoxContainer.new()
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation", 2)
    stack.add_child(_eyebrow("EXPLORE"))
    stack.add_child(_label("Worlds", 19, TEXT_MAIN, true))
    _count_label = _label("", 8, ACCENT, true)
    stack.add_child(_count_label)
    return stack

func _build_search() -> Control:
    var row := HBoxContainer.new()
    row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.alignment = BoxContainer.ALIGNMENT_END
    _search_input = LineEdit.new()
    _search_input.custom_minimum_size = Vector2(220, 36)
    _search_input.size_flags_horizontal = Control.SIZE_SHRINK_END
    _search_input.placeholder_text = "⌕  Search worlds"
    _search_input.clear_button_enabled = true
    _search_input.add_theme_font_size_override("font_size", 10)
    _search_input.add_theme_color_override("font_color", TEXT_MAIN)
    _search_input.add_theme_stylebox_override("normal", _input_style())
    _search_input.add_theme_stylebox_override("focus", _input_style(true))
    _search_input.text_changed.connect(_on_search_changed)
    row.add_child(_search_input)
    return row

func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.custom_minimum_size.y = 18
    _notice_label = _label("WINDOWS  ·  OPENXR  ·  RUNS LOCALLY", 8, TEXT_FAINT, true)
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_notice_label)
    var close_button := Button.new()
    close_button.text = "EXIT"
    close_button.flat = true
    close_button.add_theme_font_size_override("font_size", 8)
    close_button.add_theme_color_override("font_color", TEXT_MUTED)
    close_button.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(close_button)
    return row

func _open_educator_view() -> void:
    _close_educator_view()
    _progress_records = LearningProgressScript.load_records()

    _educator_overlay = Control.new()
    _educator_overlay.name = "EducatorOverlay"
    _educator_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _educator_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_educator_overlay)

    var dim := ColorRect.new()
    dim.color = Color(0.012, 0.026, 0.042, 0.94)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    _educator_overlay.add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _educator_overlay.add_child(center)

    var panel := PanelContainer.new()
    panel.name = "EducatorProgressPanel"
    panel.custom_minimum_size = Vector2(820, 620)
    panel.add_theme_stylebox_override("panel", _panel_style(Color("#0D1B28"), Color("#355365"), 22, 24))
    center.add_child(panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)
    panel.add_child(content)

    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 10)
    content.add_child(header)
    var title_stack := VBoxContainer.new()
    title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_stack.add_theme_constant_override("separation", 3)
    header.add_child(title_stack)
    title_stack.add_child(_eyebrow("EDUCATOR SPACE  /  DEVICE-LOCAL REVIEW"))
    title_stack.add_child(_label("Learning progress", 25, TEXT_MAIN, true))
    var close := _action_button("CLOSE", false)
    close.custom_minimum_size = Vector2(86, 36)
    close.pressed.connect(_close_educator_view)
    header.add_child(close)

    var completed := LearningProgressScript.get_completed_count()
    var summary := PanelContainer.new()
    summary.add_theme_stylebox_override("panel", _panel_style(Color("#122B35"), Color("#315B60"), 13, 14))
    content.add_child(summary)
    var summary_row := HBoxContainer.new()
    summary_row.add_theme_constant_override("separation", 12)
    summary.add_child(summary_row)
    var metric := VBoxContainer.new()
    metric.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summary_row.add_child(metric)
    metric.add_child(_label("%02d / %02d WORLDS COMPLETED" % [completed, _all_missions.size()], 19, ACCENT, true))
    metric.add_child(_label("A local overview of completed learning checks on this device.", 10, TEXT_MUTED))
    summary_row.add_child(_label("NO ACCOUNT  ·  NO CLOUD SYNC", 9, Color("#A9DCC5"), true))

    var privacy := _label("This prototype stores progress on this device only. It does not collect student names, create separate class rosters or sync records to a teacher account.", 10, TEXT_FAINT)
    privacy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(privacy)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(scroll)
    var records := VBoxContainer.new()
    records.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    records.add_theme_constant_override("separation", 9)
    scroll.add_child(records)

    for mission: RigorMissionDefinition in _all_missions:
        records.add_child(_build_educator_record(mission))

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 8)
    content.add_child(footer)
    var footer_note := _label("TEACHER NOTES  /  MODEL SCOPE AND LEARNING OUTCOME", 8, TEXT_FAINT, true)
    footer_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    footer.add_child(footer_note)
    var close_bottom := _action_button("BACK TO WORLDS", true)
    close_bottom.pressed.connect(_close_educator_view)
    footer.add_child(close_bottom)


func _build_educator_record(mission: RigorMissionDefinition) -> Control:
    var record := PanelContainer.new()
    record.add_theme_stylebox_override("panel", _panel_style(Color("#101F2D"), BORDER, 13, 13))
    record.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 5)
    record.add_child(stack)

    var heading := HBoxContainer.new()
    heading.add_theme_constant_override("separation", 10)
    stack.add_child(heading)
    var world_name := _label(mission.title, 15, TEXT_MAIN, true)
    world_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    heading.add_child(world_name)

    var progress: Dictionary = _progress_records.get(String(mission.mission_id), {})
    var completed := bool(progress.get("completed", false))
    var score := float(progress.get("mastery_score", 0.0)) * 100.0
    var status := "CHECK COMPLETE  ·  %d%%" % roundi(score) if completed else "NOT COMPLETED"
    heading.add_child(_label(status, 9, Color("#9ADAB4") if completed else TEXT_FAINT, true))

    var evidence: Dictionary = progress.get("evidence", {})
    if completed:
        stack.add_child(_label("COMPLETED  /  " + str(progress.get("updated_at", "Date not recorded")), 9, Color("#9ABFB8")))

        var prediction := str(evidence.get("prediction", ""))
        if not prediction.is_empty():
            var prediction_line := _label("LEARNER PREDICTION  /  " + prediction, 9, TEXT_MUTED)
            prediction_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            stack.add_child(prediction_line)

        var evidence_parameters: Dictionary = evidence.get("parameters", {})
        var setup_summary := ""
        for parameter: Dictionary in mission.parameters:
            var parameter_id := str(parameter.get("id", ""))
            if not evidence_parameters.has(parameter_id):
                continue
            var value := float(evidence_parameters[parameter_id])
            var formatted := String.num_scientific(value) if absf(value) > 0.0 and absf(value) < 0.0001 else String.num(value, 3)
            var unit := str(parameter.get("unit", ""))
            if not unit.is_empty():
                formatted += " " + unit
            if not setup_summary.is_empty():
                setup_summary += "  ·  "
            setup_summary += str(parameter.get("label", parameter_id)) + ": " + formatted
        if not setup_summary.is_empty():
            var setup_line := _label("CHOSEN SETUP  /  " + setup_summary, 9, TEXT_MUTED)
            setup_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            stack.add_child(setup_line)

        var observation := str(evidence.get("observation", ""))
        if not observation.is_empty():
            var observation_line := _label("OBSERVED OUTPUT  /  " + observation, 9, Color("#A8D4C5"))
            observation_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            stack.add_child(observation_line)

        var responses: Array = evidence.get("responses", [])
        for response_index in range(responses.size()):
            var response: Dictionary = responses[response_index]
            var response_line := _label("CHECK %d  /  %s  →  %s  ·  %d attempt(s)" % [
                response_index + 1,
                str(response.get("question", "")),
                str(response.get("selected_answer", "")),
                int(response.get("attempts", 1))
            ], 9, ACCENT)
            response_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            stack.add_child(response_line)

        var check_total := int(evidence.get("questions_completed", responses.size()))
        var check_summary := _label("UNDERSTANDING CHECK  /  %d OF 3 CORRECT  ·  %d TOTAL ATTEMPTS" % [check_total, int(evidence.get("attempts", 0))], 9, Color("#9ADAB4"), true)
        stack.add_child(check_summary)
    else:
        stack.add_child(_label("No learning-check record on this device yet.", 9, TEXT_FAINT))

    var learning := _label("LEARNING GOAL  /  " + mission.learning_outcome, 10, TEXT_MUTED)
    learning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(learning)

    var model_note := _label("MODEL SCOPE  /  " + _educator_model_note(mission.mission_id), 10, TEXT_FAINT)
    model_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(model_note)

    var source := _label("SOURCE / BASIS  ·  " + mission.source_label, 9, Color("#829CAF"))
    source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    stack.add_child(source)
    return record


func _educator_model_note(mission_id: StringName) -> String:
    match mission_id:
        &"monsoon_city":
            return "Schematic one-hectare event-volume model. Assumes uniform rain, fixed runoff factors, green-space infiltration at 2.5× the soil rate, drainage first and detention second. It omits spatial routing and soil-saturation history; it is not a calibrated flood forecast."
        &"beam":
            return "Ideal simply supported elastic-beam model. It is not a structural safety assessment or a construction design."
        &"pendulum":
            return "Ideal finite-amplitude pendulum. Friction, rope elasticity and real-world measurement noise are not modelled."
        &"diffusion":
            return "Calculated Fickian concentration field. The visual shows a concentration profile, not individually tracked molecules."
        &"reaction_landscape":
            return "Arrhenius-style reaction-kinetics fit to a sourced rate table. The chamber is schematic, not a live chemical process or safety prediction."
        &"climate_co2":
            return "NOAA station and global marine-surface monthly observations. The world is a measurement comparison, not a climate forecast."
        &"earthquake_catalog":
            return "USGS-ComCat-derived historical event snapshot. Catalogue patterns are not an earthquake prediction or hazard forecast."
        &"openflume_piv":
            return "Measured OpenFlume PIV velocity profiles. The source condition code and source-reported standard deviation are preserved."
        &"exoplanet_population":
            return "NASA Exoplanet Archive PSCompPars snapshot. It is a selected catalogue sample, not an unbiased census or orbital simulation."
        &"battery_ocv":
            return "Source-measured 24-hour open-circuit-voltage relaxation traces. This is not a battery safety, state-of-health or remaining-life estimate."
        &"reaction_landscape":
            return "Arrhenius-style reaction-kinetics fit to a sourced rate table. The chamber is schematic and is not a live chemical process or safety prediction."
    return "Educational model. Review the in-world assumptions before applying it outside the lesson."


func _close_educator_view() -> void:
    if is_instance_valid(_educator_overlay):
        _educator_overlay.queue_free()
    _educator_overlay = null


func _refresh_layout() -> void:
    if not is_instance_valid(_mission_grid):
        return
    var width := get_viewport_rect().size.x
    _mission_grid.columns = 2 if width >= 1120.0 else 1
    var horizontal_margin := 34 if width >= 1120.0 else 22 if width >= 720.0 else 12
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
        var searchable := (mission.title + " " + mission.discipline + " " + mission.description + " " + mission.learning_outcome).to_lower()
        if not query.is_empty() and not searchable.contains(query):
            continue
        var card := MissionCardScript.new() as RigorMissionCard
        card.custom_minimum_size = Vector2(500, 204)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission, _progress_records.get(String(mission.mission_id), {}))
        card.launch_requested.connect(_on_mission_selected)
        _mission_grid.add_child(card)
        visible_count += 1

    if visible_count == 0:
        var empty := PanelContainer.new()
        empty.custom_minimum_size = Vector2(0, 72)
        empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        empty.add_theme_stylebox_override("panel", _panel_style(SURFACE, BORDER, 14, 14))
        var message := _label("No worlds found.", 11, TEXT_MUTED)
        message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        empty.add_child(message)
        _mission_grid.add_child(empty)
    if is_instance_valid(_count_label):
        _count_label.text = "%02d / %02d" % [visible_count, _all_missions.size()]

func _focus_library() -> void:
    if is_instance_valid(_search_input):
        _search_input.grab_focus()
    if is_instance_valid(_scroll):
        _scroll.scroll_vertical = 0


func _on_search_changed(_value: String) -> void:
    _refresh_missions()


func _on_mission_selected(mission_id: StringName) -> void:
    mission_selected.emit(mission_id)


func _metric_card(value: String, caption: String) -> Control:
    var panel := PanelContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.add_theme_stylebox_override("panel", _panel_style(SURFACE, BORDER, 13, 11))
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 2)
    panel.add_child(stack)
    stack.add_child(_label(value, 18, ACCENT, true))
    stack.add_child(_label(caption, 8, TEXT_FAINT, true))
    return panel


func _label(value: String, font_size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_constant_override("outline_size", 0)
    return label


func _eyebrow(value: String) -> Label:
    return _label(value, 9, ACCENT, true)


func _action_button(value: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size.y = 38
    button.add_theme_font_size_override("font_size", 9)
    button.add_theme_color_override("font_color", Color("#07151D") if primary else TEXT_MAIN)
    button.add_theme_stylebox_override("normal", _button_style(ACCENT if primary else RAISED))
    button.add_theme_stylebox_override("hover", _button_style(ACCENT.lightened(0.12) if primary else Color("#20394C")))
    return button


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


func _button_style(background: Color) -> StyleBoxFlat:
    return _panel_style(background, background, 10, 10)


func _input_style(focused: bool = false) -> StyleBoxFlat:
    return _panel_style(Color("#111F2D"), ACCENT if focused else BORDER, 10, 10)
