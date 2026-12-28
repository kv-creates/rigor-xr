extends Control
class_name RigorExperimentHUD

const ChartScript = preload("res://scripts/ui/experiment_chart.gd")
const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")

signal back_requested
signal prediction_locked(mission_id: StringName, prediction: Dictionary)
signal prediction_cleared
signal run_requested(mission_id: StringName, parameters: Dictionary)
signal export_protocol_requested(mission_id: StringName, parameters: Dictionary)
signal import_protocol_requested

var _mission: RigorMissionDefinition
var _discipline_accent: Color = ThemeTokens.ACCENT_PRIMARY
var _parameter_values: Dictionary = {}
var _parameter_controls: Dictionary = {}
var _parameter_value_labels: Dictionary = {}
var _parameter_units: Dictionary = {}
var _prediction_input: LineEdit
var _notice_label: Label
var _notice_panel: PanelContainer
var _result_label: Label
var _result_status_label: Label
var _result_metrics_grid: GridContainer
var _result_details_label: Label
var _chart: RigorExperimentChart
var _lock_button: Button
var _run_button: Button
var _stage_gap: Control
var _chart_panel: PanelContainer
var _result_panel: PanelContainer
var _control_panel: PanelContainer
var _control_content: VBoxContainer
var _collapsed_rail: VBoxContainer
var _minimize_button: Button
var _restore_button: Button
var _panel_collapsed := false
var _expanded_chart_min_width := 400.0
var _chart_width_before_collapse := 0.0


func set_desktop_layout(enabled: bool) -> void:
    if is_instance_valid(_stage_gap):
        _stage_gap.visible = enabled
    if is_instance_valid(_chart_panel):
        _chart_panel.size_flags_stretch_ratio = 1.0


func _toggle_left_panel() -> void:
    _set_left_panel_collapsed(not _panel_collapsed)


func _set_left_panel_collapsed(collapsed: bool) -> void:
    if not is_instance_valid(_control_panel) or not is_instance_valid(_control_content) or not is_instance_valid(_collapsed_rail):
        return
    var state_changed := collapsed != _panel_collapsed
    if state_changed and is_instance_valid(_chart_panel):
        if collapsed:
            _chart_width_before_collapse = maxf(_chart_panel.size.x, _chart_panel.custom_minimum_size.x)
            _chart_panel.custom_minimum_size.x = _chart_width_before_collapse
            _chart_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
        else:
            _chart_panel.custom_minimum_size.x = _expanded_chart_min_width
            _chart_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _panel_collapsed = collapsed
    _control_content.visible = not collapsed
    _collapsed_rail.visible = collapsed
    _control_panel.custom_minimum_size.x = 54.0 if collapsed else 480.0
    var horizontal_padding := 5 if collapsed else 20
    var vertical_padding := 8 if collapsed else 16
    var panel_style := ThemeTokens.make_box(ThemeTokens.SURFACE_HUD, ThemeTokens.BORDER_STRONG, 14, 1, horizontal_padding, vertical_padding)
    panel_style.border_width_top = 3
    panel_style.border_color = _discipline_accent
    _control_panel.add_theme_stylebox_override("panel", panel_style)
    if is_instance_valid(_minimize_button):
        _minimize_button.text = "<"
        _minimize_button.tooltip_text = "Minimize experiment controls"
    if is_instance_valid(_restore_button):
        _restore_button.text = ">"
        _restore_button.tooltip_text = "Expand experiment controls"


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _discipline_accent = ThemeTokens.discipline_accent(mission.discipline) if mission != null else ThemeTokens.ACCENT_PRIMARY
    _parameter_values.clear()
    _parameter_controls.clear()
    _parameter_value_labels.clear()
    _parameter_units.clear()
    if _mission != null:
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
    _chart.configure([])
    if is_instance_valid(_result_panel):
        _result_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_SUBTLE, 9, 1, 12, 10))
    _clear_result_metrics()
    _result_label.text = "Blind protocol loaded. Record your own prediction before running the replicated experiment."
    _result_details_label.text = ""
    _set_result_status("READY FOR REPLICATION", ThemeTokens.STATUS_CAUTION)
    show_notice("BLIND PROTOCOL IMPORTED  ·  RECORD YOUR OWN PREDICTION")


func show_notice(message: String) -> void:
    if not is_instance_valid(_notice_label):
        return
    _notice_label.text = message
    var upper := message.to_upper()
    var accent := ThemeTokens.STATUS_CAUTION
    if upper.contains("LOCKED") or upper.contains("COMPLETE") or upper.contains("IMPORTED"):
        accent = ThemeTokens.STATUS_SUCCESS
    elif upper.contains("ERROR") or upper.contains("UNAVAILABLE") or upper.contains("FAILED") or upper.contains("DOES NOT MATCH") or upper.contains("REJECTED"):
        accent = ThemeTokens.STATUS_ERROR
    _notice_label.add_theme_color_override("font_color", accent.lightened(0.14))
    if is_instance_valid(_notice_panel):
        var ns := ThemeTokens.make_box(Color(accent.r, accent.g, accent.b, 0.14), Color(accent.r, accent.g, accent.b, 0.5), 8, 1, 10, 7)
        ns.border_width_left = 3
        _notice_panel.add_theme_stylebox_override("panel", ns)
    if is_instance_valid(_result_status_label) and (upper.contains("ERROR") or upper.contains("UNAVAILABLE") or upper.contains("FAILED") or upper.contains("REJECTED")):
        _set_result_status("CHECK INPUT OR RESULT", ThemeTokens.STATUS_ERROR)


func show_result(result: Dictionary) -> void:
    if not is_instance_valid(_result_label):
        return
    var summary := str(result.get("summary", "Experiment completed."))
    var metrics: Variant = result.get("metrics", {})
    var detail_lines: Array[String] = []
    _clear_result_metrics()
    if metrics is Dictionary and not metrics.is_empty():
        var metric_count := 0
        for key: Variant in metrics:
            var value: Variant = metrics[key]
            if value is Array or value is Dictionary:
                continue
            var metric_name := str(key).replace("_", " ").to_upper()
            var metric_value := str(value) if value is String or value is StringName or value is bool else _format_metric_value(value)
            if (value is int or value is float) and not (value is bool) and metric_count < 2:
                _result_metrics_grid.add_child(_make_metric_card(metric_name, metric_value))
                metric_count += 1
            else:
                detail_lines.append(metric_name + "  /  " + metric_value)
        _result_metrics_grid.visible = metric_count > 0
    var evidence_source := str(result.get("evidence_source", ""))
    if not evidence_source.is_empty():
        detail_lines.append("SOURCE  /  " + evidence_source)
    var assumptions: Variant = result.get("assumptions", [])
    if assumptions is Array and not assumptions.is_empty():
        for assumption: Variant in assumptions:
            detail_lines.append("• " + str(assumption))
    _result_label.text = summary
    _result_details_label.text = ("ADDITIONAL MEASUREMENTS & PROVENANCE\n" + "\n".join(detail_lines)) if not detail_lines.is_empty() else ""
    _result_details_label.visible = not detail_lines.is_empty()
    _set_result_status("EXPERIMENT COMPLETE", ThemeTokens.STATUS_SUCCESS)
    _chart.configure(result.get("series", []), result.get("reference_series", {}), result.get("additional_series", []))
    if is_instance_valid(_result_panel):
        var success_box := ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.STATUS_SUCCESS, 9, 1, 12, 10)
        success_box.border_width_left = 3
        _result_panel.add_theme_stylebox_override("panel", success_box)
    show_notice("EXPERIMENT COMPLETE  ·  SOURCE & CALCULATED OUTPUT KEPT DISTINCT")


func _make_metric_card(metric_name: String, metric_value: String) -> PanelContainer:
    var card := PanelContainer.new()
    card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    card.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.SURFACE_ELEVATED, ThemeTokens.BORDER_SUBTLE, 9, 1, 10, 7))

    var stack := VBoxContainer.new()
    stack.add_theme_constant_override("separation", 3)
    card.add_child(stack)

    var name_label := Label.new()
    name_label.text = metric_name
    name_label.tooltip_text = metric_name
    name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    name_label.custom_minimum_size.y = 22.0
    name_label.add_theme_color_override("font_color", ThemeTokens.TEXT_MUTED)
    name_label.add_theme_font_size_override("font_size", 9)
    stack.add_child(name_label)

    var value_label := Label.new()
    value_label.text = metric_value
    value_label.clip_text = true
    value_label.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    value_label.add_theme_font_size_override("font_size", 13)
    stack.add_child(value_label)
    return card


func _clear_result_metrics() -> void:
    if not is_instance_valid(_result_metrics_grid):
        return
    for child: Node in _result_metrics_grid.get_children():
        _result_metrics_grid.remove_child(child)
        child.queue_free()
    _result_metrics_grid.visible = false


func _set_result_status(text_value: String, color: Color) -> void:
    if not is_instance_valid(_result_status_label):
        return
    _result_status_label.text = text_value
    _result_status_label.add_theme_color_override("font_color", color)


func _format_metric_value(value: Variant) -> String:
    if value is int:
        var iv := int(value)
        if absi(iv) >= 10000000:
            return _compact_scientific(float(iv))
        return str(iv)
    var number := float(value)
    if absf(number) >= 1000000.0 or (absf(number) > 0.0 and absf(number) < 0.0001):
        return _compact_scientific(number)
    if absf(number) >= 10000.0:
        return String.num(number, 1)
    return String.num(number, 4)


func _compact_scientific(value: float) -> String:
    if value == 0.0:
        return "0"
    var sign_str := "-" if value < 0.0 else ""
    var abs_v := absf(value)
    var exponent := int(floor(log(abs_v) / log(10.0)))
    var mantissa := abs_v / pow(10.0, float(exponent))
    if mantissa >= 9.995:
        mantissa /= 10.0
        exponent += 1
    return sign_str + String.num(mantissa, 3) + "e" + str(exponent)


func _build() -> void:
    _panel_collapsed = false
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

    # Left instrument control rail with top discipline bar
    var panel := PanelContainer.new()
    _control_panel = panel
    panel.custom_minimum_size = Vector2(480, 0)
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var rail_style := ThemeTokens.make_box(ThemeTokens.SURFACE_HUD, ThemeTokens.BORDER_STRONG, 14, 1, 20, 16)
    rail_style.border_width_top = 3
    rail_style.border_color = ThemeTokens.BORDER_STRONG
    panel.add_theme_stylebox_override("panel", rail_style)
    row.add_child(panel)

    var panel_stack := VBoxContainer.new()
    panel_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
    panel.add_child(panel_stack)

    var content := VBoxContainer.new()
    _control_content = content
    content.add_theme_constant_override("separation", 8)
    panel_stack.add_child(content)

    var collapsed_rail := VBoxContainer.new()
    _collapsed_rail = collapsed_rail
    collapsed_rail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    collapsed_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
    collapsed_rail.add_theme_constant_override("separation", 8)
    collapsed_rail.visible = false
    panel_stack.add_child(collapsed_rail)

    _restore_button = Button.new()
    _restore_button.text = ">"
    _restore_button.tooltip_text = "Expand experiment controls"
    _restore_button.custom_minimum_size = Vector2(38, 38)
    ThemeTokens.apply_secondary_button(_restore_button, 38.0)
    _restore_button.pressed.connect(_toggle_left_panel)
    collapsed_rail.add_child(_restore_button)

    # Top discipline accent bar
    var stripe := ColorRect.new()
    stripe.color = _discipline_accent
    stripe.custom_minimum_size = Vector2(0, 3)
    stripe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.add_child(stripe)

    # Navigation & discipline badge
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 8)
    top_row.alignment = BoxContainer.ALIGNMENT_CENTER
    content.add_child(top_row)

    var code_tag := ThemeTokens.discipline_code(_mission.discipline if _mission != null else "")
    top_row.add_child(ThemeTokens.make_badge(code_tag, _discipline_accent, true))

    var kicker := Label.new()
    kicker.text = (_mission.discipline if _mission != null else "EXPERIMENT") + "  /  LAB"
    kicker.add_theme_color_override("font_color", _discipline_accent.lightened(0.12))
    kicker.add_theme_font_size_override("font_size", 10)
    kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(kicker)

    _minimize_button = Button.new()
    _minimize_button.text = "<"
    _minimize_button.tooltip_text = "Minimize experiment controls"
    _minimize_button.custom_minimum_size = Vector2(34, 36)
    ThemeTokens.apply_secondary_button(_minimize_button, 36.0)
    _minimize_button.pressed.connect(_toggle_left_panel)
    top_row.add_child(_minimize_button)

    var back_button := Button.new()
    back_button.text = "← Atlas"
    ThemeTokens.apply_secondary_button(back_button, 36.0)
    back_button.pressed.connect(func() -> void: back_requested.emit())
    top_row.add_child(back_button)

    var title := Label.new()
    title.text = _mission.title if _mission != null else "Experiment"
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    title.add_theme_font_size_override("font_size", 23)
    content.add_child(title)

    var description := Label.new()
    description.text = _mission.description if _mission != null else ""
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_color_override("font_color", ThemeTokens.TEXT_SECONDARY)
    description.add_theme_font_size_override("font_size", 12)
    content.add_child(description)

    var evidence_panel := PanelContainer.new()
    evidence_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(
        Color(_discipline_accent.r, _discipline_accent.g, _discipline_accent.b, 0.08),
        Color(_discipline_accent.r, _discipline_accent.g, _discipline_accent.b, 0.32),
        9, 1, 10, 7
    ))
    content.add_child(evidence_panel)

    var evidence_line := Label.new()
    evidence_line.text = _mission.evidence_note if _mission != null else ""
    evidence_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    evidence_line.add_theme_color_override("font_color", ThemeTokens.TEXT_SECONDARY)
    evidence_line.add_theme_font_size_override("font_size", 10)
    evidence_panel.add_child(evidence_line)

    var sep := HSeparator.new()
    sep.add_theme_color_override("separator", ThemeTokens.BORDER_SUBTLE)
    content.add_child(sep)

    # Step 01: Experiment Parameters
    content.add_child(ThemeTokens.make_step_header("01", "EXPERIMENT PARAMETERS", _discipline_accent))

    var parameter_scroll := ScrollContainer.new()
    parameter_scroll.custom_minimum_size = Vector2(0, 190)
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

    # Step 02: Prediction Lock & Run
    content.add_child(ThemeTokens.make_step_header("02", "PREDICT, LOCK & RUN", _discipline_accent))

    _prediction_input = LineEdit.new()
    _prediction_input.placeholder_text = "State your hypothesis before running..."
    ThemeTokens.apply_input(_prediction_input, 40.0)
    content.add_child(_prediction_input)

    var action_row := HBoxContainer.new()
    action_row.add_theme_constant_override("separation", 8)
    content.add_child(action_row)

    _lock_button = Button.new()
    _lock_button.text = "Lock prediction"
    _lock_button.custom_minimum_size.x = 150.0
    ThemeTokens.apply_secondary_button(_lock_button, 42.0)
    _lock_button.pressed.connect(_on_lock_prediction)
    action_row.add_child(_lock_button)

    _run_button = Button.new()
    _run_button.text = "Run experiment  →"
    _run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_primary_button(_run_button, ThemeTokens.ACCENT_PRIMARY, 42.0)
    _run_button.pressed.connect(_on_run_experiment)
    action_row.add_child(_run_button)

    # Blind protocol actions
    var capsule_row := HBoxContainer.new()
    capsule_row.add_theme_constant_override("separation", 8)
    content.add_child(capsule_row)

    var export_button := Button.new()
    export_button.text = "Export blind protocol"
    export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    ThemeTokens.apply_secondary_button(export_button, 36.0)
    export_button.pressed.connect(func() -> void:
        if _mission != null:
            export_protocol_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    )
    capsule_row.add_child(export_button)

    var import_button := Button.new()
    import_button.text = "Import protocol"
    ThemeTokens.apply_secondary_button(import_button, 36.0)
    import_button.pressed.connect(func() -> void: import_protocol_requested.emit())
    capsule_row.add_child(import_button)

    # Status notice pill
    _notice_panel = PanelContainer.new()
    content.add_child(_notice_panel)
    _notice_label = Label.new()
    _notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice_label.add_theme_font_size_override("font_size", 10)
    _notice_panel.add_child(_notice_label)
    show_notice("READY  ·  SCIENTIFIC OUTPUT IS COMPUTED LOCALLY")

    # Results & provenance use compact metric cards with complete details below.
    _result_panel = PanelContainer.new()
    _result_panel.custom_minimum_size = Vector2(0, 142)
    _result_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _result_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_SUBTLE, 9, 1, 12, 10))
    content.add_child(_result_panel)

    var result_stack := VBoxContainer.new()
    result_stack.add_theme_constant_override("separation", 8)
    _result_panel.add_child(result_stack)

    var result_header := HBoxContainer.new()
    result_header.add_theme_constant_override("separation", 8)
    result_stack.add_child(result_header)

    var result_marker := ColorRect.new()
    result_marker.custom_minimum_size = Vector2(7, 7)
    result_marker.color = ThemeTokens.TEXT_MUTED
    result_header.add_child(result_marker)

    _result_status_label = Label.new()
    _result_status_label.text = "AWAITING EXPERIMENT"
    _result_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _result_status_label.add_theme_color_override("font_color", ThemeTokens.TEXT_MUTED)
    _result_status_label.add_theme_font_size_override("font_size", 10)
    result_header.add_child(_result_status_label)

    var result_scroll := ScrollContainer.new()
    result_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    result_stack.add_child(result_scroll)

    var result_content := VBoxContainer.new()
    result_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    result_content.add_theme_constant_override("separation", 8)
    result_scroll.add_child(result_content)

    _result_label = Label.new()
    _result_label.text = "No experiment has been run in this session.\nAdjust parameters, lock a prediction, and click Run experiment."
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _result_label.add_theme_color_override("font_color", ThemeTokens.TEXT_SECONDARY)
    _result_label.add_theme_font_size_override("font_size", 12)
    result_content.add_child(_result_label)

    _result_metrics_grid = GridContainer.new()
    _result_metrics_grid.columns = 2
    _result_metrics_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _result_metrics_grid.add_theme_constant_override("h_separation", 8)
    _result_metrics_grid.add_theme_constant_override("v_separation", 8)
    _result_metrics_grid.visible = false
    result_content.add_child(_result_metrics_grid)

    _result_details_label = Label.new()
    _result_details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_details_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _result_details_label.add_theme_color_override("font_color", ThemeTokens.TEXT_MUTED)
    _result_details_label.add_theme_font_size_override("font_size", 10)
    _result_details_label.visible = false
    result_content.add_child(_result_details_label)

    # Center unobstructed 3D stage gap (passes orbit/zoom pointer events through)
    _stage_gap = Control.new()
    _stage_gap.name = "Visible3DStageGap"
    _stage_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stage_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _stage_gap.size_flags_stretch_ratio = 1.15
    row.add_child(_stage_gap)

    # Right evidence chart panel (compact <= 460 px for tests & 3D visibility)
    var chart_panel := PanelContainer.new()
    _chart_panel = chart_panel
    chart_panel.name = "EvidenceChartPanel"
    chart_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chart_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _expanded_chart_min_width = 400.0
    chart_panel.custom_minimum_size = Vector2(_expanded_chart_min_width, 300)
    var chart_box := ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_STRONG, 14, 1, 2, 2)
    chart_panel.add_theme_stylebox_override("panel", chart_box)
    row.add_child(chart_panel)

    _chart = ChartScript.new() as RigorExperimentChart
    _chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
    chart_panel.add_child(_chart)

    _set_left_panel_collapsed(false)


func _build_parameter_control(parameter: Dictionary) -> Control:
    var wrapper := PanelContainer.new()
    wrapper.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_SUBTLE, 8, 1, 11, 6))

    var container := VBoxContainer.new()
    container.add_theme_constant_override("separation", 4)
    wrapper.add_child(container)

    var parameter_id := str(parameter.get("id", ""))
    var parameter_label := str(parameter.get("label", parameter_id))
    var unit := str(parameter.get("unit", ""))
    var minimum := float(parameter.get("min", 0.0))
    var maximum := float(parameter.get("max", 1.0))
    var step := float(parameter.get("step", 0.01))
    var default_value := float(parameter.get("default", minimum))

    var header := HBoxContainer.new()
    container.add_child(header)

    var label := Label.new()
    label.text = parameter_label
    label.add_theme_color_override("font_color", ThemeTokens.TEXT_PRIMARY)
    label.add_theme_font_size_override("font_size", 12)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(label)

    var value_label := Label.new()
    value_label.text = _format_value(default_value, unit)
    value_label.add_theme_color_override("font_color", _discipline_accent.lightened(0.14))
    value_label.add_theme_font_size_override("font_size", 11)
    value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    value_label.custom_minimum_size.x = 96.0
    header.add_child(value_label)
    _parameter_value_labels[parameter_id] = value_label
    _parameter_units[parameter_id] = unit

    if parameter.has("options"):
        var selector := OptionButton.new()
        selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
        ThemeTokens.apply_option_button(selector, 38.0)
        selector.item_selected.connect(func(index: int) -> void:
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
            _parameter_values[parameter_id] = value
            value_label.text = _format_value(value, unit)
            _on_parameters_changed()
        )
        container.add_child(slider)
        _parameter_controls[parameter_id] = slider
    return wrapper


func _on_parameters_changed() -> void:
    if not is_instance_valid(_prediction_input) or _prediction_input.editable:
        return
    _prediction_input.editable = true
    _lock_button.disabled = false
    prediction_cleared.emit()
    _chart.configure([])
    if is_instance_valid(_result_panel):
        _result_panel.add_theme_stylebox_override("panel", ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_SUBTLE, 9, 1, 12, 10))
    _clear_result_metrics()
    _result_label.text = "Parameters changed. Lock your prediction again before running."
    _result_details_label.text = ""
    _set_result_status("PREDICTION REQUIRED", ThemeTokens.STATUS_CAUTION)
    show_notice("PARAMETERS CHANGED  ·  LOCK YOUR PREDICTION AGAIN")


func _format_value(value: float, unit: String) -> String:
    var decimals := 3
    if absf(value) > 0.0 and absf(value) < 0.0001:
        return _compact_scientific(value) + ("" if unit.is_empty() else " " + unit)
    if absf(value) < 0.1:
        decimals = 6
    var formatted := String.num(value, decimals)
    return formatted if unit.is_empty() else formatted + " " + unit


func _on_lock_prediction() -> void:
    if _mission == null:
        return
    var statement := _prediction_input.text.strip_edges()
    if statement.is_empty():
        show_notice("ADD A PREDICTION BEFORE LOCKING IT.")
        return
    _prediction_input.editable = false
    _lock_button.disabled = true
    prediction_locked.emit(_mission.mission_id, {"statement": statement})
    show_notice("PREDICTION LOCKED  ·  NOW RUN THE EXPERIMENT")


func _on_run_experiment() -> void:
    if _mission == null:
        return
    if _prediction_input.editable:
        show_notice("LOCK YOUR PREDICTION BEFORE RUNNING THE EXPERIMENT.")
        return
    _run_button.disabled = true
    show_notice("RUNNING LOCAL SCIENTIFIC MODEL...")
    run_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    _run_button.disabled = false
