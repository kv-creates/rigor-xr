extends Control
class_name RigorExperimentHUD

const PANEL_BG := Color("#0D1927")
const TEXT_MAIN := Color("#F2F6FA")
const TEXT_MUTED := Color("#A4B5C4")
const ACCENT := Color("#73D8E3")
const ScenarioLibraryScript = preload("res://scripts/catalog/scenario_library.gd")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")
const WORLD_PROMPTS := {
    &"monsoon_city": "Shape the block. Test the storm.",
    &"beam": "Change the load. Watch the span.",
    &"pendulum": "Set the swing. Find its period.",
    &"diffusion": "Release particles. Watch them spread."
}

signal back_requested
signal prediction_locked(mission_id: StringName, prediction: Dictionary)
signal prediction_cleared
signal run_requested(mission_id: StringName, parameters: Dictionary)
signal export_protocol_requested(mission_id: StringName, parameters: Dictionary)
signal import_protocol_requested
signal evidence_passport_requested
signal ar_requested
signal mastery_completed(mission_id: StringName, score: float, evidence: Dictionary)

var _mission: RigorMissionDefinition
var _discipline_accent := Color("#E2B35F")
var _parameter_values: Dictionary = {}
var _parameter_controls: Dictionary = {}
var _parameter_value_labels: Dictionary = {}
var _parameter_units: Dictionary = {}
var _prediction_input: LineEdit
var _notice_label: Label
var _result_label: Label
var _lock_button: Button
var _run_button: Button
var _passport_button: Button
var _stage_gap: Control
var _assessment_panel: PanelContainer
var _assessment_title: Label
var _assessment_copy: Label
var _assessment_feedback: Label
var _assessment_progress: Label
var _assessment_options: VBoxContainer
var _assessment_steps: VBoxContainer
var _assessment_complete := false
var _assessment_correct_index := -1
var _assessment_attempts := 0
var _assessment_question_attempts := 0
var _assessment_question_index := 0
var _assessment_correct_count := 0
var _assessment_questions: Array = []
var _assessment_responses: Array[Dictionary] = []
var _last_result: Dictionary = {}
var _last_prediction_statement := ""
var _scenario_selector: OptionButton
var _scenario_hint: Label
var _scenario_definitions: Array[Dictionary] = []
var _applying_scenario := false
var _station_sheet: PanelContainer
var _prediction_choice_row: HBoxContainer
var _control_panel: PanelContainer
var _control_content: VBoxContainer
var _collapsed_rail: VBoxContainer
var _panel_collapsed := false
var _assessment_width_before_collapse := 0.0
var _assessment_min_width := 292.0
var _assessment_horizontal_flags := Control.SIZE_EXPAND_FILL


func _set_left_panel_collapsed(collapsed: bool) -> void:
    if not is_instance_valid(_control_panel) or not is_instance_valid(_control_content) or not is_instance_valid(_collapsed_rail):
        return
    if collapsed == _panel_collapsed:
        return
    if is_instance_valid(_assessment_panel):
        if collapsed:
            _assessment_width_before_collapse = maxf(_assessment_panel.size.x, _assessment_panel.custom_minimum_size.x)
            _assessment_min_width = _assessment_panel.custom_minimum_size.x
            _assessment_horizontal_flags = _assessment_panel.size_flags_horizontal
            _assessment_panel.custom_minimum_size.x = _assessment_width_before_collapse
            _assessment_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
        else:
            _assessment_panel.custom_minimum_size.x = _assessment_min_width
            _assessment_panel.size_flags_horizontal = _assessment_horizontal_flags
    _panel_collapsed = collapsed
    _control_content.visible = not collapsed
    _collapsed_rail.visible = collapsed
    _control_panel.custom_minimum_size.x = 44.0 if collapsed else 340.0
    _control_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.055, 0.085, 0.105, 0.94), Color("#38545C"), 18, 1, 5 if collapsed else 14, 8 if collapsed else 12))


func set_desktop_layout(enabled: bool) -> void:
    if is_instance_valid(_stage_gap):
        _stage_gap.visible = enabled
    if is_instance_valid(_assessment_panel):
        _assessment_panel.size_flags_stretch_ratio = 1.0


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _discipline_accent = ThemeTokens.discipline_accent(_mission.discipline)
    _scenario_definitions = ScenarioLibraryScript.get_scenarios(_mission.mission_id)
    _parameter_values.clear()
    _parameter_controls.clear()
    _parameter_value_labels.clear()
    _parameter_units.clear()
    for parameter: Dictionary in _mission.parameters:
        _parameter_values[str(parameter.get("id", ""))] = float(parameter.get("default", 0.0))
    _build()


func get_mission_id() -> StringName:
    return _mission.mission_id if _mission != null else &""


func apply_blind_protocol(protocol: Dictionary) -> void:
    if _mission == null or StringName(str(protocol.get("mission_id", ""))) != _mission.mission_id:
        show_notice("CAPSULE MISSION DOES NOT MATCH THE OPEN LAB.")
        return
    var parameters: Dictionary = protocol.get("parameters", {})
    for key: Variant in parameters:
        if _parameter_controls.has(str(key)):
            var parameter_control: Control = _parameter_controls[str(key)]
            if parameter_control is HSlider:
                (parameter_control as HSlider).value = float(parameters[key])
                _parameter_values[str(key)] = float(parameters[key])
            elif parameter_control is OptionButton:
                var option_button := parameter_control as OptionButton
                for option_index in range(option_button.item_count):
                    if is_equal_approx(float(option_button.get_item_metadata(option_index)), float(parameters[key])):
                        option_button.select(option_index)
                        _parameter_values[str(key)] = float(parameters[key])
                        if _parameter_value_labels.has(str(key)):
                            (_parameter_value_labels[str(key)] as Label).text = _format_value(float(parameters[key]), str(_parameter_units.get(str(key), "")))
                        break
    _prediction_input.text = ""
    _prediction_input.editable = true
    _lock_button.disabled = false
    _run_button.disabled = false
    prediction_cleared.emit()
    _reset_assessment()
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    _result_label.text = "Blind protocol loaded. Record your own prediction before running the replicated experiment."
    show_notice("BLIND PROTOCOL IMPORTED  /  ORIGINAL PREDICTION AND RESULT WERE NOT INCLUDED")


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func show_station_sheet(title_text: String, body_text: String) -> void:
    if is_instance_valid(_station_sheet):
        _station_sheet.queue_free()
    _station_sheet = PanelContainer.new()
    _station_sheet.name = "LabStationInfoSheet"
    _station_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    _station_sheet.position = Vector2(-245.0, -155.0)
    _station_sheet.custom_minimum_size = Vector2(490.0, 310.0)
    var sheet_style := StyleBoxFlat.new()
    sheet_style.bg_color = Color("#101F30")
    sheet_style.border_color = Color("#52738D")
    sheet_style.set_border_width_all(1)
    sheet_style.set_corner_radius_all(16)
    sheet_style.content_margin_left = 18
    sheet_style.content_margin_right = 18
    sheet_style.content_margin_top = 14
    sheet_style.content_margin_bottom = 14
    _station_sheet.add_theme_stylebox_override("panel", sheet_style)
    add_child(_station_sheet)
    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 12)
    _station_sheet.add_child(stack)
    var header := HBoxContainer.new()
    stack.add_child(header)
    var title := Label.new()
    title.text = title_text.to_upper()
    title.add_theme_color_override("font_color", ACCENT)
    title.add_theme_font_size_override("font_size", 15)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)
    var close := Button.new()
    close.text = "CLOSE"
    close.pressed.connect(func() -> void:
        if is_instance_valid(_station_sheet):
            _station_sheet.queue_free()
            _station_sheet = null
    )
    header.add_child(close)
    stack.add_child(HSeparator.new())
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    stack.add_child(scroll)
    var body := Label.new()
    body.text = body_text
    body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body.add_theme_color_override("font_color", TEXT_MAIN)
    body.add_theme_font_size_override("font_size", 12)
    body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(body)

    if title_text.to_lower().contains("calibration") and not _scenario_definitions.is_empty():
        var scenario_row := HBoxContainer.new()
        scenario_row.add_theme_constant_override("separation", 8)
        var scenario_picker := OptionButton.new()
        scenario_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        for scenario: Dictionary in _scenario_definitions:
            scenario_picker.add_item(str(scenario.get("title", "Scenario")))
        scenario_row.add_child(scenario_picker)
        var load_button := Button.new()
        load_button.text = "LOAD CONDITION"
        load_button.pressed.connect(func() -> void:
            _on_scenario_selected(scenario_picker.selected)
            if is_instance_valid(_station_sheet):
                _station_sheet.queue_free()
                _station_sheet = null
        )
        scenario_row.add_child(load_button)
        stack.add_child(scenario_row)

    elif title_text.to_lower().contains("replication"):
        var replication_row := HBoxContainer.new()
        replication_row.add_theme_constant_override("separation", 8)
        var export_button := Button.new()
        export_button.text = "EXPORT BLIND PROTOCOL"
        export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        export_button.pressed.connect(func() -> void:
            if _mission != null:
                export_protocol_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
            if is_instance_valid(_station_sheet):
                _station_sheet.queue_free()
                _station_sheet = null
        )
        replication_row.add_child(export_button)
        var import_button := Button.new()
        import_button.text = "IMPORT BLIND PROTOCOL"
        import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        import_button.pressed.connect(func() -> void:
            import_protocol_requested.emit()
            if is_instance_valid(_station_sheet):
                _station_sheet.queue_free()
                _station_sheet = null
        )
        replication_row.add_child(import_button)
        stack.add_child(replication_row)


func show_result(result: Dictionary) -> void:
    if not is_instance_valid(_result_label):
        return
    _last_result = result.duplicate(true)
    var metrics: Dictionary = result.get("metrics", {})
    var summary := str(result.get("summary", "The world has responded to your changes."))
    if _mission != null:
        match _mission.mission_id:
            &"monsoon_city":
                summary = "Your design produced " + String.num(float(metrics.get("overflow_volume_m3", 0.0)), 0) + " m³ of modelled street overflow. " + String.num(float(metrics.get("runoff_reduction_vs_baseline_percent", 0.0)), 1) + "% less runoff than the untreated neighbourhood."
            &"beam":
                summary = "Your bridge bent " + String.num(float(metrics.get("midspan_deflection_mm", 0.0)), 2) + " mm at its centre under this load."
            &"pendulum":
                summary = "One complete swing takes " + String.num(float(metrics.get("finite_amplitude_period_s", 0.0)), 2) + " seconds with these settings."
            &"diffusion":
                summary = "The particles have spread across a distance of about " + String.num(float(metrics.get("diffusion_length_mm", 0.0)), 3) + " mm in the model."
    _result_label.text = "RESULT\n" + summary
    if is_instance_valid(_passport_button):
        _passport_button.disabled = str(result.get("status", "")) != "ok"
    _show_mastery_question()
    _notice_label.text = "MODEL UPDATED  /  YOUR TURN"


func _format_metric_value(value: Variant) -> String:
    if value is int:
        return str(value)
    var number := float(value)
    if absf(number) >= 10000.0 or (absf(number) > 0.0 and absf(number) < 0.0001):
        return String.num_scientific(number)
    return String.num(number, 4)

func _build() -> void:
    for child: Node in get_children():
        remove_child(child)
        child.queue_free()
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    var margin := MarginContainer.new()
    margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 16)
    margin.add_theme_constant_override("margin_top", 14)
    margin.add_theme_constant_override("margin_bottom", 14)
    margin.add_theme_constant_override("margin_right", 16)
    add_child(margin)

    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 10)
    margin.add_child(row)

    _control_panel = PanelContainer.new()
    _control_panel.name = "ExperimentControlGlass"
    _control_panel.custom_minimum_size = Vector2(300, 0)
    _control_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _control_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.055, 0.085, 0.105, 0.94), Color("#38545C"), 18, 1, 14, 12))
    row.add_child(_control_panel)

    var content := VBoxContainer.new()
    _control_content = content
    _panel_collapsed = false
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 7)
    _control_panel.add_child(content)

    _collapsed_rail = VBoxContainer.new()
    _collapsed_rail.visible = false
    _control_panel.add_child(_collapsed_rail)
    var restore_button := Button.new()
    restore_button.text = ">"
    restore_button.tooltip_text = "Expand experiment controls"
    ThemeTokens.apply_secondary_button(restore_button, 32.0)
    restore_button.pressed.connect(_set_left_panel_collapsed.bind(false))
    _collapsed_rail.add_child(restore_button)

    var top := HBoxContainer.new()
    top.alignment = BoxContainer.ALIGNMENT_CENTER
    top.add_theme_constant_override("separation", 7)
    content.add_child(top)

    var back := Button.new()
    back.text = "‹"
    back.tooltip_text = "Back to campus"
    back.custom_minimum_size = Vector2(34, 32)
    ThemeTokens.apply_secondary_button(back, 32.0)
    back.pressed.connect(func() -> void: back_requested.emit())
    top.add_child(back)

    var code := ThemeTokens.make_badge(ThemeTokens.discipline_code(_mission.discipline if _mission != null else ""), _discipline_accent, true)
    top.add_child(code)
    var category := Label.new()
    category.text = _mission.discipline.to_upper() if _mission != null else "WORLD"
    category.add_theme_color_override("font_color", _discipline_accent.lightened(0.14))
    category.add_theme_font_size_override("font_size", 8)
    category.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top.add_child(category)

    var ar_button := Button.new()
    ar_button.text = "AR"
    ar_button.tooltip_text = "Mixed reality / passthrough"
    ThemeTokens.apply_secondary_button(ar_button, 32.0)
    ar_button.pressed.connect(func() -> void: ar_requested.emit())
    top.add_child(ar_button)

    var minimize_button := Button.new()
    minimize_button.text = "<"
    minimize_button.tooltip_text = "Minimize experiment controls"
    ThemeTokens.apply_secondary_button(minimize_button, 32.0)
    minimize_button.pressed.connect(_set_left_panel_collapsed.bind(true))
    top.add_child(minimize_button)

    var title := Label.new()
    title.text = _mission.title if _mission != null else "Experiment"
    title.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    title.add_theme_font_size_override("font_size", 20)
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.max_lines_visible = 1
    content.add_child(title)

    var goal := Label.new()
    var goal_text := str(WORLD_PROMPTS.get(_mission.mission_id, _mission.learning_outcome)) if _mission != null else ""
    if goal_text.length() > 96:
        goal_text = goal_text.substr(0, 93) + "…"
    goal.text = goal_text
    goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    goal.max_lines_visible = 2
    goal.add_theme_color_override("font_color", ThemeTokens.TEXT_MUTED)
    goal.add_theme_font_size_override("font_size", 9)
    content.add_child(goal)

    var separator := ColorRect.new()
    separator.color = Color("#263B42")
    separator.custom_minimum_size.y = 1
    content.add_child(separator)

    var setup_row := HBoxContainer.new()
    setup_row.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(setup_row)
    var setup_label := Label.new()
    setup_label.text = "SETUP"
    setup_label.add_theme_color_override("font_color", _discipline_accent)
    setup_label.add_theme_font_size_override("font_size", 9)
    setup_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    setup_row.add_child(setup_label)

    if not _scenario_definitions.is_empty():
        _scenario_selector = OptionButton.new()
        _scenario_selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _scenario_selector.custom_minimum_size.y = 30
        ThemeTokens.apply_option_button(_scenario_selector, 30.0)
        for scenario: Dictionary in _scenario_definitions:
            _scenario_selector.add_item(str(scenario.get("title", "Scenario")))
        _scenario_selector.item_selected.connect(_on_scenario_selected)
        setup_row.add_child(_scenario_selector)

    _scenario_hint = Label.new()
    _scenario_hint.text = str(_scenario_definitions[0].get("description", "")) if not _scenario_definitions.is_empty() else ""
    _scenario_hint.add_theme_color_override("font_color", Color("#7F939C"))
    _scenario_hint.add_theme_font_size_override("font_size", 8)
    _scenario_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _scenario_hint.max_lines_visible = 1
    content.add_child(_scenario_hint)

    var parameter_scroll := ScrollContainer.new()
    parameter_scroll.custom_minimum_size = Vector2(0, 170)
    parameter_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    parameter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(parameter_scroll)
    var parameter_list := VBoxContainer.new()
    parameter_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parameter_list.add_theme_constant_override("separation", 7)
    parameter_scroll.add_child(parameter_list)
    if _mission != null:
        for parameter: Dictionary in _mission.parameters:
            parameter_list.add_child(_build_parameter_control(parameter))

    var prediction_header := HBoxContainer.new()
    prediction_header.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(prediction_header)
    var prediction_label := Label.new()
    prediction_label.text = "PREDICT"
    prediction_label.add_theme_color_override("font_color", _discipline_accent)
    prediction_label.add_theme_font_size_override("font_size", 9)
    prediction_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    prediction_header.add_child(prediction_label)
    var prediction_tip := Label.new()
    prediction_tip.text = "TAP A GUESS"
    prediction_tip.add_theme_color_override("font_color", Color("#71858E"))
    prediction_tip.add_theme_font_size_override("font_size", 8)
    prediction_header.add_child(prediction_tip)

    _prediction_input = LineEdit.new()
    _prediction_input.visible = false
    _prediction_input.placeholder_text = "Prediction"
    content.add_child(_prediction_input)

    _lock_button = Button.new()
    _lock_button.visible = false
    content.add_child(_lock_button)

    _prediction_choice_row = HBoxContainer.new()
    _prediction_choice_row.add_theme_constant_override("separation", 5)
    content.add_child(_prediction_choice_row)
    for prediction: Dictionary in _prediction_choices():
        var choice := Button.new()
        choice.text = str(prediction.get("label", "Try"))
        choice.tooltip_text = str(prediction.get("statement", ""))
        choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        choice.custom_minimum_size.y = 34
        ThemeTokens.apply_secondary_button(choice, 34.0)
        choice.add_theme_font_size_override("font_size", 8)
        choice.add_theme_color_override("font_disabled_color", Color("#B8C5C2"))
        choice.add_theme_stylebox_override("disabled", ThemeTokens.make_box(Color("#202D31"), Color("#45585D"), 9, 1, 10, 5))
        choice.pressed.connect(_select_prediction.bind(str(prediction.get("statement", ""))))
        _prediction_choice_row.add_child(choice)

    _run_button = Button.new()
    _run_button.text = "RUN THE MODEL  ↗"
    _run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_primary_button(_run_button, ThemeTokens.ACCENT_PRIMARY, 42.0)
    _run_button.disabled = true
    _run_button.pressed.connect(_on_run_experiment)
    content.add_child(_run_button)

    _notice_label = Label.new()
    _notice_label.text = "READY"
    _notice_label.add_theme_color_override("font_color", Color("#D7B77A"))
    _notice_label.add_theme_font_size_override("font_size", 8)
    _notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice_label.max_lines_visible = 1
    content.add_child(_notice_label)

    var result_panel := PanelContainer.new()
    result_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color("#0B171D"), Color("#273F47"), 10, 1, 10, 8))
    content.add_child(result_panel)
    _result_label = Label.new()
    _result_label.text = "Your result appears here."
    _result_label.add_theme_color_override("font_color", ThemeTokens.TEXT_SECONDARY)
    _result_label.add_theme_font_size_override("font_size", 9)
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.max_lines_visible = 3
    result_panel.add_child(_result_label)

    var tools_row := HBoxContainer.new()
    tools_row.add_theme_constant_override("separation", 6)
    content.add_child(tools_row)

    var export_button := Button.new()
    export_button.text = "SAVE PROTOCOL"
    export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(export_button, 30.0)
    export_button.add_theme_font_size_override("font_size", 8)
    export_button.pressed.connect(func() -> void:
        if _mission != null:
            export_protocol_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    )
    tools_row.add_child(export_button)

    var import_button := Button.new()
    import_button.text = "LOAD"
    import_button.tooltip_text = "Import a blind protocol"
    ThemeTokens.apply_secondary_button(import_button, 30.0)
    import_button.add_theme_font_size_override("font_size", 8)
    import_button.pressed.connect(func() -> void: import_protocol_requested.emit())
    tools_row.add_child(import_button)

    _passport_button = Button.new()
    _passport_button.text = "REPORT"
    _passport_button.tooltip_text = "Save evidence passport"
    ThemeTokens.apply_secondary_button(_passport_button, 30.0)
    _passport_button.add_theme_font_size_override("font_size", 8)
    _passport_button.pressed.connect(func() -> void: evidence_passport_requested.emit())
    _passport_button.disabled = true
    tools_row.add_child(_passport_button)

    _stage_gap = Control.new()
    _stage_gap.name = "Visible3DStageGap"
    _stage_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stage_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _stage_gap.size_flags_stretch_ratio = 1.45
    row.add_child(_stage_gap)

    _assessment_panel = _build_assessment_panel()
    row.add_child(_assessment_panel)

    if not _scenario_definitions.is_empty():
        _on_scenario_selected(0)

func _build_assessment_panel() -> PanelContainer:
    var panel := PanelContainer.new()
    panel.name = "LearningAssessmentPanel"
    panel.size_flags_horizontal = Control.SIZE_SHRINK_END
    panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    panel.custom_minimum_size = Vector2(260, 0)
    panel.visible = false
    panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.055, 0.085, 0.105, 0.94), Color("#4A6265"), 16, 1, 11, 9))

    var stack := VBoxContainer.new()
    stack.alignment = BoxContainer.ALIGNMENT_CENTER
    stack.add_theme_constant_override("separation", 6)
    panel.add_child(stack)

    var header := HBoxContainer.new()
    header.alignment = BoxContainer.ALIGNMENT_CENTER
    stack.add_child(header)
    header.add_child(ThemeTokens.make_badge("FIELD CHECK", _discipline_accent, true))
    var quiet := Label.new()
    quiet.text = "3 QUESTIONS"
    quiet.add_theme_color_override("font_color", Color("#7E919A"))
    quiet.add_theme_font_size_override("font_size", 8)
    quiet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    header.add_child(quiet)

    _assessment_title = _assessment_label("Ready?", 18, TEXT_MAIN, true)
    stack.add_child(_assessment_title)
    _assessment_copy = _assessment_label("Run the model to unlock your check.", 9, TEXT_MUTED)
    _assessment_copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _assessment_copy.max_lines_visible = 2
    stack.add_child(_assessment_copy)

    _assessment_steps = VBoxContainer.new()
    _assessment_steps.add_theme_constant_override("separation", 0)
    var progress_row := HBoxContainer.new()
    progress_row.add_theme_constant_override("separation", 6)
    _assessment_steps.add_child(progress_row)
    for index in range(3):
        var segment := ColorRect.new()
        segment.custom_minimum_size = Vector2(0, 5)
        segment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        segment.color = Color("#33464D")
        progress_row.add_child(segment)
    stack.add_child(_assessment_steps)

    _assessment_progress = _assessment_label("WAITING FOR FIRST RUN", 8, _discipline_accent, true)
    stack.add_child(_assessment_progress)
    _assessment_options = VBoxContainer.new()
    _assessment_options.add_theme_constant_override("separation", 7)
    stack.add_child(_assessment_options)
    _assessment_feedback = _assessment_label("Saved on this device.", 8, TEXT_MUTED)
    _assessment_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _assessment_feedback.max_lines_visible = 3
    stack.add_child(_assessment_feedback)
    return panel

func _assessment_label(value: String, size: int, color: Color, strong: bool = false) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    if strong:
        label.add_theme_constant_override("outline_size", 0)
    return label


func _show_mastery_question() -> void:
    if _mission == null or not is_instance_valid(_assessment_title):
        return
    _assessment_complete = false
    _assessment_attempts = 0
    _assessment_question_attempts = 0
    _assessment_question_index = 0
    _assessment_correct_count = 0
    _assessment_responses.clear()
    _assessment_questions = _get_mastery_questions(_mission.mission_id)
    if _assessment_questions.is_empty():
        return
    _assessment_steps.visible = false
    _assessment_panel.visible = true
    _assessment_title.text = "Your turn."
    _assessment_progress.text = "QUESTION  /  03"
    _assessment_feedback.text = "Use what you observed."
    _assessment_feedback.add_theme_color_override("font_color", TEXT_MUTED)
    _render_mastery_question()


func _get_mastery_questions(mission_id: StringName) -> Array[Dictionary]:
    match mission_id:
        &"monsoon_city":
            return [
                {"question":"Which change helps keep more rain out of the streets?","choices":["Cover more ground with concrete","Add green spaces and water storage","Block the drains"],"answer":1,"feedback":"Green spaces help more rain soak into the ground, while storage holds some runoff."},
                {"question":"The amount of rain stays the same, but more hard ground is replaced by green space. What should happen?","choices":["Less runoff is generated","More concrete runoff is generated","The rain stops falling"],"answer":0,"feedback":"More permeable green space means less water is turned into rapid surface runoff in this model."},
                {"question":"The drains and storage tank are both full. What happens to the remaining runoff?","choices":["It disappears","It becomes drinking water","It remains as modelled overflow"],"answer":2,"feedback":"Once the available drainage and storage are used, the remaining modelled runoff is counted as overflow."}
            ]
        &"beam":
            return [
                {"question":"Where does a simply supported bridge bend most under a load at its centre?","choices":["At the centre","Right beside the supports","It stays perfectly straight"],"answer":0,"feedback":"For this loading case, the middle of the span has the greatest deflection."},
                {"question":"What happens to bending when the bridge span gets longer and everything else stays the same?","choices":["Bending gets smaller","Bending increases strongly","The beam stops bending"],"answer":1,"feedback":"A longer span is much more flexible; the model's beam equation makes deflection rise rapidly with span."},
                {"question":"Which change can reduce bending under the same load?","choices":["Use a stiffer or deeper beam","Make the bridge longer","Remove one of the supports"],"answer":0,"feedback":"A stiffer material or a section with greater bending resistance reduces deflection in this model."}
            ]
        &"pendulum":
            return [
                {"question":"What happens to the swing's timing when you make its rope longer?","choices":["It takes longer to complete a swing","It completes each swing faster","The timing does not change"],"answer":0,"feedback":"A longer pendulum has a longer period."},
                {"question":"What happens when gravity is lower and the swing stays the same length?","choices":["Each swing takes longer","Each swing gets faster","The swing instantly stops"],"answer":0,"feedback":"A weaker gravitational pull produces a longer period."},
                {"question":"At a very large starting angle, how does the real finite-angle model compare with the small-angle estimate?","choices":["The period becomes slightly longer","The period becomes zero","Gravity changes direction"],"answer":0,"feedback":"The finite-amplitude solution predicts a slightly longer period than the small-angle approximation."}
            ]
        &"diffusion":
            return [
                {"question":"What do particles do when one area is crowded and another is less crowded?","choices":["Spread towards the less crowded area","Stop moving completely","All move in the same direction forever"],"answer":0,"feedback":"Random movement produces a net spread down the concentration gradient."},
                {"question":"What happens when particles spread faster for the same amount of time?","choices":["The spread reaches farther","They stay tightly packed","The particles disappear"],"answer":0,"feedback":"A larger diffusion coefficient means the concentration spreads farther in the same time."},
                {"question":"What usually happens as you wait longer?","choices":["The concentration profile spreads out","The particles become heavier","Diffusion stops instantly"],"answer":0,"feedback":"The concentration profile becomes wider as diffusion continues."}
            ]
    return []


func _render_mastery_question() -> void:
    if _assessment_question_index < 0 or _assessment_question_index >= _assessment_questions.size():
        return
    var question: Dictionary = _assessment_questions[_assessment_question_index]
    _assessment_title.text = "Question %d" % (_assessment_question_index + 1)
    _assessment_copy.text = str(question.get("question", "What did you discover?"))
    _assessment_progress.text = "%02d  /  %02d" % [_assessment_question_index + 1, _assessment_questions.size()]
    _assessment_correct_index = int(question.get("answer", -1))
    for child in _assessment_options.get_children():
        child.queue_free()
    var choices: Array = question.get("choices", [])
    for index in range(choices.size()):
        var option := Button.new()
        option.text = str(choices[index])
        option.custom_minimum_size.y = 36
        option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        option.alignment = HORIZONTAL_ALIGNMENT_LEFT
        ThemeTokens.apply_secondary_button(option, 36.0)
        option.add_theme_font_size_override("font_size", 8)
        option.add_theme_color_override("font_disabled_color", Color("#D2D9D5"))
        option.add_theme_stylebox_override("disabled", ThemeTokens.make_box(Color("#26373B"), Color("#61716F"), 9, 1, 12, 7))
        option.pressed.connect(_on_mastery_answer.bind(index, str(question.get("feedback", ""))))
        _assessment_options.add_child(option)

func _on_mastery_answer(index: int, explanation: String) -> void:
    if _assessment_complete or _mission == null:
        return
    _assessment_attempts += 1
    _assessment_question_attempts += 1
    if index != _assessment_correct_index:
        _assessment_feedback.text = "Not quite. Look again and retry."
        _assessment_feedback.add_theme_color_override("font_color", Color("#E9BE83"))
        return

    var selected_option := _assessment_options.get_child(index) as Button
    var selected_answer := selected_option.text if selected_option != null else ""
    _assessment_responses.append({
        "question": _assessment_copy.text,
        "selected_answer": selected_answer,
        "attempts": _assessment_question_attempts,
        "correct": true,
        "explanation": explanation
    })
    _assessment_correct_count += 1

    if _assessment_question_index + 1 < _assessment_questions.size():
        _assessment_question_index += 1
        _assessment_question_attempts = 0
        _assessment_feedback.text = "Correct. " + explanation
        _assessment_feedback.add_theme_color_override("font_color", Color("#9ADAB4"))
        _render_mastery_question()
        return

    _assessment_complete = true
    _assessment_feedback.text = "Mastery complete. Evidence saved locally."
    _assessment_feedback.add_theme_color_override("font_color", Color("#9ADAB4"))
    _assessment_progress.text = "COMPLETE  /  %d OF %d" % [_assessment_correct_count, _assessment_questions.size()]
    var selected_answers: Array[String] = []
    for response: Dictionary in _assessment_responses:
        selected_answers.append(str(response.get("selected_answer", "")))
    var evidence_metrics: Dictionary = _last_result.get("metrics", {})
    var evidence := {
        "prediction": _last_prediction_statement,
        "parameters": _parameter_values.duplicate(true),
        "observation": str(_last_result.get("summary", "")),
        "metrics": evidence_metrics.duplicate(true),
        "question": str(_assessment_questions[0].get("question", "")),
        "selected_answer": ", ".join(selected_answers),
        "responses": _assessment_responses.duplicate(true),
        "questions_completed": _assessment_correct_count,
        "attempts": _assessment_attempts,
        "model_version": str(_last_result.get("model_version", ""))
    }
    for child in _assessment_options.get_children():
        if child is Button:
            (child as Button).disabled = true
    mastery_completed.emit(_mission.mission_id, 1.0, evidence)


func _reset_assessment() -> void:
    if is_instance_valid(_assessment_panel):
        _assessment_panel.visible = false
    _assessment_complete = false
    _assessment_correct_index = -1
    _assessment_attempts = 0
    _assessment_question_attempts = 0
    _assessment_question_index = 0
    _assessment_correct_count = 0
    _assessment_questions.clear()
    _assessment_responses.clear()
    _last_result.clear()
    _last_prediction_statement = ""
    if is_instance_valid(_assessment_steps):
        _assessment_steps.visible = true
    if is_instance_valid(_assessment_title):
        _assessment_title.text = "Ready?"
    if is_instance_valid(_assessment_copy):
        _assessment_copy.text = "Run the model to unlock three quick questions."
    if is_instance_valid(_assessment_progress):
        _assessment_progress.text = "WAITING FOR FIRST RUN"
    if is_instance_valid(_assessment_feedback):
        _assessment_feedback.text = "Your progress stays on this device."
        _assessment_feedback.add_theme_color_override("font_color", TEXT_MUTED)
    if is_instance_valid(_assessment_options):
        for child in _assessment_options.get_children():
            child.queue_free()

func _build_parameter_control(parameter: Dictionary) -> Control:
    var container := VBoxContainer.new()
    container.add_theme_constant_override("separation", 2)
    var parameter_id := str(parameter.get("id", ""))
    var parameter_label := str(parameter.get("label", parameter_id))
    var unit := str(parameter.get("unit", ""))
    var minimum := float(parameter.get("min", 0.0))
    var maximum := float(parameter.get("max", 1.0))
    var step := float(parameter.get("step", 0.01))
    var default_value := float(parameter.get("default", minimum))

    var header := HBoxContainer.new()
    header.alignment = BoxContainer.ALIGNMENT_CENTER
    container.add_child(header)
    var label := Label.new()
    label.text = parameter_label
    label.add_theme_color_override("font_color", TEXT_MUTED)
    label.add_theme_font_size_override("font_size", 9)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(label)
    var value_label := Label.new()
    value_label.text = _format_value(default_value, unit)
    value_label.add_theme_color_override("font_color", _discipline_accent)
    value_label.add_theme_font_size_override("font_size", 9)
    header.add_child(value_label)
    _parameter_value_labels[parameter_id] = value_label
    _parameter_units[parameter_id] = unit

    if parameter.has("options"):
        var selector := OptionButton.new()
        selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        ThemeTokens.apply_option_button(selector, 30.0)
        var selected_index := 0
        for option in parameter.options:
            var option_value: Variant = option.get("value", 0) if option is Dictionary else option
            var option_label := str(option.get("label", option_value)) if option is Dictionary else str(option)
            selector.add_item(option_label)
            var option_index := selector.item_count - 1
            selector.set_item_metadata(option_index, option_value)
            if float(option_value) == default_value:
                selected_index = option_index
        selector.select(selected_index)
        selector.item_selected.connect(func(index: int) -> void:
            if _applying_scenario:
                return
            var selected_value: Variant = selector.get_item_metadata(index)
            _parameter_values[parameter_id] = float(selected_value)
            value_label.text = _format_value(float(selected_value), unit)
            _on_parameters_changed()
        )
        container.add_child(selector)
        _parameter_controls[parameter_id] = selector
    else:
        var slider := HSlider.new()
        slider.min_value = minimum
        slider.max_value = maximum
        slider.step = step
        slider.value = default_value
        slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        ThemeTokens.apply_slider(slider, _discipline_accent)
        slider.value_changed.connect(func(value: float) -> void:
            if _applying_scenario:
                return
            _parameter_values[parameter_id] = value
            value_label.text = _format_value(value, unit)
            _on_parameters_changed()
        )
        container.add_child(slider)
        _parameter_controls[parameter_id] = slider
    return container

func _on_scenario_selected(index: int) -> void:
    if index < 0 or index >= _scenario_definitions.size():
        return
    var scenario: Dictionary = _scenario_definitions[index]
    var parameters: Dictionary = scenario.get("parameters", {})
    _applying_scenario = true
    for parameter_id: Variant in parameters:
        var key := str(parameter_id)
        if not _parameter_controls.has(key):
            continue
        var value := float(parameters[parameter_id])
        _parameter_values[key] = value
        var control: Control = _parameter_controls[key]
        if control is HSlider:
            (control as HSlider).value = value
        elif control is OptionButton:
            var selector := control as OptionButton
            for option_index in range(selector.item_count):
                if is_equal_approx(float(selector.get_item_metadata(option_index)), value):
                    selector.select(option_index)
                    break
        if _parameter_value_labels.has(key):
            (_parameter_value_labels[key] as Label).text = _format_value(value, str(_parameter_units.get(key, "")))
    _applying_scenario = false
    if is_instance_valid(_scenario_hint):
        _scenario_hint.text = str(scenario.get("description", ""))
    _prediction_input.text = ""
    _prediction_input.editable = true
    _lock_button.disabled = false
    _run_button.disabled = true
    if is_instance_valid(_prediction_choice_row):
        for child in _prediction_choice_row.get_children():
            if child is Button:
                (child as Button).disabled = false
    prediction_cleared.emit()
    _reset_assessment()
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    _result_label.text = "Choose a prediction and run."
    show_notice("SCENARIO READY")

func _on_parameters_changed() -> void:
    if _applying_scenario:
        return
    if not is_instance_valid(_prediction_input) or _prediction_input.editable:
        return
    _prediction_input.editable = true
    _lock_button.disabled = false
    _run_button.disabled = true
    if is_instance_valid(_prediction_choice_row):
        for child in _prediction_choice_row.get_children():
            if child is Button:
                (child as Button).disabled = false
    prediction_cleared.emit()
    _reset_assessment()
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    _result_label.text = "Change saved. Pick a fresh prediction."
    show_notice("SETUP CHANGED")

func _format_value(value: float, unit: String) -> String:
    var decimals := 3
    if absf(value) > 0.0 and absf(value) < 0.0001:
        return String.num_scientific(value) + ("" if unit.is_empty() else " " + unit)
    if absf(value) < 0.1:
        decimals = 6
    var formatted := String.num(value, decimals)
    return formatted if unit.is_empty() else formatted + " " + unit


func _prediction_choices() -> Array[Dictionary]:
    if _mission == null:
        return []
    match _mission.mission_id:
        &"monsoon_city":
            return [
                {"label":"More green","statement":"Adding green space will reduce modelled street overflow."},
                {"label":"More rain","statement":"Increasing rainfall will increase modelled runoff."},
                {"label":"Full tank","statement":"A full storage tank will leave less room for runoff."}
            ]
        &"beam":
            return [
                {"label":"Long span","statement":"A longer bridge span will bend more under the same load."},
                {"label":"Stiff steel","statement":"A stiffer beam will deflect less under the same load."},
                {"label":"Heavy load","statement":"A heavier load will increase midspan deflection."}
            ]
        &"pendulum":
            return [
                {"label":"Long rope","statement":"A longer rope will make each swing take more time."},
                {"label":"Moon gravity","statement":"Lower gravity will make the swing take longer."},
                {"label":"Big angle","statement":"A very large starting angle will slightly increase the period."}
            ]
        &"diffusion":
            return [
                {"label":"More time","statement":"More elapsed time will spread the concentration field farther."},
                {"label":"Fast spread","statement":"A higher diffusion rate will spread the field farther."},
                {"label":"Slow spread","statement":"A lower diffusion rate will keep the field more concentrated."}
            ]
    return []


func _select_prediction(statement: String) -> void:
    if not is_instance_valid(_prediction_input) or not _prediction_input.editable:
        return
    _prediction_input.text = statement
    _on_lock_prediction()


func _on_lock_prediction() -> void:
    if _mission == null:
        return
    var statement := _prediction_input.text.strip_edges()
    if statement.is_empty():
        show_notice("CHOOSE A PREDICTION")
        return
    _prediction_input.editable = false
    _last_prediction_statement = statement
    _lock_button.disabled = true
    _run_button.disabled = false
    if is_instance_valid(_prediction_choice_row):
        for child in _prediction_choice_row.get_children():
            if child is Button:
                (child as Button).disabled = true
    prediction_locked.emit(_mission.mission_id, {"statement": statement})
    show_notice("PREDICTION LOCKED")

func _on_run_experiment() -> void:
    if _mission == null:
        return
    if _prediction_input.editable:
        show_notice("SAVE YOUR GUESS BEFORE RUNNING THE CHALLENGE.")
        return
    _run_button.disabled = true
    show_notice("WATCH CLOSELY  /  YOUR WORLD IS CHANGING...")
    run_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    _run_button.disabled = false




func _input_style(focused: bool = false) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#132437")
    style.border_color = ACCENT if focused else Color("#2B4256")
    style.set_border_width_all(1)
    style.set_corner_radius_all(8)
    style.content_margin_left = 11
    style.content_margin_right = 11
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style

func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(9)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style
