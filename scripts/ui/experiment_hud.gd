extends Control
class_name RigorExperimentHUD

const PANEL_BG := Color("#111819")
const TEXT_MAIN := Color("#E8E6DC")
const TEXT_MUTED := Color("#A6B3AC")
const ACCENT := Color("#79C9B5")
const ScenarioLibraryScript = preload("res://scripts/catalog/scenario_library.gd")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")
const WORLD_PROMPTS := {
    &"monsoon_city": "Shape the block. Test the storm.",
    &"beam": "Change the load. Watch the span.",
    &"pendulum": "Set the swing. Find its period.",
    &"diffusion": "Release particles. Watch them spread.",
    &"reaction_landscape": "Predict the rate. Restore the wing.",
    &"climate_co2": "Pick a baseline. Read the measured record.",
    &"earthquake_catalog": "Filter real events. Explore the globe.",
    &"openflume_piv": "Change the gate record. Inspect measured flow.",
    &"exoplanet_population": "Filter the archive. Explore real planets.",
    &"battery_ocv": "Choose a cell. Inspect its measured recovery."
}

signal back_requested
signal prediction_locked(mission_id: StringName, prediction: Dictionary)
signal prediction_cleared
signal run_requested(mission_id: StringName, parameters: Dictionary)
signal instrument_configuration_changed(parameters: Dictionary)
signal export_protocol_requested(mission_id: StringName, parameters: Dictionary)
signal import_protocol_requested
signal evidence_passport_requested
signal ar_requested
signal mastery_completed(mission_id: StringName, score: float, evidence: Dictionary)

var _mission: RigorMissionDefinition
var _discipline_accent := Color("#E2B35F")
var _parameter_values: Dictionary = {}
var _parameter_controls: Dictionary = {}
var _prediction_input: LineEdit
var _notice_label: Label
var _result_label: Label
var _lock_button: Button
var _run_button: Button
var _passport_button: Button
var _assessment_toggle_button: Button
var _assessment_started := false
var _stage_gap: Control
var _assessment_panel: PanelContainer
var _assessment_title: Label
var _assessment_copy: Label
var _assessment_feedback: Label
var _assessment_progress: Label
var _last_patch_hint := ""
var _assessment_repair_button: Button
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
    for parameter: Dictionary in _mission.parameters:
        _parameter_values[str(parameter.get("id", ""))] = float(parameter.get("default", 0.0))
    _build()


func set_parameter_values(parameters: Dictionary) -> void:
    _parameter_values = parameters.duplicate(true)


func get_mission_id() -> StringName:
    return _mission.mission_id if _mission != null else &""


func apply_blind_protocol(protocol: Dictionary) -> void:
    if _mission == null or StringName(str(protocol.get("mission_id", ""))) != _mission.mission_id:
        show_notice("CAPSULE MISSION DOES NOT MATCH THE OPEN LAB.")
        return
    var parameters: Dictionary = protocol.get("parameters", {})
    var allowed: Dictionary = {}
    for definition: Dictionary in _mission.parameters:
        allowed[str(definition.get("id", ""))] = true
    var validated_parameters: Dictionary = {}
    for key: Variant in parameters:
        var parameter_id := str(key)
        if allowed.has(parameter_id) and (parameters[key] is int or parameters[key] is float):
            validated_parameters[parameter_id] = float(parameters[key])
    if validated_parameters.size() != allowed.size():
        show_notice("CAPSULE IS MISSING A REQUIRED INSTRUMENT SETTING.")
        return
    _parameter_values = validated_parameters.duplicate(true)
    instrument_configuration_changed.emit(_parameter_values.duplicate(true))
    _prediction_input.text = ""
    _prediction_input.editable = true
    _lock_button.disabled = false
    _run_button.disabled = false
    prediction_cleared.emit()
    _reset_assessment()
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    _result_label.text = "Instrument settings loaded."
    show_notice("INSTRUMENT CONFIGURATION LOADED")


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
    _reset_assessment(true)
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
                summary = "The concentration field spreads about " + String.num(float(metrics.get("diffusion_length_mm", 0.0)), 3) + " mm in the model."
            &"reaction_landscape":
                summary = "The reaction rate constant is " + String.num(float(metrics.get("rate_constant_s_1", 0.0)), 4) + " s⁻¹ at this temperature."
            &"climate_co2":
                summary = "The NOAA station record changes by " + String.num(float(metrics.get("absolute_change_ppm", 0.0)), 2) + " ppm from the chosen baseline to the latest monthly value."
            &"earthquake_catalog":
                summary = str(metrics.get("event_count", 0)) + " catalogue events match your filter. Largest event: M" + String.num(float(metrics.get("largest_event_magnitude", 0.0)), 1) + "."
            &"openflume_piv":
                summary = "Measured mean horizontal velocity: " + String.num(float(metrics.get("mean_horizontal_velocity_cm_s", 0.0)), 3) + " cm/s across the source PIV profile."
            &"exoplanet_population":
                summary = str(metrics.get("filtered_planet_count", 0)) + " confirmed planets match your archive filters. Median radius: " + String.num(float(metrics.get("median_planet_radius_earth", 0.0)), 2) + " Earth radii."
            &"battery_ocv":
                summary = "Measured OCV changed by " + String.num(float(metrics.get("total_relaxation_change_mV", 0.0)), 2) + " mV across the 24-hour relaxation trace."
    _result_label.text = "CONSEQUENCE\n" + summary
    var result_ok := str(result.get("status", "")) == "ok"
    if is_instance_valid(_passport_button):
        _passport_button.disabled = not result_ok
    if is_instance_valid(_assessment_toggle_button):
        _assessment_questions = _get_mastery_questions(_mission.mission_id) if _mission != null else []
        _assessment_toggle_button.disabled = not result_ok or _assessment_questions.is_empty()
        _assessment_toggle_button.text = "FIELD CHECK"
    _notice_label.text = "MODEL UPDATED  /  EXPLORE THE RESULT"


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
    margin.add_theme_constant_override("margin_left", 18)
    margin.add_theme_constant_override("margin_top", 18)
    margin.add_theme_constant_override("margin_bottom", 18)
    margin.add_theme_constant_override("margin_right", 18)
    add_child(margin)

    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    row.add_theme_constant_override("separation", 12)
    margin.add_child(row)

    _control_panel = PanelContainer.new()
    _control_panel.name = "FieldHUD"
    _control_panel.custom_minimum_size = Vector2(310, 0)
    _control_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    _control_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.045, 0.060, 0.060, 0.92), Color("#465653"), 15, 1, 13, 11))
    row.add_child(_control_panel)

    var content := VBoxContainer.new()
    _control_content = content
    _panel_collapsed = false
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 7)
    content.add_theme_constant_override("separation", 8)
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
    top.add_theme_constant_override("separation", 8)
    top.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(top)

    var back := Button.new()
    back.text = "‹"
    back.tooltip_text = "Return to the campus"
    back.custom_minimum_size = Vector2(34, 32)
    ThemeTokens.apply_secondary_button(back, 32.0)
    back.pressed.connect(func() -> void: back_requested.emit())
    top.add_child(back)

    var title := Label.new()
    title.name = "MissionTitle"
    title.text = _mission.title if _mission != null else "LAB"
    title.add_theme_color_override("font_color", TEXT_MAIN)
    var heading_font_size := 13 if _mission != null and _mission.title.length() > 20 else 14 if _mission != null and _mission.title.length() > 12 else 15
    title.add_theme_font_size_override("font_size", heading_font_size)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.max_lines_visible = 2
    title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    top.add_child(title)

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

    var goal := Label.new()
    var goal_text := str(WORLD_PROMPTS.get(_mission.mission_id, _mission.learning_outcome)) if _mission != null else ""
    if goal_text.length() > 72:
        goal_text = goal_text.substr(0, 69) + "…"
    goal.text = goal_text
    goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    goal.max_lines_visible = 2
    goal.add_theme_color_override("font_color", TEXT_MUTED)
    goal.add_theme_font_size_override("font_size", 9)
    content.add_child(goal)

    var controls_hint := Label.new()
    controls_hint.text = "WASD MOVE  ·  MOUSE LOOK\nE USE  ·  F GRAB / THROW  ·  R RUN"
    controls_hint.add_theme_color_override("font_color", Color("#88A69B"))
    controls_hint.add_theme_font_size_override("font_size", 8)
    controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    content.add_child(controls_hint)

    var separator := ColorRect.new()
    separator.color = Color("#34433E")
    separator.custom_minimum_size.y = 1
    content.add_child(separator)

    _notice_label = Label.new()
    _notice_label.name = "GameNotice"
    _notice_label.text = "INSTRUMENTS READY"
    _notice_label.add_theme_color_override("font_color", Color("#D4B77D"))
    _notice_label.add_theme_font_size_override("font_size", 9)
    _notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice_label.max_lines_visible = 2
    content.add_child(_notice_label)

    var result_panel := PanelContainer.new()
    result_panel.name = "ConsequenceReadout"
    result_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(Color(0.025, 0.035, 0.036, 0.96), Color("#344640"), 10, 1, 10, 8))
    content.add_child(result_panel)

    _result_label = Label.new()
    _result_label.name = "ConsequenceText"
    _result_label.text = "Adjust the physical instrument console, then run the model."
    _result_label.add_theme_color_override("font_color", TEXT_MAIN)
    _result_label.add_theme_font_size_override("font_size", 9)
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.max_lines_visible = 4
    result_panel.add_child(_result_label)

    _run_button = Button.new()
    _run_button.name = "RunModelButton"
    _run_button.text = "RUN MODEL   [R]"
    _run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_primary_button(_run_button, Color("#4EAA92"), 38.0)
    _run_button.disabled = false
    _run_button.pressed.connect(_on_run_experiment)
    content.add_child(_run_button)

    _assessment_toggle_button = Button.new()
    _assessment_toggle_button.name = "FieldCheckButton"
    _assessment_toggle_button.text = "FIELD CHECK"
    _assessment_toggle_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(_assessment_toggle_button, 32.0)
    _assessment_toggle_button.add_theme_font_size_override("font_size", 8)
    _assessment_toggle_button.disabled = true
    _assessment_toggle_button.pressed.connect(_toggle_assessment)
    content.add_child(_assessment_toggle_button)

    var tools_row := HBoxContainer.new()

    tools_row.add_theme_constant_override("separation", 5)
    content.add_child(tools_row)

    var export_button := Button.new()
    export_button.text = "SAVE"
    export_button.tooltip_text = "Save the current instrument configuration"
    export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(export_button, 28.0)
    export_button.add_theme_font_size_override("font_size", 8)
    export_button.pressed.connect(func() -> void:
        if _mission != null:
            export_protocol_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    )
    tools_row.add_child(export_button)

    var import_button := Button.new()
    import_button.text = "LOAD"
    import_button.tooltip_text = "Load a blind instrument configuration"
    import_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(import_button, 28.0)
    import_button.add_theme_font_size_override("font_size", 8)
    import_button.pressed.connect(func() -> void: import_protocol_requested.emit())
    tools_row.add_child(import_button)

    _passport_button = Button.new()
    _passport_button.text = "REPORT"
    _passport_button.tooltip_text = "Export the evidence passport"
    _passport_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(_passport_button, 28.0)
    _passport_button.add_theme_font_size_override("font_size", 8)
    _passport_button.pressed.connect(func() -> void: evidence_passport_requested.emit())
    _passport_button.disabled = true
    _passport_button.text = "EXPORT REPORT"
    _passport_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _passport_button.custom_minimum_size.y = 30
    content.add_child(_passport_button)
    # Save/load remain available from the physical replication station. The
    # old utility strip is not part of the in-world game HUD.
    tools_row.visible = false

    # Keep hidden legacy objects for protocol/capture compatibility. They are
    # not part of the gameplay interaction loop.
    _prediction_input = LineEdit.new()
    _prediction_input.visible = false
    add_child(_prediction_input)
    _lock_button = Button.new()
    _lock_button.visible = false
    add_child(_lock_button)
    _prediction_choice_row = HBoxContainer.new()
    _prediction_choice_row.visible = false
    for prediction: Dictionary in _prediction_choices():
        var choice := Button.new()
        choice.text = str(prediction.get("label", "Try"))
        choice.pressed.connect(_select_prediction.bind(str(prediction.get("statement", ""))))
        _prediction_choice_row.add_child(choice)
    add_child(_prediction_choice_row)

    _scenario_selector = OptionButton.new()
    _scenario_selector.visible = false
    for scenario: Dictionary in _scenario_definitions:
        _scenario_selector.add_item(str(scenario.get("title", "Scenario")))
    _scenario_selector.item_selected.connect(_on_scenario_selected)
    add_child(_scenario_selector)

    _stage_gap = Control.new()
    _stage_gap.name = "Visible3DStageGap"
    _stage_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stage_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _stage_gap.size_flags_stretch_ratio = 1.4
    row.add_child(_stage_gap)

    _assessment_panel = _build_assessment_panel()
    row.add_child(_assessment_panel)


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
    quiet.text = "3 QUESTIONS" if _mission == null or _mission.mission_id != &"reaction_landscape" else "EXPLAIN  /  TRANSFER"
    quiet.add_theme_color_override("font_color", Color("#7E919A"))
    quiet.add_theme_font_size_override("font_size", 8)
    quiet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    header.add_child(quiet)
    var close_check := Button.new()
    close_check.text = "×"
    close_check.tooltip_text = "Close field check"
    close_check.custom_minimum_size = Vector2(28, 26)
    ThemeTokens.apply_secondary_button(close_check, 26.0)
    close_check.pressed.connect(_toggle_assessment)
    header.add_child(close_check)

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
    var assessment_step_count := 4 if _mission != null and _mission.mission_id == &"reaction_landscape" else 3
    for index in range(assessment_step_count):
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

    _assessment_repair_button = Button.new()
    _assessment_repair_button.name = "RepairTrialButton"
    _assessment_repair_button.text = "SET UP A NEW TEMPERATURE TRIAL"
    _assessment_repair_button.custom_minimum_size.y = 34
    _assessment_repair_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(_assessment_repair_button, 34.0)
    _assessment_repair_button.add_theme_font_size_override("font_size", 8)
    _assessment_repair_button.visible = false
    _assessment_repair_button.pressed.connect(_on_repair_trial_requested)
    stack.add_child(_assessment_repair_button)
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
    _assessment_progress.text = "QUESTION  /  %02d" % _assessment_questions.size()
    _assessment_feedback.text = "Use what you observed."
    _assessment_feedback.add_theme_color_override("font_color", TEXT_MUTED)
    _render_mastery_question()


func _toggle_assessment() -> void:
    if not is_instance_valid(_assessment_panel):
        return
    if _assessment_panel.visible:
        _assessment_panel.visible = false
        if is_instance_valid(_assessment_toggle_button):
            _assessment_toggle_button.text = "REVIEW CHECK" if _assessment_complete else "FIELD CHECK"
        return
    if _last_result.is_empty() or str(_last_result.get("status", "")) != "ok":
        return
    if not _assessment_started:
        _show_mastery_question()
        _assessment_started = true
    else:
        _assessment_panel.visible = true
    if is_instance_valid(_assessment_toggle_button):
        _assessment_toggle_button.text = "CLOSE CHECK"


func invalidate_result(message: String = "SETTINGS CHANGED  /  RUN THE MODEL AGAIN") -> void:
    _reset_assessment()
    if is_instance_valid(_prediction_input):
        _prediction_input.text = ""
        _prediction_input.editable = true
    if is_instance_valid(_lock_button):
        _lock_button.disabled = false
    if is_instance_valid(_run_button):
        _run_button.disabled = false
    if is_instance_valid(_prediction_choice_row):
        for child in _prediction_choice_row.get_children():
            if child is Button:
                (child as Button).disabled = false
    prediction_cleared.emit()
    if is_instance_valid(_result_label):
        _result_label.text = message
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    if is_instance_valid(_notice_label):
        _notice_label.text = "READY TO RUN"


func _get_mastery_questions(mission_id: StringName) -> Array[Dictionary]:
    match mission_id:
        &"reaction_landscape":
            return [
                {
                    "phase":"explain",
                    "question":"When temperature rises, what happens to the rate constant in this fitted reaction?",
                    "choices":["The rate constant increases","The rate constant becomes zero","Temperature has no effect"],
                    "answer":0,
                    "feedback":"The Arrhenius fit predicts a larger rate constant at higher temperature.",
                    "misconception_hints":[
                        "",
                        "A warmer sample does not make the fitted rate constant vanish. Compare the two displayed rate values after changing temperature.",
                        "Temperature is the independent variable in this fit. Try the same model at a higher setting and inspect the change."
                    ]
                },
                {
                    "phase":"explain",
                    "question":"What does the rate constant tell you?",
                    "choices":["How quickly the modelled reaction proceeds under the stated conditions","The laboratory volume","The mass of the glass vessel"],
                    "answer":0,
                    "feedback":"The rate constant is a kinetic parameter that describes reaction speed under the model's stated conditions.",
                    "misconception_hints":[
                        "",
                        "The rate constant belongs to the reaction kinetics, not the size of the room or glassware.",
                        "A vessel's mass is not the kinetic parameter. Look at the units and the model's output label."
                    ]
                },
                {
                    "phase":"explain",
                    "question":"Why does the fitted rate constant rise as temperature increases?",
                    "choices":["A larger fraction of molecules can overcome the activation-energy barrier","The activation energy is automatically zero","The reaction gains extra reactant molecules"],
                    "answer":0,
                    "feedback":"In the Arrhenius picture, a larger fraction of molecules can access the activated state as temperature rises.",
                    "misconception_hints":[
                        "",
                        "Temperature changes the energy distribution. The fit does not say the activation energy vanishes.",
                        "The experiment changes temperature, not the number of reactant molecules. Separate the rate effect from concentration."
                    ]
                },
                {
                    "phase":"transfer",
                    "question":"A new trial is proposed at 1700 K. The supplied fit covers 1250–1650 K. What is the scientifically careful conclusion?",
                    "choices":["1700 K is outside the fitted range, so treat the result as an extrapolation rather than a validated prediction","The fit is guaranteed to remain accurate at any temperature","The rate constant must become zero above 1650 K"],
                    "answer":0,
                    "feedback":"Transfer: recognise the boundary of the evidence. A value outside the fitted temperature range is an extrapolation and needs new supporting data.",
                    "misconception_hints":[
                        "",
                        "Do not silently extend a fitted model beyond its documented range. Mark 1700 K as extrapolation and request new data.",
                        "The upper limit is not a physical switch-off. It is the edge of the evidence used to fit this model."
                    ]
                }
            ]
        &"climate_co2":
            return [
                {"question":"What does the Mauna Loa series represent?","choices":["A station measurement record","A forecast for the next century","A direct global average"],"answer":0,"feedback":"Mauna Loa is a station record; NOAA's global marine surface series is separate."},
                {"question":"What is a baseline year used for?","choices":["Comparing measured values across time","Predicting tomorrow's weather","Changing the original observations"],"answer":0,"feedback":"The selected year defines the measured reference period for the comparison."},
                {"question":"Does this lesson forecast future climate?","choices":["No, it explores observations","Yes, it predicts the exact future","It predicts local rainfall"],"answer":0,"feedback":"This world analyses observational CO₂ records and does not generate a climate forecast."}
            ]
        &"earthquake_catalog":
            return [
                {"question":"What does raising the minimum magnitude do?","choices":["Filters out smaller catalogue events","Moves the recorded epicentres","Predicts the next earthquake"],"answer":0,"feedback":"The filter selects only catalogue events at or above the chosen magnitude."},
                {"question":"What does the event globe show?","choices":["Recorded historical epicentres","Future earthquake predictions","A live hazard warning"],"answer":0,"feedback":"The displayed points come from the fixed historical catalogue snapshot."},
                {"question":"Can this catalogue predict when an earthquake will occur?","choices":["No, it is historical evidence","Yes, exactly","Only in major cities"],"answer":0,"feedback":"Historical event patterns are not an earthquake prediction."}
            ]
        &"openflume_piv":
            return [
                {"question":"What produced the velocity profile?","choices":["Measured particle-image velocimetry","A synthetic CFD run","A hand-drawn estimate"],"answer":0,"feedback":"The values are measured PIV samples from the OpenFlume source."},
                {"question":"What do the error bars represent?","choices":["Source-reported standard deviation","A 95% confidence interval","The instrument range"],"answer":0,"feedback":"The source reports standard deviation, not a confidence interval."},
                {"question":"What does the gate condition code represent?","choices":["A source filename condition code","A velocity unit","A distance in millimetres"],"answer":0,"feedback":"The source codes are preserved as labels; no physical unit is inferred."}
            ]
        &"exoplanet_population":
            return [
                {"question":"What happens when you lower the maximum planet radius?","choices":["Larger planets are filtered out","The planets physically shrink","New planets are discovered"],"answer":0,"feedback":"The filter changes which archive rows are included; it does not change a planet."},
                {"question":"What is the NASA archive snapshot used for?","choices":["Population exploration from confirmed-planet records","A complete unbiased census of all planetary systems","An orbital mechanics simulation"],"answer":0,"feedback":"The snapshot is a useful population dataset but has known selection biases."},
                {"question":"Are the 3D planet sizes and positions to scale?","choices":["No, the atlas is a visual index","Yes, it is an accurate solar system","It is a live telescope image"],"answer":0,"feedback":"The atlas selects real records but uses illustrative visual spacing and scale."}
            ]
        &"battery_ocv":
            return [
                {"question":"What does OCV mean?","choices":["Open-circuit voltage","Over-current value","Operating charge volume"],"answer":0,"feedback":"The source trace records voltage while the cell is resting without an external load."},
                {"question":"What is shown over 24 hours?","choices":["Measured voltage relaxation","A simulated battery fire","A future remaining-life estimate"],"answer":0,"feedback":"Each point comes from the selected source CSV; no future life estimate is made."},
                {"question":"Can this trace alone estimate battery safety or health?","choices":["No, the source is a relaxation record","Yes, it certifies battery safety","Yes, it predicts exact remaining life"],"answer":0,"feedback":"The record does not estimate state of health, remaining useful life or battery safety."}
            ]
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
    _assessment_title.text = "TRANSFER TEST" if str(question.get("phase", "")) == "transfer" else "EXPLAIN  /  %02d" % (_assessment_question_index + 1)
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
    if index < 0 or index >= _assessment_questions[_assessment_question_index].get("choices", []).size():
        return
    _assessment_attempts += 1
    _assessment_question_attempts += 1
    var question: Dictionary = _assessment_questions[_assessment_question_index]
    var phase := str(question.get("phase", "explain"))
    var step_id := StringName("transfer_1700_k" if phase == "transfer" else "explain_%02d" % (_assessment_question_index + 1))
    var choices: Array = question.get("choices", [])
    var selected_answer := str(choices[index])
    var evidence := {
        "question": str(question.get("question", "")),
        "selected_index": index,
        "selected_answer": selected_answer,
        "temperature_k": 1700.0 if phase == "transfer" else float(_parameter_values.get("temperature_k", 0.0)),
        "attempt": _assessment_question_attempts
    }

    if index != _assessment_correct_index:
        if is_instance_valid(_assessment_repair_button):
            _assessment_repair_button.visible = _mission.mission_id == &"reaction_landscape"
        var hints: Array = question.get("misconception_hints", [])
        var hint := str(hints[index]) if index >= 0 and index < hints.size() else ""
        if hint.is_empty():
            hint = "Recheck the instrument setting and the evidence before trying again."
        _last_patch_hint = hint
        _assessment_feedback.text = "PATCH  /  " + hint
        _assessment_feedback.add_theme_color_override("font_color", Color("#E9BE83"))
        if GameSignals:
            GameSignals.explanation_step_completed.emit(step_id, StringName("option_%d" % (index + 1)), false, evidence)
            var misconception_id := &"transfer_extrapolation" if phase == "transfer" else (&"temperature_rate" if _assessment_question_index == 0 else &"kinetics_concept")
            GameSignals.misconception_hint_requested.emit(misconception_id, evidence)
            GameSignals.misconception_hint_provided.emit(misconception_id, hint)
            if phase == "transfer":
                GameSignals.transfer_case_completed.emit(1700.0, false, evidence)
            GameSignals.audio_cue_requested.emit(&"error", {"volume_scale": 0.55})
        var music_manager := get_node_or_null("/root/MusicManager")
        if music_manager != null:
            music_manager.call("hint_shown")
        return

    if is_instance_valid(_assessment_repair_button):
        _assessment_repair_button.visible = false
    _assessment_responses.append({
        "phase": phase,
        "question": _assessment_copy.text,
        "selected_answer": selected_answer,
        "attempts": _assessment_question_attempts,
        "correct": true,
        "explanation": explanation
    })
    _assessment_correct_count += 1
    if GameSignals:
        GameSignals.explanation_step_completed.emit(step_id, &"correct", true, evidence)
        if phase == "transfer":
            GameSignals.transfer_case_completed.emit(1700.0, true, evidence)
        GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.35})
    var music_manager := get_node_or_null("/root/MusicManager")
    if music_manager != null:
        music_manager.call("hint_hidden")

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
    var mastery_evidence := {
        "prediction": _last_prediction_statement if not _last_prediction_statement.is_empty() else "No explicit prediction; outcome explored through hands-on trial.",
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
    if is_instance_valid(_assessment_toggle_button):
        _assessment_toggle_button.text = "REVIEW CHECK"
        _assessment_toggle_button.disabled = false
    mastery_completed.emit(_mission.mission_id, 1.0, mastery_evidence)


func get_patch_hint_summary() -> String:
    if not _last_patch_hint.is_empty():
        return "MISCONCEPTION DETECTED  /  " + _last_patch_hint + "\n\nPATCH IS OFFLINE AND RULE-BASED. Use the physical bench controls to set up a new temperature trial, make a fresh prediction and run the model again."
    return "NO ACTIVE MISCONCEPTION  /  PATCH IS READY. Make a prediction, run the NIST-bounded model and complete the explanation and transfer checks.\n\nPATCH does not use a cloud service or send learner data anywhere."


func _on_repair_trial_requested() -> void:
    if _mission == null or _mission.mission_id != &"reaction_landscape":
        return
    _last_patch_hint = ""
    var current_temperature := float(_parameter_values.get("temperature_k", 1450.0))
    var next_temperature := current_temperature + 50.0
    if next_temperature > 1650.0:
        next_temperature = maxf(1250.0, current_temperature - 50.0)
    _parameter_values["temperature_k"] = next_temperature
    instrument_configuration_changed.emit(_parameter_values.duplicate(true))
    _reset_assessment()
    _prediction_input.text = ""
    _prediction_input.editable = true
    if is_instance_valid(_lock_button):
        _lock_button.disabled = false
    if is_instance_valid(_run_button):
        _run_button.disabled = false
    prediction_cleared.emit()
    show_notice("PATCH  /  NEW TRIAL READY AT %.0f K  ·  MAKE A NEW PREDICTION AND RUN AGAIN" % next_temperature)


func commit_prediction_statement(statement: String) -> bool:
    if _mission == null or not is_instance_valid(_prediction_input):
        return false
    if not _prediction_input.editable or statement.strip_edges().is_empty():
        return false
    _prediction_input.text = statement.strip_edges()
    _on_lock_prediction()
    return not _prediction_input.editable


func _reset_assessment(preserve_prediction: bool = false) -> void:
    var prediction_to_preserve := _last_prediction_statement if preserve_prediction else ""
    _assessment_started = false
    if is_instance_valid(_assessment_panel):
        _assessment_panel.visible = false
    if is_instance_valid(_assessment_toggle_button):
        _assessment_toggle_button.disabled = true
        _assessment_toggle_button.text = "FIELD CHECK"
    _assessment_complete = false
    _assessment_correct_index = -1
    _assessment_attempts = 0
    _assessment_question_attempts = 0
    _assessment_question_index = 0
    _assessment_correct_count = 0
    _assessment_questions.clear()
    _assessment_responses.clear()
    _last_result.clear()
    _last_prediction_statement = prediction_to_preserve
    if is_instance_valid(_assessment_repair_button):
        _assessment_repair_button.visible = false
    if is_instance_valid(_assessment_steps):
        _assessment_steps.visible = true
    if is_instance_valid(_assessment_title):
        _assessment_title.text = "Ready?"
    if is_instance_valid(_assessment_copy):
        _assessment_copy.text = "Run the model to unlock the explain and transfer check."
    if is_instance_valid(_assessment_progress):
        _assessment_progress.text = "WAITING FOR FIRST RUN"
    if is_instance_valid(_assessment_feedback):
        _assessment_feedback.text = "Your progress stays on this device."
        _assessment_feedback.add_theme_color_override("font_color", TEXT_MUTED)
    if is_instance_valid(_assessment_options):
        for child in _assessment_options.get_children():
            child.queue_free()


func _on_scenario_selected(index: int) -> void:
    if index < 0 or index >= _scenario_definitions.size():
        return
    var scenario: Dictionary = _scenario_definitions[index]
    var parameters: Dictionary = scenario.get("parameters", {})
    _applying_scenario = true
    _parameter_values = parameters.duplicate(true)
    _applying_scenario = false
    instrument_configuration_changed.emit(_parameter_values.duplicate(true))
    if is_instance_valid(_scenario_hint):
        _scenario_hint.text = str(scenario.get("description", ""))
    _prediction_input.text = ""
    _prediction_input.editable = true
    _lock_button.disabled = false
    _run_button.disabled = false
    prediction_cleared.emit()
    _reset_assessment()
    if is_instance_valid(_passport_button):
        _passport_button.disabled = true
    _result_label.text = "Condition loaded. Run the model to see what changes."
    show_notice("INSTRUMENT CONDITION LOADED")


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
    return [
        {"label": "Lower setting", "statement": "Reducing the selected setting will change the measured or modelled outcome."},
        {"label": "Raise setting", "statement": "Increasing the selected setting will change the measured or modelled outcome."},
        {"label": "Compare", "statement": "A different source-bounded condition will produce a different result."}
    ]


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
    if _mission.mission_id == &"reaction_landscape" and _last_prediction_statement.is_empty():
        show_notice("PREDICT FIRST  /  SELECT RISE, FALL OR NO CHANGE ON THE BENCH PAD")
        return
    _run_button.disabled = true
    show_notice("RUNNING  /  THE MODEL IS RESPONDING")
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
