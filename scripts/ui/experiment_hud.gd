extends Control
class_name RigorExperimentHUD

const PANEL_BG := Color(0.047, 0.09, 0.15, 0.96)
const TEXT_MAIN := Color("#F1F5FB")
const TEXT_MUTED := Color("#A0AEC1")
const ACCENT := Color("#66D9E8")
const ChartScript = preload("res://scripts/ui/experiment_chart.gd")

signal back_requested
signal prediction_locked(mission_id: StringName, prediction: Dictionary)
signal prediction_cleared
signal run_requested(mission_id: StringName, parameters: Dictionary)
signal export_protocol_requested(mission_id: StringName, parameters: Dictionary)
signal import_protocol_requested

var _mission: RigorMissionDefinition
var _parameter_values: Dictionary = {}
var _parameter_controls: Dictionary = {}
var _parameter_value_labels: Dictionary = {}
var _parameter_units: Dictionary = {}
var _prediction_input: LineEdit
var _notice_label: Label
var _result_label: Label
var _chart: RigorExperimentChart
var _lock_button: Button
var _run_button: Button
var _stage_gap: Control
var _chart_panel: PanelContainer

func set_desktop_layout(enabled: bool) -> void:
    if is_instance_valid(_stage_gap):
        _stage_gap.visible = enabled
    if is_instance_valid(_chart_panel):
        _chart_panel.size_flags_stretch_ratio = 1.0


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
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
    _chart.configure([])
    _result_label.text = "Blind protocol loaded. Record your own prediction before running the replicated experiment."
    show_notice("BLIND PROTOCOL IMPORTED  /  ORIGINAL PREDICTION AND RESULT WERE NOT INCLUDED")


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func show_result(result: Dictionary) -> void:
    if not is_instance_valid(_result_label):
        return
    var summary := str(result.get("summary", "Experiment completed."))
    var metrics: Variant = result.get("metrics", {})
    if metrics is Dictionary and not metrics.is_empty():
        summary += "\n\nKEY MEASUREMENTS"
        for key: Variant in metrics:
            var value: Variant = metrics[key]
            if value is String or value is StringName:
                summary += "\n" + str(key).replace("_", " ").capitalize() + "  /  " + str(value)
            elif not (value is Array or value is Dictionary):
                summary += "\n" + str(key).replace("_", " ").to_upper() + "  /  " + _format_metric_value(value)
    var evidence_source := str(result.get("evidence_source", ""))
    if not evidence_source.is_empty():
        summary += "\n\nSOURCE / " + evidence_source
    var assumptions: Variant = result.get("assumptions", [])
    if assumptions is Array and not assumptions.is_empty():
        summary += "\n\nMODEL & EVIDENCE NOTES"
        for assumption: Variant in assumptions:
            summary += "\n• " + str(assumption)
    _result_label.text = summary
    _chart.configure(result.get("series", []), result.get("reference_series", {}), result.get("additional_series", []))
    _notice_label.text = "EXPERIMENT COMPLETE  /  SOURCE DATA AND CALCULATED OUTPUT ARE KEPT DISTINCT"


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
    margin.add_theme_constant_override("margin_left", 20)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    margin.add_theme_constant_override("margin_right", 20)
    add_child(margin)

    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    margin.add_child(row)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(430, 0)
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = PANEL_BG
    panel_style.border_color = Color("#456078")
    panel_style.set_border_width_all(1)
    panel_style.set_corner_radius_all(18)
    panel_style.content_margin_left = 20
    panel_style.content_margin_right = 20
    panel_style.content_margin_top = 18
    panel_style.content_margin_bottom = 18
    panel.add_theme_stylebox_override("panel", panel_style)
    row.add_child(panel)

    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 9)
    panel.add_child(content)

    var top_row := HBoxContainer.new()
    content.add_child(top_row)
    var kicker := Label.new()
    kicker.text = "RIGOR  /  EXPERIMENT WORKSPACE"
    kicker.add_theme_color_override("font_color", ACCENT)
    kicker.add_theme_font_size_override("font_size", 10)
    kicker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(kicker)
    var back_button := Button.new()
    back_button.text = "← Atlas"
    back_button.pressed.connect(func() -> void: back_requested.emit())
    top_row.add_child(back_button)

    var title := Label.new()
    title.text = _mission.title if _mission != null else "Experiment"
    title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    title.add_theme_color_override("font_color", TEXT_MAIN)
    title.add_theme_font_size_override("font_size", 22)
    content.add_child(title)

    var description := Label.new()
    description.text = _mission.description if _mission != null else ""
    description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    description.add_theme_color_override("font_color", TEXT_MUTED)
    description.add_theme_font_size_override("font_size", 12)
    content.add_child(description)
    content.add_child(HSeparator.new())

    var parameters_heading := Label.new()
    parameters_heading.text = "01  /  EXPERIMENT PARAMETERS"
    parameters_heading.add_theme_color_override("font_color", ACCENT)
    parameters_heading.add_theme_font_size_override("font_size", 10)
    content.add_child(parameters_heading)

    var parameter_scroll := ScrollContainer.new()
    parameter_scroll.custom_minimum_size = Vector2(0, 185)
    parameter_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    parameter_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(parameter_scroll)
    var parameter_list := VBoxContainer.new()
    parameter_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parameter_list.add_theme_constant_override("separation", 12)
    parameter_scroll.add_child(parameter_list)
    for parameter: Dictionary in _mission.parameters:
        parameter_list.add_child(_build_parameter_control(parameter))

    var prediction_heading := Label.new()
    prediction_heading.text = "02  /  LOCK YOUR PREDICTION"
    prediction_heading.add_theme_color_override("font_color", ACCENT)
    prediction_heading.add_theme_font_size_override("font_size", 10)
    content.add_child(prediction_heading)

    _prediction_input = LineEdit.new()
    _prediction_input.placeholder_text = "What do you expect to happen?"
    _prediction_input.custom_minimum_size.y = 38
    content.add_child(_prediction_input)
    _lock_button = Button.new()
    _lock_button.text = "Lock prediction"
    _lock_button.pressed.connect(_on_lock_prediction)
    content.add_child(_lock_button)

    var action_row := HBoxContainer.new()
    content.add_child(action_row)
    _run_button = Button.new()
    _run_button.text = "Run experiment  →"
    _run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _run_button.add_theme_color_override("font_color", Color("#06131D"))
    _run_button.add_theme_stylebox_override("normal", _button_style(ACCENT))
    _run_button.add_theme_stylebox_override("hover", _button_style(Color("#91E7F0")))
    _run_button.pressed.connect(_on_run_experiment)
    action_row.add_child(_run_button)

    var capsule_row := HBoxContainer.new()
    content.add_child(capsule_row)
    var export_button := Button.new()
    export_button.text = "Export blind protocol"
    export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    export_button.pressed.connect(func() -> void:
        if _mission != null:
            export_protocol_requested.emit(_mission.mission_id, _parameter_values.duplicate(true))
    )
    capsule_row.add_child(export_button)
    var import_button := Button.new()
    import_button.text = "Import protocol"
    import_button.pressed.connect(func() -> void: import_protocol_requested.emit())
    capsule_row.add_child(import_button)

    _notice_label = Label.new()
    _notice_label.text = "READY  /  SCIENTIFIC OUTPUT IS COMPUTED LOCALLY"
    _notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice_label.add_theme_color_override("font_color", Color("#F1C47C"))
    _notice_label.add_theme_font_size_override("font_size", 10)
    content.add_child(_notice_label)

    var result_scroll := ScrollContainer.new()
    result_scroll.custom_minimum_size = Vector2(0, 178)
    result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    content.add_child(result_scroll)
    _result_label = Label.new()
    _result_label.text = "No experiment has been run in this session."
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _result_label.add_theme_color_override("font_color", TEXT_MAIN)
    _result_label.add_theme_font_size_override("font_size", 11)
    result_scroll.add_child(_result_label)

    _stage_gap = Control.new()
    _stage_gap.name = "Visible3DStageGap"
    _stage_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _stage_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _stage_gap.size_flags_stretch_ratio = 1.2
    row.add_child(_stage_gap)

    var chart_panel := PanelContainer.new()
    _chart_panel = chart_panel
    chart_panel.name = "EvidenceChartPanel"
    chart_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    chart_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    chart_panel.custom_minimum_size = Vector2(380, 300)
    var chart_style := StyleBoxFlat.new()
    chart_style.bg_color = Color("#0B1422")
    chart_style.border_color = Color("#26364D")
    chart_style.set_border_width_all(1)
    chart_style.set_corner_radius_all(12)
    chart_panel.add_theme_stylebox_override("panel", chart_style)
    row.add_child(chart_panel)
    _chart = ChartScript.new() as RigorExperimentChart
    _chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
    chart_panel.add_child(_chart)


func _build_parameter_control(parameter: Dictionary) -> Control:
    var container := VBoxContainer.new()
    container.add_theme_constant_override("separation", 5)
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
    label.add_theme_color_override("font_color", TEXT_MAIN)
    label.add_theme_font_size_override("font_size", 12)
    label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(label)
    var value_label := Label.new()
    value_label.text = _format_value(default_value, unit)
    value_label.add_theme_color_override("font_color", ACCENT)
    value_label.add_theme_font_size_override("font_size", 11)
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
        slider.value_changed.connect(func(value: float) -> void:
            _parameter_values[parameter_id] = value
            value_label.text = _format_value(value, unit)
            _on_parameters_changed()
        )
        container.add_child(slider)
        _parameter_controls[parameter_id] = slider
    return container

func _on_parameters_changed() -> void:
    if not is_instance_valid(_prediction_input) or _prediction_input.editable:
        return
    _prediction_input.editable = true
    _lock_button.disabled = false
    prediction_cleared.emit()
    _chart.configure([])
    _result_label.text = "Parameters changed. Lock your prediction again before running."
    show_notice("PARAMETERS CHANGED  /  LOCK YOUR PREDICTION AGAIN")

func _format_value(value: float, unit: String) -> String:
    var decimals := 3
    if absf(value) > 0.0 and absf(value) < 0.0001:
        return String.num_scientific(value) + ("" if unit.is_empty() else " " + unit)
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
    show_notice("PREDICTION LOCKED  /  NOW RUN THE EXPERIMENT")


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


func _button_style(color: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.set_corner_radius_all(9)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 9
    style.content_margin_bottom = 9
    return style
