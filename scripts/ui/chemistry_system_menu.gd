extends CanvasLayer
class_name RigorChemistrySystemMenu
## Comfort and pause controls only. Mission actions are performed on laboratory objects.

signal settings_changed(settings: Dictionary)

const SETTINGS_PATH := "user://settings.cfg"

var _settings := {
    "captions": true,
    "seated_mode": false,
    "hand_smoothing": true,
    "music": 0.65,
    "sfx": 0.8,
    "ambience": 0.45,
    }
var _root: Control
var _card: PanelContainer
var _title: Label
var _description: Label
var _resume_button: Button
var _pause_open := false
var _captions_check: CheckButton
var _seated_check: CheckButton
var _smoothing_check: CheckButton


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 80
    _load_settings()
    _build_ui()
    _apply_values_to_controls()
    settings_changed.emit(get_settings())
    _root.visible = false


func _input(event: InputEvent) -> void:
    if event is InputEventKey:
        var key := event as InputEventKey
        if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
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
    _card.position = Vector2(-255.0, -235.0)
    _card.custom_minimum_size = Vector2(510.0, 470.0)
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
    _title.text = "RIGOR  /  THE MYSTERY BOTTLE"
    _title.add_theme_font_size_override("font_size", 22)
    _title.add_theme_color_override("font_color", Color("#E8F2F3"))
    column.add_child(_title)

    _description = Label.new()
    _description.text = "Determine the unknown HCl concentration with standard 0.100 mol/L NaOH. The lab mission is performed entirely with physical objects in the room."
    _description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _description.add_theme_font_size_override("font_size", 14)
    _description.add_theme_color_override("font_color", Color("#AFC5CD"))
    column.add_child(_description)

    var controls := Label.new()
    controls.text = "DESKTOP  WASD move  ·  Mouse look  ·  E interact  ·  F grab / release  ·  N + mouse rotate held object  ·  ESC pause"
    controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    controls.add_theme_font_size_override("font_size", 12)
    controls.add_theme_color_override("font_color", Color("#8FA9B2"))
    column.add_child(controls)

    var divider := HSeparator.new()
    column.add_child(divider)

    var section := Label.new()
    section.text = "ACCESSIBILITY & SENSORY CUES"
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

    _resume_button = Button.new()
    _resume_button.text = "RESUME"
    _resume_button.custom_minimum_size.y = 42
    _resume_button.pressed.connect(_dismiss_overlay)
    column.add_child(_resume_button)


func toggle_pause() -> void:
    _pause_open = not _pause_open
    _root.visible = _pause_open
    get_tree().paused = _pause_open
    if _pause_open:
        _title.text = "PAUSED  /  ACCESSIBILITY"
        _resume_button.text = "RESUME"
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    else:
        get_tree().paused = false
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _dismiss_overlay() -> void:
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
