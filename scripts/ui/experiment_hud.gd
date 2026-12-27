extends Control
class_name RigorExperimentHUD

const PANEL_BG := Color(0.047, 0.09, 0.15, 0.96)
const TEXT_MAIN := Color("#F1F5FB")
const TEXT_MUTED := Color("#A0AEC1")
const ACCENT := Color("#66D9E8")

signal back_requested
signal prediction_locked(mission_id: StringName, prediction: Dictionary)
signal run_requested(mission_id: StringName, parameters: Dictionary)

var _mission: RigorMissionDefinition
var _parameter_values: Dictionary = {}
var _prediction_input: LineEdit
var _notice_label: Label
var _result_label: Label
var _lock_button: Button
var _run_button: Button


func configure(mission: RigorMissionDefinition) -> void:
    _mission = mission
    _parameter_values.clear()
    for parameter: Dictionary in _mission.parameters:
        _parameter_values[str(parameter.get("id", ""))] = float(parameter.get("default", 0.0))
    _build()


func show_notice(message: String) -> void:
    if is_instance_valid(_notice_label):
        _notice_label.text = message


func show_result(result: Dictionary) -> void:
    if not is_instance_valid(_result_label):
        return
    var summary := str(result.get("summary", "Experiment completed."))
    var metrics: Variant = result.get("metrics", {})
    if metrics is Dictionary and not metrics.is_empty():
        summary += "\n" + JSON.stringify(metrics, "  ")
    _result_label.text = summary
    _notice_label.text = "EXPERIMENT COMPLETE  /  REVIEW THE RESULT AND MODEL ASSUMPTIONS"


func _build() -> void:
    for child: Node in get_children():
        remove_child(child)
        child.queue_free()

    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 20)
    margin.add_theme_constant_override("margin_top", 20)
    margin.add_theme_constant_override("margin_bottom", 20)
    margin.add_theme_constant_override("margin_right", 20)
    add_child(margin)

    var row := HBoxContainer.new()
    margin.add_child(row)

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(420, 0)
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
    content.add_theme_constant_override("separation", 10)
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

    var separator := HSeparator.new()
    separator.add_theme_color_override("separator", Color("#34465B"))
    content.add_child(separator)

    var parameters_heading := Label.new()
    parameters_heading.text = "01  /  EXPERIMENT PARAMETERS"
    parameters_heading.add_theme_color_override("font_color", ACCENT)
    parameters_heading.add_theme_font_size_override("font_size", 10)
    content.add_child(parameters_heading)

    var parameter_scroll := ScrollContainer.new()
    parameter_scroll.custom_minimum_size = Vector2(0, 230)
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

    _notice_label = Label.new()
    _notice_label.text = "READY  /  MODEL OUTPUT IS SUPPLIED BY THE SCIENCE ADAPTER"
    _notice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice_label.add_theme_color_override("font_color", Color("#F1C47C"))
    _notice_label.add_theme_font_size_override("font_size", 10)
    content.add_child(_notice_label)

    _result_label = Label.new()
    _result_label.text = "No experiment has been run in this session."
    _result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _result_label.add_theme_color_override("font_color", TEXT_MAIN)
    _result_label.add_theme_font_size_override("font_size", 12)
    content.add_child(_result_label)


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

    var slider := HSlider.new()
    slider.min_value = minimum
    slider.max_value = maximum
    slider.step = step
    slider.value = default_value
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.value_changed.connect(
        func(value: float) -> void:
            _parameter_values[parameter_id] = value
            value_label.text = _format_value(value, unit)
    )
    container.add_child(slider)

    return container


func _format_value(value: float, unit: String) -> String:
    var decimals := 3
    if absf(value) < 0.001:
        decimals = 8
    elif absf(value) < 0.1:
        decimals = 6
    var formatted := String.num(value, decimals)
    if unit.is_empty():
        return formatted
    return formatted + " " + unit


func _on_lock_prediction() -> void:
    if _mission == null:
        return
    var statement := _prediction_input.text.strip_edges()
    if statement.is_empty():
        show_notice("ADD A PREDICTION BEFORE LOCKING IT.")
        return

    _prediction_input.editable = false
    _lock_button.disabled = true
    var prediction := {"statement": statement}
    prediction_locked.emit(_mission.mission_id, prediction)
    show_notice("PREDICTION LOCKED  /  NOW RUN THE EXPERIMENT")


func _on_run_experiment() -> void:
    if _mission == null:
        return
    if _prediction_input.editable:
        show_notice("LOCK YOUR PREDICTION BEFORE RUNNING THE EXPERIMENT.")
        return
    _run_button.disabled = true
    show_notice("RUN REQUEST SENT  /  WAITING FOR THE SCIENCE ADAPTER")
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
