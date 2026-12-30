extends Node
class_name RigorSenseManager

## Sensory substitute layer for the Chemistry Wing.
## Vapour is a visual cue; haptics are optional controller feedback.
## No real smell, heat or mechanical resistance is generated.

signal odour_revealed(sample_name: String, odour: Dictionary)
signal safety_warning(sample_name: String)
signal heat_haptics(intensity: float)
signal stopcock_haptics(clicks: int)
signal sample_focused(sample_name: String)
signal sample_unfocused

const CAPTION_DURATION := 4.0
const SNIFF_DISTANCE := 0.75
const HEAT_DISTANCE := 1.6
const STOPCOCK_CLICK_INTERVAL := 0.18

var _samples: Dictionary = {}
var _focused_sample: Node
var _vapour_effects: Dictionary = {}
var _caption_layer: CanvasLayer
var _caption_label: Label
var _caption_timer: Timer
var _captions_enabled := true
var _last_heat_haptic_time := 0.0
var _last_stopcock_click_time := 0.0
var _stopcock_turning := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    if GameSignals:
        GameSignals.sense_cue_requested.connect(_on_sense_cue_requested)
        GameSignals.haptic_cue_requested.connect(_on_haptic_cue_requested)
        GameSignals.caption_requested.connect(_on_caption_requested)
    heat_haptics.connect(_on_heat_haptics)


func _process(delta: float) -> void:
    if get_tree().paused:
        return
    var players := get_tree().get_nodes_in_group("rigor_player")
    if not players.is_empty() and is_instance_valid(players[0]) and players[0] is Node3D:
        update_heat_haptics((players[0] as Node3D).global_position, delta)


func set_captions_enabled(enabled: bool) -> void:
    _captions_enabled = enabled
    if not enabled:
        hide_caption()


func get_captions_enabled() -> bool:
    return _captions_enabled


func _on_heat_haptics(intensity: float) -> void:
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_heat_haptic_time < 0.28:
        return
    _last_heat_haptic_time = now
    if GameSignals:
        GameSignals.haptic_cue_requested.emit(&"right_hand", clampf(intensity, 0.0, 1.0), 0.08, 72.0)


func _on_sense_cue_requested(cue_id: StringName, payload: Dictionary) -> void:
    var sample: Variant = payload.get("sample", _focused_sample)
    match cue_id:
        &"waft":
            if sample is Node:
                trigger_waft(sample as Node)
        &"sniff":
            if sample is Node:
                trigger_sniff(sample as Node)
        &"stopcock_turn":
            interact_stopcock(sample as Node if sample is Node else null, float(payload.get("delta", 0.0)))
        _:
            push_warning("SenseManager received an unknown cue: " + str(cue_id))
    if GameSignals:
        GameSignals.sense_cue_completed.emit(cue_id, payload)


func _on_haptic_cue_requested(hand: StringName, amplitude: float, duration_s: float, frequency_hz: float) -> void:
    var strength := clampf(amplitude, 0.0, 1.0)
    if strength <= 0.0:
        return
    var controllers := get_tree().get_nodes_in_group("rigor_xr_controller_" + str(hand))
    for controller in controllers:
        if controller is XRController3D:
            (controller as XRController3D).trigger_haptic_pulse("haptic", frequency_hz, strength, duration_s, 0.0)
    if controllers.is_empty():
        var joypads := Input.get_connected_joypads()
        if not joypads.is_empty():
            Input.start_joy_vibration(joypads[0], strength * 0.5, strength, duration_s)


func _on_caption_requested(_caption_id: StringName, caption_text: String, _priority: StringName) -> void:
    if _captions_enabled:
        show_caption(caption_text)


func register_sample(node: Node, odour: Dictionary) -> void:
    if node == null or not node.is_inside_tree():
        return
    _samples[node] = odour.duplicate(true)
    node.add_to_group("rigor_sense_sample")
    node.set_meta("rigor_sense_registered", true)


func is_sample_registered(node: Node) -> bool:
    return _samples.has(node)


func unregister_sample(node: Node) -> void:
    if not _samples.has(node):
        return
    stop_vapour(node)
    _samples.erase(node)
    if _focused_sample == node:
        _focused_sample = null
        sample_unfocused.emit()


func set_focus(node: Node) -> void:
    if _focused_sample == node:
        return
    if _focused_sample != null:
        sample_unfocused.emit()
    _focused_sample = node
    if node != null and _samples.has(node):
        sample_focused.emit(str(node.name))


func get_focus() -> Node:
    return _focused_sample


func trigger_waft(sample: Node = null) -> void:
    var target: Node = sample if sample != null else _focused_sample
    if target == null or not _samples.has(target):
        return
    var target_3d := target as Node3D
    if target_3d == null:
        return
    var odour: Dictionary = _samples[target]
    var caption := str(odour.get("caption", "Simulated vapour cue only. Waft from a distance; never sniff an unknown vapour directly."))
    if GameSignals:
        GameSignals.technique_observed.emit(&"wafting", &"safe", {"sample": str(target.name)})
        GameSignals.caption_requested.emit(&"wafting", caption, &"important")
        GameSignals.audio_cue_requested.emit(&"glass_pickup", {"position": target_3d.global_position, "volume_scale": 0.3})
    start_vapour(target, odour)
    show_caption(caption, 5.0)
    odour_revealed.emit(str(target.name), odour)


func trigger_sniff(sample: Node = null) -> void:
    var target: Node = sample if sample != null else _focused_sample
    if target == null or not _samples.has(target):
        return
    var target_3d := target as Node3D
    if target_3d == null:
        return
    var odour: Dictionary = _samples[target]
    var players := get_tree().get_nodes_in_group("rigor_player")
    var player_position := Vector3.ZERO
    if not players.is_empty() and players[0] is Node3D:
        player_position = (players[0] as Node3D).global_position
    var distance := target_3d.global_position.distance_to(player_position)
    var direct := distance <= SNIFF_DISTANCE
    if bool(odour.get("dangerous_to_sniff", true)) and direct:
        var warning := "SAFETY  /  Do not sniff this training sample directly. Use the waft gesture instead."
        show_caption(warning, 5.0)
        if GameSignals:
            GameSignals.caption_requested.emit(&"sniff_safety", warning, &"important")
            GameSignals.audio_cue_requested.emit(&"error", {"position": target_3d.global_position, "volume_scale": 0.5})
        safety_warning.emit(str(target.name))
        return
    show_caption("No chemical odour is simulated. Practise the wafting technique instead.", 4.0)


func update_heat_haptics(player_position: Vector3, _delta: float) -> void:
    var max_intensity := 0.0
    for sample_node in _samples.keys():
        if not is_instance_valid(sample_node):
            continue
        var sample_3d := sample_node as Node3D
        if sample_3d == null:
            continue
        var odour: Dictionary = _samples[sample_node]
        var cue_strength := float(odour.get("heat_level", 0.0))
        if cue_strength <= 0.0:
            continue
        var distance := player_position.distance_to(sample_3d.global_position)
        if distance < HEAT_DISTANCE:
            var intensity := cue_strength * clampf(1.0 - distance / HEAT_DISTANCE, 0.0, 1.0)
            max_intensity = maxf(max_intensity, intensity)
    if max_intensity > 0.0:
        heat_haptics.emit(max_intensity)


func interact_stopcock(sample: Node, _delta: float) -> void:
    if sample == null:
        return
    var now := Time.get_ticks_msec() / 1000.0
    if not _stopcock_turning or now - _last_stopcock_click_time >= STOPCOCK_CLICK_INTERVAL:
        _stopcock_turning = true
        _last_stopcock_click_time = now
        stopcock_haptics.emit(1)
        if GameSignals:
            GameSignals.haptic_cue_requested.emit(&"right_hand", 0.2, 0.04, 48.0)


func stop_stopcock_turn() -> void:
    _stopcock_turning = false


func show_caption(caption_text: String, duration: float = -1.0) -> void:
    if not _captions_enabled:
        return
    if _caption_label == null:
        _build_caption_ui()
    _caption_label.text = caption_text
    _caption_label.visible = true
    _caption_timer.start(duration if duration > 0.0 else CAPTION_DURATION)


func hide_caption() -> void:
    if is_instance_valid(_caption_label):
        _caption_label.visible = false
    if is_instance_valid(_caption_timer):
        _caption_timer.stop()


func _build_caption_ui() -> void:
    _caption_layer = CanvasLayer.new()
    _caption_layer.name = "SenseCaptionLayer"
    _caption_layer.layer = 50
    add_child(_caption_layer)

    var root := Control.new()
    root.name = "CaptionRoot"
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _caption_layer.add_child(root)

    var background := PanelContainer.new()
    background.name = "CaptionPanel"
    background.anchor_left = 0.25
    background.anchor_right = 0.75
    background.anchor_top = 0.925
    background.anchor_bottom = 0.985
    background.offset_left = 0.0
    background.offset_right = 0.0
    background.offset_top = 0.0
    background.offset_bottom = 0.0
    var caption_style := StyleBoxFlat.new()
    caption_style.bg_color = Color(0.025, 0.045, 0.065, 0.64)
    caption_style.border_color = Color(0.35, 0.72, 0.74, 0.48)
    caption_style.set_border_width_all(1)
    caption_style.set_corner_radius_all(8)
    caption_style.content_margin_left = 10
    caption_style.content_margin_right = 10
    caption_style.content_margin_top = 4
    caption_style.content_margin_bottom = 4
    background.add_theme_stylebox_override("panel", caption_style)
    root.add_child(background)

    _caption_label = Label.new()
    _caption_label.name = "SenseCaption"
    _caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _caption_label.add_theme_font_size_override("font_size", 13)
    _caption_label.add_theme_color_override("font_color", Color.WHITE)
    _caption_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.add_child(_caption_label)

    _caption_timer = Timer.new()
    _caption_timer.name = "CaptionTimer"
    _caption_timer.one_shot = true
    _caption_timer.timeout.connect(hide_caption)
    add_child(_caption_timer)


func start_vapour(sample: Node, odour: Dictionary) -> void:
    if sample == null or _vapour_effects.has(sample):
        return
    var colour: Color = odour.get("vapour_color", Color(0.5, 0.4, 0.8, 0.45))
    var particles := GPUParticles3D.new()
    particles.name = "SimulatedVapourCue"
    particles.amount = 18
    particles.lifetime = 1.8
    particles.emitting = true
    particles.position = Vector3(0.0, 0.18, 0.0)

    var process_material := ParticleProcessMaterial.new()
    process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
    process_material.emission_sphere_radius = 0.12
    process_material.direction = Vector3.UP
    process_material.spread = 22.0
    process_material.initial_velocity_min = 0.025
    process_material.initial_velocity_max = 0.10
    process_material.gravity = Vector3(0.0, 0.03, 0.0)
    process_material.scale_min = 0.35
    process_material.scale_max = 0.65
    process_material.color = colour
    particles.process_material = process_material

    var sphere := SphereMesh.new()
    sphere.radius = 0.018
    sphere.height = 0.036
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = colour
    material.emission_enabled = true
    material.emission = colour
    material.emission_energy_multiplier = 0.25
    sphere.material = material
    particles.draw_pass_1 = sphere
    sample.add_child(particles)
    _vapour_effects[sample] = particles
    get_tree().create_timer(3.0).timeout.connect(func() -> void: stop_vapour(sample))


func stop_vapour(sample: Node) -> void:
    if _vapour_effects.has(sample):
        var particles: GPUParticles3D = _vapour_effects[sample]
        _vapour_effects.erase(sample)
        if is_instance_valid(particles):
            particles.emitting = false
            particles.queue_free()


func close_odour_card(_sample: Node) -> void:
    # There is intentionally no smell/odour card: captions and vapour visuals
    # communicate a simulated cue without implying real olfaction.
    pass


