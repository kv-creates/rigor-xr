extends Control
class_name RigorTitrationHUD
## Read-only instrument/status overlay. All mission input remains in the 3D world.


class CircularCrosshair extends Control:
    var _hovered := false
    var _hover_blend := 0.0

    func _init() -> void:
        name = "DesktopCrosshair"
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    func set_hovered(active: bool) -> void:
        _hovered = active

    func _process(delta: float) -> void:
        var target := 1.0 if _hovered else 0.0
        if not is_equal_approx(_hover_blend, target):
            _hover_blend = move_toward(_hover_blend, target, delta * 9.0)
            queue_redraw()

    func _draw() -> void:
        var center := size * 0.5
        var radius := lerpf(6.5, 9.5, _hover_blend)
        var inner_color := Color(0.97, 0.99, 1.0, 0.92).lerp(Color(0.55, 0.95, 0.87, 0.98), _hover_blend)
        var outline_color := Color(0.03, 0.05, 0.08, 0.62)
        var ring_width := lerpf(1.6, 2.1, _hover_blend)
        # Subtle dark outer/inner halo keeps the ring legible over bright and dark surfaces.
        draw_arc(center, radius, 0.0, TAU, 36, outline_color, ring_width + 2.0, true)
        draw_arc(center, radius, 0.0, TAU, 36, inner_color, ring_width, true)


class GogglesWornOverlay extends Control:
    func _init() -> void:
        name = "GogglesWornOverlay"
        mouse_filter = Control.MOUSE_FILTER_IGNORE
        set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        visible = false

    func _draw() -> void:
        var w := size.x
        var h := size.y
        var pad := 10.0
        var rect := Rect2(pad, pad, w - pad * 2.0, h - pad * 2.0)
        # Keep the view crisp and clear: only a faint edge frame indicates worn goggles.
        var tint := Color(0.70, 0.90, 0.96, 0.035)
        draw_rect(Rect2(0.0, 0.0, w, 18.0), tint, true)
        draw_rect(Rect2(0.0, h - 18.0, w, 18.0), tint, true)
        draw_rect(Rect2(0.0, 0.0, 18.0, h), tint, true)
        draw_rect(Rect2(w - 18.0, 0.0, 18.0, h), tint, true)
        draw_rect(rect, Color(0.68, 0.88, 0.96, 0.22), false, 2.0)


var _title: Label
var _objective: Label
var _prompt: Label
var _chemistry: Label
var _controls_hint: Label
var _notice: Label
var _notice_panel: PanelContainer
var _notice_time := 0.0
var _crosshair: CircularCrosshair
var _goggles_overlay: GogglesWornOverlay
var _tutorial_panel: PanelContainer
var _tutorial_step: Label
var _tutorial_progress: ProgressBar
var _tutorial_heading: Label
var _tutorial_body: Label
var _tutorial_tip: Label


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE

    var panel := PanelContainer.new()
    panel.name = "InstrumentReadout"
    panel.anchor_left = 0.02
    panel.anchor_top = 0.035
    panel.anchor_right = 0.31
    panel.anchor_bottom = 0.185
    panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.035, 0.075, 0.105, 0.42)
    style.border_color = Color(0.20, 0.70, 0.72, 0.40)
    style.set_border_width_all(1)
    style.set_corner_radius_all(10)
    style.content_margin_left = 11
    style.content_margin_right = 11
    style.content_margin_top = 6
    style.content_margin_bottom = 6
    panel.add_theme_stylebox_override("panel", style)
    add_child(panel)

    var column := VBoxContainer.new()
    column.add_theme_constant_override("separation", 4)
    panel.add_child(column)

    _title = Label.new()
    _title.text = "RIGOR  /  THE MYSTERY BOTTLE"
    _title.add_theme_font_size_override("font_size", 12)
    _title.add_theme_color_override("font_color", Color("#B9F2E9"))
    column.add_child(_title)

    _objective = Label.new()
    _objective.text = "Recover the unknown HCl concentration."
    _objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _objective.add_theme_font_size_override("font_size", 10)
    _objective.add_theme_color_override("font_color", Color("#E4EEF2"))
    column.add_child(_objective)

    _chemistry = Label.new()
    _chemistry.text = "pH  —    |    TITRANT  0.100 mol/L NaOH"
    _chemistry.add_theme_font_size_override("font_size", 10)
    _chemistry.add_theme_color_override("font_color", Color("#9BC7D1"))
    column.add_child(_chemistry)

    _controls_hint = Label.new()
    _controls_hint.name = "ControlsLegend"
    _controls_hint.text = "MOVE  WASD  ·  LOOK  MOUSE  ·  E  USE\nF  PICK UP / DROP  ·  RMB  CURSOR  ·  ESC  PAUSE"
    _controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _controls_hint.add_theme_font_size_override("font_size", 9)
    _controls_hint.add_theme_color_override("font_color", Color("#9AB4BF"))
    column.add_child(_controls_hint)

    _prompt = Label.new()
    _prompt.name = "InteractionPrompt"
    _prompt.text = "FOLLOW THE GREEN NEXT STEP MARKER"
    _prompt.anchor_left = 0.15
    _prompt.anchor_top = 0.905
    _prompt.anchor_right = 0.85
    _prompt.anchor_bottom = 0.985
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _prompt.add_theme_font_size_override("font_size", 13)
    _prompt.add_theme_color_override("font_color", Color("#F2F7FA"))
    _prompt.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
    _prompt.add_theme_constant_override("shadow_offset_x", 0)
    _prompt.add_theme_constant_override("shadow_offset_y", 1)
    add_child(_prompt)

    _notice_panel = PanelContainer.new()
    _notice_panel.name = "NoticePanel"
    _notice_panel.anchor_left = 0.26
    _notice_panel.anchor_right = 0.74
    _notice_panel.anchor_top = 0.77
    _notice_panel.anchor_bottom = 0.77
    _notice_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
    _notice_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _notice_panel.visible = false
    var notice_style := StyleBoxFlat.new()
    notice_style.bg_color = Color(0.04, 0.075, 0.115, 0.82)
    notice_style.border_color = Color(0.68, 0.86, 0.92, 0.38)
    notice_style.set_border_width_all(1)
    notice_style.set_corner_radius_all(8)
    notice_style.content_margin_left = 16
    notice_style.content_margin_right = 16
    notice_style.content_margin_top = 8
    notice_style.content_margin_bottom = 8
    _notice_panel.add_theme_stylebox_override("panel", notice_style)
    add_child(_notice_panel)

    _notice = Label.new()
    _notice.name = "NoticeLabel"
    _notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _notice.add_theme_font_size_override("font_size", 15)
    _notice.add_theme_color_override("font_color", Color("#F5F9FC"))
    _notice_panel.add_child(_notice)

    _crosshair = CircularCrosshair.new()
    add_child(_crosshair)

    _goggles_overlay = GogglesWornOverlay.new()
    add_child(_goggles_overlay)

    _tutorial_panel = PanelContainer.new()
    _tutorial_panel.name = "FieldGuideCard"
    _tutorial_panel.anchor_left = 0.665
    _tutorial_panel.anchor_top = 0.035
    _tutorial_panel.anchor_right = 0.985
    _tutorial_panel.anchor_bottom = 0.245
    _tutorial_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var guide_style := StyleBoxFlat.new()
    guide_style.bg_color = Color(0.025, 0.055, 0.078, 0.88)
    guide_style.border_color = Color(0.28, 0.86, 0.77, 0.72)
    guide_style.set_border_width_all(1)
    guide_style.border_width_left = 3
    guide_style.set_corner_radius_all(12)
    guide_style.content_margin_left = 14
    guide_style.content_margin_right = 14
    guide_style.content_margin_top = 10
    guide_style.content_margin_bottom = 10
    _tutorial_panel.add_theme_stylebox_override("panel", guide_style)
    add_child(_tutorial_panel)

    var guide_column := VBoxContainer.new()
    guide_column.add_theme_constant_override("separation", 5)
    _tutorial_panel.add_child(guide_column)

    var guide_header := HBoxContainer.new()
    guide_header.add_theme_constant_override("separation", 8)
    guide_column.add_child(guide_header)

    _tutorial_step = Label.new()
    _tutorial_step.text = "FIELD GUIDE  /  STEP 01"
    _tutorial_step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _tutorial_step.add_theme_font_size_override("font_size", 10)
    _tutorial_step.add_theme_color_override("font_color", Color("#83DCCB"))
    guide_header.add_child(_tutorial_step)

    _tutorial_progress = ProgressBar.new()
    _tutorial_progress.custom_minimum_size = Vector2(92, 7)
    _tutorial_progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _tutorial_progress.min_value = 0.0
    _tutorial_progress.max_value = 100.0
    _tutorial_progress.show_percentage = false
    var progress_bg := StyleBoxFlat.new()
    progress_bg.bg_color = Color(0.16, 0.23, 0.28, 0.95)
    progress_bg.set_corner_radius_all(4)
    var progress_fill := StyleBoxFlat.new()
    progress_fill.bg_color = Color("#55D7BE")
    progress_fill.set_corner_radius_all(4)
    _tutorial_progress.add_theme_stylebox_override("background", progress_bg)
    _tutorial_progress.add_theme_stylebox_override("fill", progress_fill)
    guide_header.add_child(_tutorial_progress)

    _tutorial_heading = Label.new()
    _tutorial_heading.text = "Start with eye protection"
    _tutorial_heading.add_theme_font_size_override("font_size", 17)
    _tutorial_heading.add_theme_color_override("font_color", Color("#F3F8FA"))
    guide_column.add_child(_tutorial_heading)

    _tutorial_body = Label.new()
    _tutorial_body.text = "Look for the highlighted goggles on the preparation bench, then use them."
    _tutorial_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _tutorial_body.add_theme_font_size_override("font_size", 12)
    _tutorial_body.add_theme_color_override("font_color", Color("#D3E3E8"))
    guide_column.add_child(_tutorial_body)

    _tutorial_tip = Label.new()
    _tutorial_tip.text = "Windows: E / click     ·     OpenXR: controller trigger"
    _tutorial_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _tutorial_tip.add_theme_font_size_override("font_size", 10)
    _tutorial_tip.add_theme_color_override("font_color", Color("#8BA9B5"))
    guide_column.add_child(_tutorial_tip)


func set_experience_mode(xr_enabled: bool) -> void:
    if not is_instance_valid(_controls_hint):
        return
    if xr_enabled:
        _controls_hint.text = "LOOK  HEAD TRACKING  ·  AIM  CONTROLLER\nTRIGGER  USE  ·  GRIP  PICK UP / DROP  ·  MENU  PAUSE"
    else:
        _controls_hint.text = "MOVE  WASD  ·  LOOK  MOUSE  ·  E  USE\nF  PICK UP / DROP  ·  RMB  CURSOR  ·  ESC  PAUSE"


func set_station_context(title_text: String, objective_text: String, show_chemistry: bool) -> void:
    if is_instance_valid(_title):
        _title.text = title_text
    if is_instance_valid(_objective):
        _objective.text = objective_text
    if is_instance_valid(_chemistry):
        _chemistry.visible = show_chemistry


func set_objective(message: String) -> void:
    if is_instance_valid(_objective):
        _objective.text = message


func set_prompt(message: String) -> void:
    if is_instance_valid(_prompt):
        _prompt.text = message


func set_interactable_hovered(hovered: bool) -> void:
    if is_instance_valid(_crosshair):
        _crosshair.set_hovered(hovered)


func set_crosshair_visible(is_visible: bool) -> void:
    if is_instance_valid(_crosshair):
        _crosshair.visible = is_visible



func set_tutorial_card(title: String, instruction: String, tip: String = "", progress: float = 0.0, step_label: String = "FIELD GUIDE") -> void:
    if not is_instance_valid(_tutorial_panel):
        return
    _tutorial_step.text = step_label
    _tutorial_heading.text = title
    _tutorial_body.text = instruction
    _tutorial_tip.text = tip
    _tutorial_progress.value = clampf(progress * 100.0, 0.0, 100.0)
    _tutorial_panel.visible = not title.is_empty() and not instruction.is_empty()


func set_goggles_worn(worn: bool) -> void:
    if is_instance_valid(_goggles_overlay):
        _goggles_overlay.visible = worn
        _goggles_overlay.queue_redraw()


func set_chemistry(ph: float, pink: bool, delivered_ml: float, trial_index: int) -> void:
    if not is_instance_valid(_chemistry):
        return
    var indicator_text := "PINK" if pink else "COLOURLESS"
    var colour := Color("#F4A5D1") if pink else Color("#9BC7D1")
    _chemistry.text = "pH  %.2f   /   %s    ·    DELIVERED  %.2f mL    ·    TRIAL %d" % [ph, indicator_text, delivered_ml, trial_index]
    _chemistry.add_theme_color_override("font_color", colour)


func show_notice(message: String) -> void:
    if not is_instance_valid(_notice) or not is_instance_valid(_notice_panel):
        return
    _notice.text = message
    _notice_time = 4.0
    _notice_panel.visible = not message.is_empty()


func _process(delta: float) -> void:
    if _notice_time > 0.0:
        _notice_time = maxf(0.0, _notice_time - delta)
        if is_instance_valid(_notice_panel):
            _notice_panel.visible = _notice_time > 0.0 and not _notice.text.is_empty()
