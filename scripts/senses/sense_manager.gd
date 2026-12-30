extends Node
class_name RigorSenseManager

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — Nemotron Sense Layer
#
# Chemical-safe sample handling:
#   * Wafting gesture  -> reveals an odour card and visible vapour (safe)
#   * Direct sniffing  -> safety warning (never inhale unknown vapours directly)
#   * Heat haptics     -> controller rumble near hot surfaces
#   * Stopcock haptics -> notchy click when turning a stopcock valve
#   * Captions for every cue
#
# Desktop keyboard fallback: the player controller maps W -> waft, S -> sniff
# the focused sample (see docs/handoff/nemotron.md).
#
# Integration (per AGENTS.md shared signal bus):
#   * consumes GameSignals.sense_cue_requested(cue_id, payload)
#   * consumes GameSignals.haptic_cue_requested(hand, amplitude, duration_s, frequency_hz)
#   * consumes GameSignals.caption_requested(caption_id, text, priority)
#   * emits   GameSignals.sense_cue_completed(cue_id, payload)
#
# GameSignals and AudioManager are project autoloads. Register this node as an
# autoload by GPT (see docs/handoff/nemotron.md) or instance it beneath
# /root/RIGORChemistryGame/SenseLayer.
# ---------------------------------------------------------------------------

signal odour_revealed(sample_name: String, odour: Dictionary)
signal safety_warning(sample_name: String)
signal heat_haptics(intensity: float)       # 0..1
signal stopcock_haptics(clicks: int)        # notchy clicks
signal sample_focused(sample_name: String)
signal sample_unfocused()

const CAPTION_DURATION := 4.0
const SNIFF_DISTANCE := 0.75   # meters: "direct sniff" threshold
const HEAT_DISTANCE := 1.6     # meters: heat haptics begin
const STOPCOCK_CLICK_INTERVAL := 0.18

# Registered scent samples: Node -> Dictionary
var _samples: Dictionary = {}
var _focused_sample: Node = null
var _vapour_effects: Dictionary = {}
var _odour_cards: Dictionary = {}
# Caption UI
var _caption_layer: CanvasLayer
var _caption_label: Label
var _caption_timer: Timer
# Stopcock turning state
var _stopcock_turning := false
var _stopcock_last_click_time := 0.0
var _captions_enabled := true
var _last_heat_haptic_time := 0.0

func _ready() -> void:
    if GameSignals:
        GameSignals.sense_cue_requested.connect(_on_sense_cue_requested)
        GameSignals.haptic_cue_requested.connect(_on_haptic_cue_requested)
        GameSignals.caption_requested.connect(_on_caption_requested)
    heat_haptics.connect(_on_heat_haptics)

func _process(delta: float) -> void:
    if get_tree().paused:
        return
    var players := get_tree().get_nodes_in_group("rigor_player")
    if not players.is_empty() and is_instance_valid(players[0]):
        update_heat_haptics((players[0] as Node3D).global_position, delta)

func set_captions_enabled(enabled: bool) -> void:
    _captions_enabled = enabled
    if not enabled:
        hide_caption()

func get_captions_enabled() -> bool:
    return _captions_enabled

func _on_heat_haptics(intensity: float) -> void:
    var now := Time.get_ticks_msec() / 1000.0
    if now - _last_heat_haptic_time < 0.28 or not GameSignals:
        return
    _last_heat_haptic_time = now
    GameSignals.haptic_cue_requested.emit(&"right_hand", clampf(intensity, 0.0, 1.0), 0.08, 72.0)

# ---------------------------------------------------------------------------
# Shared signal bus handlers (AGENTS.md)
# ---------------------------------------------------------------------------

func _on_sense_cue_requested(cue_id: StringName, payload: Dictionary) -> void:
    var key := str(cue_id)
    var sample: Variant = payload.get("sample", null)
    if sample == null and _focused_sample != null:
        sample = _focused_sample
    match key:
        "waft":
            if sample is Node:
                trigger_waft(sample as Node)
            if GameSignals:
                GameSignals.sense_cue_completed.emit("waft", payload)
        "sniff":
            if sample is Node:
                trigger_sniff(sample as Node)
            if GameSignals:
                GameSignals.sense_cue_completed.emit("sniff", payload)
        "stopcock_turn":
            if sample is Node and bool(payload.get("has_stopcock", false)):
                var delta := float(payload.get("delta", 0.0))
                interact_stopcock(sample as Node, delta)
            if GameSignals:
                GameSignals.sense_cue_completed.emit("stopcock_turn", payload)
        _:
            push_warning("RigorSenseManager: unknown sense cue ", key)

func _on_haptic_cue_requested(hand: StringName, amplitude: float, duration_s: float, frequency_hz: float) -> void:
    # Controller vibration is a substitute cue, not actual heat or force.
    var strength := clampf(amplitude, 0.0, 1.0)
    if strength <= 0.0:
        return
    var controllers := get_tree().get_nodes_in_group("rigor_xr_controller_" + str(hand))
    for controller in controllers:
        if controller is XRController3D:
            (controller as XRController3D).trigger_haptic_pulse("haptic", frequency_hz, strength, duration_s)
    if controllers.is_empty():
        var joypads := Input.get_connected_joypads()
        if not joypads.is_empty():
            Input.start_joy_vibration(joypads[0], strength * 0.5, strength, duration_s)

func _on_caption_requested(caption_id: StringName, text: String, priority: StringName) -> void:
    if _captions_enabled:
        show_caption(str(text))

# ---------------------------------------------------------------------------
# Registration
# ---------------------------------------------------------------------------

func register_sample(node: Node, odour: Dictionary) -> void:
    if not node.is_inside_tree():
        return
    _samples[node] = odour
    node.add_to_group("rigor_sense_sample")
    node.set_meta("rigor_sense_registered", true)

func unregister_sample(node: Node) -> void:
    if _samples.has(node):
        close_odour_card(node)
        stop_vapour(node)
        _samples.erase(node)
    if _focused_sample == node:
        _focused_sample = null
        sample_unfocused.emit()

# ---------------------------------------------------------------------------
# Focus (crosshair / held object)
# ---------------------------------------------------------------------------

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

# ---------------------------------------------------------------------------
# Waft (safe) — reveals odour card + visible vapour
# ---------------------------------------------------------------------------

func trigger_waft(sample: Node = null) -> void:
    var target := sample if sample != null else _focused_sample
    if target == null or not _samples.has(target):
        return
    var odour: Dictionary = _samples[target]
    if GameSignals:
        GameSignals.technique_observed.emit(&"wafting", &"safe", {"sample": str(target.name)})
        GameSignals.caption_requested.emit(&"wafting", "Wafting cue shown. Keep the sample away from your face; never sniff an unknown vapour directly.", &"important")
    var sfx := str(odour.get("sfx_pickup", "glass_pickup"))
    var _am := get_node_or_null("/root/AudioManager") as RigorAudioManager
    if _am:
        _am.play_sfx_3d(sfx, target.global_position, 1.0, 0.6)
    close_odour_card(target)
    show_odour_card(target, odour)
    start_vapour(target, odour)
    var caption := str(odour.get("caption", "You detect ", str(odour.get("name", "an odour")), "."))
    show_caption(caption)
    odour_revealed.emit(str(target.name), odour)

# ---------------------------------------------------------------------------
# Sniff (direct) — safety warning unless the sample is explicitly safe
# ---------------------------------------------------------------------------

func trigger_sniff(sample: Node = null) -> void:
    var target := sample if sample != null else _focused_sample
    if target == null or not _samples.has(target):
        return
    var odour := _samples[target]
    var dangerous := bool(odour.get("dangerous_to_sniff", true))
    var dist := target.global_position.distance_to(Vector3.ZERO)
    var direct := dist <= SNIFF_DISTANCE
    if dangerous and direct:
        var _am := get_node_or_null("/root/AudioManager") as RigorAudioManager
        if _am:
            _am.play_sfx_3d("error", target.global_position, 0.8, 0.7)
        var warning := "SAFETY  /  Do not sniff " + str(odour.get("name", "this sample")) + " directly. Use the waft gesture instead."
        show_caption(warning, 5.0)
        safety_warning.emit(str(target.name), odour)
        return
    if not direct:
        show_caption("Too far to smell. Move closer or use the waft gesture (W).", 3.0)
        return
    trigger_waft(target)

# ---------------------------------------------------------------------------
# Heat haptics (continuous while near a hot object)
# ---------------------------------------------------------------------------

func update_heat_haptics(player_position: Vector3, delta: float) -> void:
    var max_intensity := 0.0
    for node in _samples.keys():
        if not is_instance_valid(node):
            continue
        var odour := _samples[node]
        var heat := float(odour.get("heat_level", 0.0))
        if heat <= 0.0:
            continue
        var d := player_position.distance_to(node.global_position)
        if d < HEAT_DISTANCE:
            var intensity := heat * clampf(1.0 - d / HEAT_DISTANCE, 0.0, 1.0)
            max_intensity = max(max_intensity, intensity)
    if max_intensity > 0.0:
        heat_haptics.emit(max_intensity)

# ---------------------------------------------------------------------------
# Stopcock haptics (call each frame while a stopcock is being turned)
# ---------------------------------------------------------------------------

func interact_stopcock(sample: Node, delta: float) -> void:
    if not _stopcock_turning:
        _stopcock_turning = true
        _stopcock_last_click_time = 0.0
    var now := Time.get_ticks_msec() / 1000.0
    if now - _stopcock_last_click_time >= STOPCOCK_CLICK_INTERVAL:
        _stopcock_last_click_time = now
        var _am := get_node_or_null("/root/AudioManager") as RigorAudioManager
        if _am:
            _am.play_sfx_3d("clink", sample.global_position, 1.0, 0.4)
        stopcock_haptics.emit(1)

func stop_stopcock_turn() -> void:
    _stopcock_turning = false

# ---------------------------------------------------------------------------
# Captions (every cue gets a caption)
# ---------------------------------------------------------------------------

func show_caption(text: String, duration: float = -1.0) -> void:
    if not _captions_enabled:
        return
    if _caption_label == null:
        _build_caption_ui()
    _caption_label.text = str(text)
    _caption_label.show()
    if _caption_timer != null:
        _caption_timer.stop()
    var dur := duration if duration > 0 else CAPTION_DURATION
    _caption_timer.wait_time = dur
    _caption_timer.start()

func hide_caption() -> void:
    if _caption_label != null:
        _caption_label.hide()

func _build_caption_ui() -> void:
    _caption_layer = CanvasLayer.new()
    _caption_layer.name = "SenseCaptionLayer"
    _caption_layer.layer = 50
    add_child(_caption_layer)
    var panel := ColorRect.new()
    panel.name = "CaptionBackground"
    panel.color = Color(0.0, 0.0, 0.0, 0.55)
    panel.anchors_preset = Control.PRESET_BOTTOM_CENTER
    panel.offset_left = -260
    panel.offset_right = 260
    panel.offset_top = -90
    panel.offset_bottom = -10
    panel.custom_min_size = Vector2(520, 80)
    _caption_layer.add_child(panel)
    _caption_label = Label.new()
    _caption_label.name = "SenseCaption"
    _caption_label.text = ""
    _caption_label.anchors_preset = Control.PRESET_BOTTOM_CENTER
    _caption_label.offset_left = -250
    _caption_label.offset_right = 250
    _caption_label.offset_top = -80
    _caption_label.offset_bottom = -20
    _caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _caption_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _caption_label.add_theme_font_size_override("font_size", 20)
    _caption_label.modulate = Color("#FFFFFF")
    _caption_layer.add_child(_caption_label)
    _caption_label.hide()
    _caption_timer = Timer.new()
    _caption_timer.one_shot = true
    _caption_timer.timeout.connect(func() -> void: hide_caption())
    add_child(_caption_timer)

# ---------------------------------------------------------------------------
# Odour card (revealed by waft)
# ---------------------------------------------------------------------------

func show_odour_card(sample: Node, odour: Dictionary) -> void:
    if _odour_cards.has(sample) and is_instance_valid(_odour_cards[sample]):
        return
    var card := RigorOdourCard.new()
    card.configure(str(sample.name), odour)
    var card_holder := Node3D.new()
    card_holder.name = "OdourCardHolder"
    card_holder.position = Vector3(0.0, 0.55, 0.0)
    sample.add_child(card_holder)
    card_holder.add_child(card)
    _odour_cards[sample] = card
    card.card_dismissed.connect(func() -> void: close_odour_card(sample))

func close_odour_card(sample: Node) -> void:
    if _odour_cards.has(sample) and is_instance_valid(_odour_cards[sample]):
        var card := _odour_cards[sample]
        card.queue_free()
        var holder := card.get_parent()
        if holder != null:
            holder.queue_free()
        _odour_cards.erase(sample)

# ---------------------------------------------------------------------------
# Visible vapour (waft reveals vapour)
# ---------------------------------------------------------------------------

func start_vapour(sample: Node, odour: Dictionary) -> void:
    if _vapour_effects.has(sample) and is_instance_valid(_vapour_effects[sample]):
        return
    var colour: Color = odour.get("vapour_color", Color(0.5, 0.4, 0.8, 0.45))
    var particles := GPUParticles3D.new()
    particles.name = "Vapour_" + str(sample.name)
    particles.emitting = true
    particles.one_shot = false
    particles.amount = 22
    particles.lifetime = 2.2
    particles.lifetime_randomness = 0.4
    particles.emission_shape = GPUParticles3D.EMISSION_SHAPE_SPHERE
    particles.emission_sphere_radius = 0.14
    particles.speed_scale = 0.35
    particles.process_material = _vapour_material(colour)
    particles.position = Vector3(0.0, 0.12, 0.0)
    sample.add_child(particles)
    _vapour_effects[sample] = particles
    var t := create_tween()
    t.tween_interval(3.5)
    t.tween_callback(func() -> void: stop_vapour(sample))

func stop_vapour(sample: Node) -> void:
    if _vapour_effects.has(sample) and is_instance_valid(_vapour_effects[sample]):
        var p := _vapour_effects[sample]
        p.emitting = false
        get_tree().create_timer(2.0).timeout.connect(p.queue_free)
        _vapour_effects.erase(sample)

func _vapour_material(colour: Color) -> ParticleProcessMaterial:
    var mat := ParticleProcessMaterial.new()
    mat.color = colour
    mat.scale = 0.5
    mat.scale_curve = Curve.new()
    mat.scale_curve.add_point(Vector2(0.0, 0.0))
    mat.scale_curve.add_point(Vector2(0.5, 0.9))
    mat.scale_curve.add_point(Vector2(1.0, 0.0))
    mat.velocity = Vector3(0.0, 0.25, 0.0)
    return mat
