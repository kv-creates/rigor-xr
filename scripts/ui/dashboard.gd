extends Control
class_name RigorDashboard

signal mission_selected(mission_id: StringName)
signal xr_requested
signal desktop_requested
signal quit_requested

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MissionCardScript = preload("res://scripts/ui/mission_card.gd")
const LearningProgressScript = preload("res://scripts/core/learning_progress.gd")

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
        _progress_label.text = "%d OF %d WORLDS COMPLETED" % [LearningProgressScript.get_completed_count(), _all_missions.size()]
    if is_instance_valid(_mission_grid):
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
    ambient.color = Color(0.12, 0.38, 0.36, 0.10)
    ambient.position = Vector2(-170.0, -220.0)
    ambient.size = Vector2(780.0, 500.0)
    ambient.rotation = deg_to_rad(-12.0)
    ambient.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(ambient)

    _page_margin = MarginContainer.new()
    _page_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _page_margin.add_theme_constant_override("margin_left", 48)
    _page_margin.add_theme_constant_override("margin_right", 48)
    _page_margin.add_theme_constant_override("margin_top", 22)
    _page_margin.add_theme_constant_override("margin_bottom", 18)
    add_child(_page_margin)

    var page := VBoxContainer.new()
    page.add_theme_constant_override("separation", 14)
    _page_margin.add_child(page)
    page.add_child(_build_header())

    _scroll = ScrollContainer.new()
    _scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    page.add_child(_scroll)

    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 17)
    _scroll.add_child(content)
    content.add_child(_build_hero())
    content.add_child(_build_learning_summary())
    content.add_child(_build_world_heading())
    content.add_child(_build_search())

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
    row.custom_minimum_size.y = 46
    row.add_theme_constant_override("separation", 12)

    var mark_panel := PanelContainer.new()
    mark_panel.custom_minimum_size = Vector2(42, 42)
    mark_panel.add_theme_stylebox_override("panel", _panel_style(ACCENT, ACCENT, 13, 0))
    row.add_child(mark_panel)
    var mark := Label.new()
    mark.text = "R"
    mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    mark.add_theme_color_override("font_color", Color("#07151D"))
    mark.add_theme_font_size_override("font_size", 24)
    mark_panel.add_child(mark)

    var brand := VBoxContainer.new()
    brand.add_theme_constant_override("separation", 0)
    brand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    row.add_child(brand)
    brand.add_child(_label("RIGOR", 17, TEXT_MAIN, true))
    brand.add_child(_label("SPATIAL LEARNING STUDIO", 8, TEXT_FAINT, true))

    var spacer := Control.new()
    spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(spacer)

    var local_label := _label("●  PRIVATE · RUNS LOCALLY", 9, Color("#A9DCC5"), true)
    row.add_child(local_label)
    var educator := _action_button("EDUCATOR VIEW", false)
    educator.custom_minimum_size = Vector2(122, 38)
    educator.pressed.connect(_open_educator_view)
    row.add_child(educator)
    var desktop := _action_button("DESKTOP", false)
    desktop.custom_minimum_size = Vector2(94, 38)
    desktop.pressed.connect(func() -> void: desktop_requested.emit())
    row.add_child(desktop)
    var headset := _action_button("ENTER XR  ↗", true)
    headset.custom_minimum_size = Vector2(122, 38)
    headset.pressed.connect(func() -> void: xr_requested.emit())
    row.add_child(headset)
    return row


func _build_hero() -> Control:
    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(0, 204)
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", _panel_style(Color("#102637"), Color("#2D5861"), 24, 24))

    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 24)
    card.add_child(row)

    var copy := VBoxContainer.new()
    copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    copy.add_theme_constant_override("separation", 8)
    row.add_child(copy)
    copy.add_child(_eyebrow("FEATURED WORLD  /  CITY UNDER RAIN"))
    var headline := _label("Can you keep a city\nabove water?", 31, TEXT_MAIN, true)
    headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    copy.add_child(headline)
    var description := _label("Step into a neighbourhood before a monsoon storm. Change the streets, gardens and storage. Then watch the whole place respond.", 12, TEXT_MUTED)
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.custom_minimum_size.y = 36
    copy.add_child(description)

    var actions := HBoxContainer.new()
    actions.add_theme_constant_override("separation", 9)
    copy.add_child(actions)
    var explore := _action_button("START THE CHALLENGE  ↗", true)
    explore.pressed.connect(func() -> void: mission_selected.emit(&"monsoon_city"))
    actions.add_child(explore)
    var browse := _action_button("EXPLORE WORLDS", false)
    browse.pressed.connect(_focus_library)
    actions.add_child(browse)

    var method := PanelContainer.new()
    method.custom_minimum_size = Vector2(258, 154)
    method.add_theme_stylebox_override("panel", _panel_style(Color("#091722"), Color("#284857"), 18, 15))
    row.add_child(method)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 10)
    method.add_child(stack)
    stack.add_child(_eyebrow("HOW LEARNING WORKS"))
    stack.add_child(_method_step("01", "STEP INSIDE", "See the idea in 3D."))
    stack.add_child(_method_step("02", "TRY IT", "Change something and observe."))
    stack.add_child(_method_step("03", "SHOW MASTERY", "Prove what you understood."))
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
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    row.add_child(_metric_card("04", "IMMERSIVE WORLDS"))
    row.add_child(_metric_card("3D", "LEARN BY DOING"))
    var progress := _metric_card("—", "YOUR LEARNING PATH")
    _progress_label = _label("%d OF %d WORLDS COMPLETED" % [LearningProgressScript.get_completed_count(), _all_missions.size()], 9, ACCENT, true)
    (progress.get_child(0) as VBoxContainer).add_child(_progress_label)
    row.add_child(progress)
    return row


func _build_world_heading() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)
    var stack := VBoxContainer.new()
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation", 2)
    row.add_child(stack)
    stack.add_child(_eyebrow("CHOOSE A WORLD"))
    stack.add_child(_label("Learn by stepping inside.", 21, TEXT_MAIN, true))
    stack.add_child(_label("Every world has a real challenge, a responsive 3D model and a mastery check.", 10, TEXT_MUTED))
    _count_label = _label("", 9, ACCENT, true)
    _count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    row.add_child(_count_label)
    return row


func _build_search() -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 10)
    _search_input = LineEdit.new()
    _search_input.custom_minimum_size = Vector2(0, 38)
    _search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _search_input.placeholder_text = "Find a world: rain, bridge, swing, particles…"
    _search_input.clear_button_enabled = true
    _search_input.add_theme_font_size_override("font_size", 11)
    _search_input.add_theme_color_override("font_color", TEXT_MAIN)
    _search_input.add_theme_stylebox_override("normal", _input_style())
    _search_input.add_theme_stylebox_override("focus", _input_style(true))
    _search_input.text_changed.connect(_on_search_changed)
    row.add_child(_search_input)
    return row


func _build_footer() -> Control:
    var row := HBoxContainer.new()
    row.custom_minimum_size.y = 22
    _notice_label = _label("DESKTOP + OPENXR  /  A SPATIAL LEARNING EXPERIENCE", 8, TEXT_FAINT, true)
    _notice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(_notice_label)
    var return_button := Button.new()
    return_button.text = "CLOSE"
    return_button.flat = true
    return_button.add_theme_font_size_override("font_size", 9)
    return_button.add_theme_color_override("font_color", TEXT_MUTED)
    return_button.pressed.connect(func() -> void: quit_requested.emit())
    row.add_child(return_button)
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
    return "Educational model. Review the in-world assumptions before applying it outside the lesson."


func _close_educator_view() -> void:
    if is_instance_valid(_educator_overlay):
        _educator_overlay.queue_free()
    _educator_overlay = null


func _refresh_layout() -> void:
    if not is_instance_valid(_mission_grid):
        return
    var width := get_viewport_rect().size.x
    _mission_grid.columns = 2 if width >= 1080.0 else 1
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
        var searchable := (mission.title + " " + mission.discipline + " " + mission.description + " " + mission.learning_outcome).to_lower()
        if not query.is_empty() and not searchable.contains(query):
            continue
        var card := MissionCardScript.new() as RigorMissionCard
        card.custom_minimum_size = Vector2(460, 252)
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.configure(mission, _progress_records.get(String(mission.mission_id), {}))
        card.launch_requested.connect(_on_mission_selected)
        _mission_grid.add_child(card)
        visible_count += 1
    if visible_count == 0:
        var empty := PanelContainer.new()
        empty.custom_minimum_size = Vector2(0, 90)
        empty.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        empty.add_theme_stylebox_override("panel", _panel_style(SURFACE, BORDER, 14, 18))
        var message := _label("No matching worlds. Try another word.", 11, TEXT_MUTED)
        message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        empty.add_child(message)
        _mission_grid.add_child(empty)
    if is_instance_valid(_count_label):
        _count_label.text = "%d WORLDS" % visible_count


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
