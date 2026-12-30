extends CanvasLayer
class_name RigorChemistrySystemMenu

signal settings_changed(settings: Dictionary)
signal control_lock_changed(locked: bool)
signal restart_requested
signal teacher_report_requested

const SETTINGS_PATH := "user://settings.cfg"

var _settings := {
    "captions": true,
    "seated_mode": false,
    "hand_smoothing": true,
    "music": 0.65,
    "sfx": 0.8,
    "ambience": 0.45,
    "tutorial_seen": false
}
var _root: Control
var _card: PanelContainer
var _title: Label
var _description: Label
var _begin_button: Button
var _pause_open := false
var _tutorial_open := false
var _captions_check: CheckButton
var _seated_check: CheckButton
var _smoothing_check: CheckButton
var _sliders: Dictionary = {}


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 80
    _load_settings()
    _build_ui()
    _apply_values_to_controls()
    settings_changed.emit(get_settings())
    if not bool(_settings.get("tutorial_seen", false)):
        show_tutorial()
    else:
        _root.visible = false


func _input(event: InputEvent) -> void:
    if event is InputEventKey:
        var key := event as InputEventKey
        if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and not _tutorial_open:
            toggle_pause()
            get_viewport().set_input_as_handled()


func _build_ui() -> void:
    _root = Control.new()
    _root.name = "SystemMenu"
    _root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(_root)

    var dim := ColorRect.new()
    dim.color = Color(0.015, 0.025, 0.04, 0.82)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _root.add_child(dim)

    _card = PanelContainer.new()
    _card.name = "SystemMenuCard"
    _card.set_anchors_preset(Control.PRESET_CENTER)
    _card.position = Vector2(-280.0, -310.0)
    _card.custom_minimum_size = Vector2(560.0, 620.0)
    var style := StyleBoxFlat.new()
    style.bg_color = Color("#101C2B")
    style.border_color = Color("#45657A")
    style.set_border_width_all(1)
    style.set_corner_radius_all(20)
    style.content_margin_left = 26
    style.content_margin_right = 26
    style.content_margin_top = 22
    style.content_margin_bottom = 22
    _card.add_theme_stylebox_override("panel", style)
    _root.add_child(_card)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 12)
    _card.add_child(column)

    _title = Label.new()
    _title.text = "CHEMISTRY WING  /  FIELD BRIEF"
    _title.add_theme_font_size_override("font_size", 23)
    _title.add_theme_color_override("font_color", Color("#E8F2F3"))
    column.add_child(_title)

    _description = Label.new()
    _description.text = "A powered research wing has gone dark. Recover the evidence, not just the electricity."
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _description.add_theme_font_size_override("font_size", 14)
    _description.add_theme_color_override("font_color", Color("#AFC5CD"))
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    column.add_child(_description)

    var tutorial := Label.new()
    tutorial.text = "01  PREDICT    Choose RISE, FALL or SAME on the physical prediction pad.\n\n02  EXPERIMENT    Change the temperature controls and press RUN. Grab the preparation beaker with F; hold N while moving the mouse to tilt and pour. Press Q to waft the sample safely.\n\n03  EXPLAIN    Complete the three evidence questions and the 1700 K unseen transfer case. 1700 K is outside the fitted range: do not treat it as a validated result.\n\n04  RESTORE    Complete the field check to restore the relay. Export the teacher report from the pause menu."
    tutorial.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tutorial.add_theme_font_size_override("font_size", 13)
    tutorial.add_theme_color_override("font_color", Color("#D6E0DF"))
    column.add_child(tutorial)

    var desktop := Label.new()
    desktop.text = "DESKTOP  WASD move  ·  Mouse look  ·  E interact  ·  F grab / release  ·  N + mouse tilt  ·  Q waft  ·  R run  ·  ESC menu"
    desktop.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    desktop.add_theme_font_size_override("font_size", 11)
    desktop.add_theme_color_override("font_color", Color("#8FA9B2"))
    column.add_child(desktop)

    var divider := HSeparator.new()
    column.add_child(divider)

    var section := Label.new()
    section.text = "ACCESSIBILITY & SOUND"
    section.add_theme_font_size_override("font_size", 12)
    section.add_theme_color_override("font_color", Color("#7ED6C0"))
    column.add_child(section)

    _captions_check = CheckButton.new()
    _captions_check.text = "Captions and safety cues"
    _captions_check.toggled.connect(func(value: bool) -> void: _set_setting("captions", value))
    column.add_child(_captions_check)

    _seated_check = CheckButton.new()
    _seated_check.text = "Seated / lower camera mode"
    _seated_check.toggled.connect(func(value: bool) -> void: _set_setting("seated_mode", value))
    column.add_child(_seated_check)

    _smoothing_check = CheckButton.new()
    _smoothing_check.text = "Virtual hand-motion lag cue (visual only)"
    _smoothing_check.toggled.connect(func(value: bool) -> void: _set_setting("hand_smoothing", value))
    column.add_child(_smoothing_check)

    for setting in ["music", "sfx", "ambience"]:
        var row := HBoxContainer.new()
        var name_label := Label.new()
        name_label.text = setting.capitalize()
        name_label.custom_minimum_size.x = 94
        row.add_child(name_label)
        var slider := HSlider.new()
        slider.min_value = 0.0
        slider.max_value = 1.0
        slider.step = 0.05
        slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        slider.value_changed.connect(func(value: float) -> void: _set_setting(setting, value))
        row.add_child(slider)
        _sliders[setting] = slider
        column.add_child(row)

    _begin_button = Button.new()
    _begin_button.text = "BEGIN EXPERIMENT"
    _begin_button.custom_minimum_size.y = 42
    _begin_button.pressed.connect(_dismiss_tutorial)
    column.add_child(_begin_button)

    var actions := HBoxContainer.new()
    var report := Button.new()
    report.text = "EXPORT TEACHER REPORT"
    report.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    report.pressed.connect(func() -> void: teacher_report_requested.emit())
    actions.add_child(report)

    var restart := Button.new()
    restart.text = "RESTART"
    restart.pressed.connect(func() -> void: restart_requested.emit())
    actions.add_child(restart)
    column.add_child(actions)


func show_tutorial() -> void:
    _tutorial_open = true
    _pause_open = false
    _title.text = "CHEMISTRY WING  /  FIELD BRIEF"
    _begin_button.text = "BEGIN EXPERIMENT"
    _root.visible = true
    control_lock_changed.emit(true)


func toggle_pause() -> void:
    if _tutorial_open:
        return
    _pause_open = not _pause_open
    _root.visible = _pause_open
    get_tree().paused = _pause_open
    if _pause_open:
        _title.text = "PAUSED  /  SYSTEM MENU"
        _begin_button.text = "RESUME"
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        get_tree().paused = false
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _dismiss_tutorial() -> void:
    if _tutorial_open:
        _tutorial_open = false
        _settings["tutorial_seen"] = true
        _save_settings()
        control_lock_changed.emit(false)
    elif _pause_open:
        _pause_open = false
        get_tree().paused = false
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _root.visible = false


func _set_setting(key: String, value: Variant) -> void:
    _settings[key] = value
    _save_settings()
    settings_changed.emit(get_settings())


func get_settings() -> Dictionary:
    return _settings.duplicate(true)


func show_notice(message: String) -> void:
    if is_instance_valid(_description):
        _description.text = message
        _description.modulate = Color("#8FE0C3")


func _apply_values_to_controls() -> void:
    _captions_check.set_pressed_no_signal(bool(_settings.get("captions", true)))
    _seated_check.set_pressed_no_signal(bool(_settings.get("seated_mode", false)))
    _smoothing_check.set_pressed_no_signal(bool(_settings.get("hand_smoothing", true)))
    for setting in _sliders:
        var slider := _sliders[setting] as HSlider
        slider.set_value_no_signal(float(_settings.get(setting, 0.5)))


func _load_settings() -> void:
    var config := ConfigFile.new()
    if config.load(SETTINGS_PATH) != OK:
        return
    for key in _settings:
        _settings[key] = config.get_value("settings", key, _settings[key])


func _save_settings() -> void:
    var config := ConfigFile.new()
    for key in _settings:
        config.set_value("settings", key, _settings[key])
    var error := config.save(SETTINGS_PATH)
    if error != OK:
        push_warning("RIGOR XR could not save user settings: " + error_string(error))
