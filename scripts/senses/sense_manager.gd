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
#   * Captions for every cue, shown on an on-screen caption band
#
# Desktop keyboard fallback:
#   W   -> waft the sampled object under the crosshair
#   S   -> sniff (direct) the sampled object under the crosshair
#   1.. -> (future) cycle sample focus
#
# Depends on RigorAudioManager (Autoload) for cue sounds. Register this node as
# an Autoload ("RigorSenseManager") or add it to the lab environment.
# ---------------------------------------------------------------------------

signal odour_revealed(sample_name: String, odour: Dictionary)
signal safety_warning(sample_name: String)
signal caption_shown(text: String, duration: float)
signal heat_haptics(intensity: float)       # 0..1, consumed by player/XR
signal stopcock_haptics(clicks: int)        # number of notchy clicks
signal sample_focused(sample_name: String)
signal sample_unfocused()

const CAPTION_DURATION := 4.0
const SNIFF_DISTANCE := 0.75   # meters: "direct sniff" threshold
const HEAT_DISTANCE := 1.6     # meters: heat haptics begin
const STOPCOCK_CLICK_INTERVAL := 0.18

# Registered scent samples: Node -> Dictionary
var _samples: Dictionary = {}
# Current focus (object under the crosshair / held)
var _focused_sample: Node = null
# Active vapour effects: Node -> GPUParticles3D
var _vapour_effects: Dictionary = {}
# Active odour cards: Node -> Control
var _odour_cards: Dictionary = {}
# Caption UI
var _caption_layer: CanvasLayer
var _caption_label: Label
var _caption_timer: Timer
# Stopcock turning state
var _stopcock_turning := false
var _stopcock_last_click_time := 0.0

# ---------------------------------------------------------------------------
# Registration
# ---------------------------------------------------------------------------

# register_sample(node, odour)
# odour keys:
#   name, odour_description, caption, vapour_color (Color),
#   heat_level (0..1), dangerous_to_sniff (bool), stopcock (bool),
#   sfx_pickup, sfx_setdown, sfx_break (sound keys for AudioManager)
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
    var odour := _samples[target]
    # Audio
    var sfx := str(odour.get("sfx_pickup", "glass_pickup"))
    AudioManager.play_sfx_3d(sfx, target.global_position, 1.0, 0.6)
    # Visuals
    close_odour_card(target)
    show_odour_card(target, odour)
    start_vapour(target, odour)
    # Caption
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
    var dist := _distance_to(target)
    var direct := dist <= SNIFF_DISTANCE
    if dangerous and direct:
        # Safety warning: never inhale unknown vapours directly.
        AudioManager.play_sfx_3d("error", target.global_position, 0.8, 0.7)
        var warning := "SAFETY  /  Do not sniff ", str(odour.get("name", "this sample")), " directly. Use the waft gesture instead."
        show_caption(warning, 5.0)
        safety_warning.emit(str(target.name), odour)
        return
    if not direct:
        # Too far to smell anything; nudge the user to waft.
        show_caption("Too far to smell. Move closer or use the waft gesture (W).", 3.0)
        return
    # Safe to smell at close range (or sample marked safe).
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
    # Heat haptics are a continuous state; no emit needed when zero.

# ---------------------------------------------------------------------------
# Stopcock haptics (call this each frame while a stopcock is being turned)
# ---------------------------------------------------------------------------

func update_stopcock(delta: float) -> void:
    if not _stopcock_turning:
        return
    var now := Time.get_ticks_msec() / 1000.0
    if now - _stopcock_last_click_time >= STOPCOCK_CLICK_INTERVAL:
        _stopcock_last_click_time = now
        AudioManager.play_sfx_3d("clink", _focused_sample.global_position if _focused_sample != null else Vector3.ZERO, 1.0, 0.4)
        stopcock_haptics.emit(1)

func start_stopcock_turn() -> void:
    _stopcock_turning = true
    _stopcock_last_click_time = 0.0

func stop_stopcock_turn() -> void:
    _stopcock_turning = false

# ---------------------------------------------------------------------------
# Captions (every cue gets a caption)
# ---------------------------------------------------------------------------

func show_caption(text: String, duration: float = -1.0) -> void:
    if _caption_label == null:
        _build_caption_ui()
    _caption_label.text = str(text)
    _caption_label.show()
    caption_shown.emit(str(text), duration if duration > 0 else CAPTION_DURATION)
    if _caption_timer != null:
        _caption_timer.stop()
    if duration > 0:
        _caption_timer.wait_time = duration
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
    # Attach the card just above the sample in world space.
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
    var colour := odour.has("vapour_color") ? odour["vapour_color"] : Color(0.5, 0.4, 0.8, 0.45)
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
    # Auto-stop vapour after the card lifetime.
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
    mat.velocity = Vector3(0.0, 0.25, 0.0)  # vapour rises
    return mat

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

func _distance_to(node: Node) -> float:
    # Distance from the "viewer". Falls back to focused sample's distance from
    # origin if no player transform is available; callers override focus.
    return node.global_position.distance_to(Vector3.ZERO)
