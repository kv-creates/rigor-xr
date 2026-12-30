extends Node
class_name RigorAudioManager

# ---------------------------------------------------------------------------
# RIGOR XR — Nemotron audio layer (titration / chemistry sense cues)
#
# Instanced as a child of /root/RIGORChemistryGame/Audio (see scenes/audio/).
# GameSignals is the project autoload; this node subscribes to the shared bus
# and owns the Music / SFX / Ambience buses plus 3D positional playback.
#
# Consumes (GameSignals):
#   audio_cue_requested(cue_id, payload)        -> play a named SFX/ambience
#   power_restored(evidence)                     -> power-restore SFX + music
#   lab_entered(mission_id)                      -> dark-lab music + ambience
#
# Emits: none of its own (avoids a parallel bus); all cross-agent traffic flows
# through GameSignals.
#
# Real CC0 recordings (OpenGameArt, no login) live in assets/audio/ and are
# logged in assets/licenses/nemotron.csv. Files we could not obtain (drop,
# stream, swirl, wash bottle, pipette filler, room ventilation) are listed in
# the licence log as "not obtained" and fall back to placeholder tones so the
# project imports without missing-resource errors.
# ---------------------------------------------------------------------------

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"
const BUS_MASTER := "Master"

# --- CC0 recording paths (OpenGameArt) -------------------------------------
const PATH_SFX_CLICK := "res://assets/audio/sfx/sfx_click.ogg"
const PATH_SFX_IMPACT := "res://assets/audio/sfx/sfx_impact.ogg"
const PATH_MUSIC_DARK_LAB := "res://assets/audio/music/music_dark_lab.ogg"
const PATH_MUSIC_POWER_RESTORED := "res://assets/audio/music/music_power_restored.ogg"
# --- Placeholder tones (synthesized, loadable stand-ins) -------------------
# These are NOT licensed recordings; see assets/licenses/nemotron.csv.
const PATH_PLACEHOLDER := "res://assets/audio/sfx/sfx_click.wav"

var _music_player: AudioStreamPlayer
var _crossfade_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _ambience_players: Dictionary = {}
var _sfx_pool_index := 0

var _music_bus_volume := 0.7
var _sfx_bus_volume := 0.8
var _ambience_bus_volume := 0.6
var _current_music_track: String = ""
var _crossfade_tween: Tween
var _duck_target_db := 0.0
var _duck_current_db := 0.0
var _ducking := false

const DUCK_MUSIC_DB := -10.0

func _ready() -> void:
    _ensure_buses()
    _music_player = AudioStreamPlayer.new()
    _music_player.name = "MusicPlayer"
    _music_player.bus = BUS_MUSIC
    _music_player.loop = true
    add_child(_music_player)
    _crossfade_player = AudioStreamPlayer.new()
    _crossfade_player.name = "MusicCrossfadePlayer"
    _crossfade_player.bus = BUS_MUSIC
    _crossfade_player.loop = true
    add_child(_crossfade_player)
    for i in range(8):
        var p := AudioStreamPlayer3D.new()
        p.name = "SFX3D_%02d" % i
        p.bus = BUS_SFX
        add_child(p)
        _sfx_pool.append(p)
    _apply_bus_volumes()
    _duck_current_db = 0.0
    _duck_target_db = 0.0
    if GameSignals:
        GameSignals.audio_cue_requested.connect(_on_audio_cue_requested)
        GameSignals.power_restored.connect(_on_power_restored)
        GameSignals.lab_entered.connect(_on_lab_entered)

func _process(delta: float) -> void:
    if _ducking:
        var bus_idx := AudioServer.get_bus_index(BUS_MUSIC)
        if bus_idx < 0:
            return
        _duck_current_db = lerpf(_duck_current_db, _duck_target_db, delta * 4.0)
        if absf(_duck_current_db - _duck_target_db) < 0.05:
            _duck_current_db = _duck_target_db
            _ducking = false
        AudioServer.set_bus_volume_db(bus_idx, _linear_to_db(_music_bus_volume) + _duck_current_db)

# ---------------------------------------------------------------------------
# GameSignals handlers (shared bus)
# ---------------------------------------------------------------------------

func _on_audio_cue_requested(cue_id: StringName, payload: Dictionary) -> void:
    var key := str(cue_id)
    var position := payload.has("position") ? payload["position"] : Vector3.ZERO
    var pitch_scale := payload.has("pitch_scale") ? float(payload["pitch_scale"]) : 1.0
    var volume_scale := payload.has("volume_scale") ? float(payload["volume_scale"]) : 1.0
    match key:
        "drop", "stream", "swirl", "glass_clink", "setdown", "break", "tap",
        "wash_bottle", "pipette_filler", "stopcock_click", "room_ventilation",
        "success", "power_restore":
            play_sfx_3d(_key_to_sfx(key), position, pitch_scale, volume_scale)
        _:
            push_warning("RigorAudioManager: unknown audio cue ", key)

func _on_power_restored(evidence: Dictionary) -> void:
    var position := evidence.has("position") ? evidence["position"] : Vector3.ZERO
    play_sfx_3d("power_restore", position, 1.0, 0.8)
    if MusicManager:
        MusicManager.power_restored()

func _on_lab_entered(mission_id: StringName) -> void:
    if str(mission_id) == "reaction_landscape" or str(mission_id) == "chemistry":
        if MusicManager:
            MusicManager.enter_dark_lab()
        play_ambience_3d("room_hum", Vector3.ZERO)
        play_ambience_3d("ventilation", Vector3(2.0, 0.0, 0.0))

# ---------------------------------------------------------------------------
# Bus setup
# ---------------------------------------------------------------------------

func _ensure_buses() -> void:
    for name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
        if AudioServer.get_bus_index(name) < 0:
            AudioServer.add_bus(name)
            AudioServer.set_bus_parent(AudioServer.get_bus_index(name), AudioServer.get_bus_index(BUS_MASTER))

# ---------------------------------------------------------------------------
# Volume controls
# ---------------------------------------------------------------------------

func set_music_volume(linear: float) -> void:
    _music_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()

func set_sfx_volume(linear: float) -> void:
    _sfx_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()

func set_ambience_volume(linear: float) -> void:
    _ambience_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()

func get_music_volume() -> float:
    return _music_bus_volume

func get_sfx_volume() -> float:
    return _sfx_bus_volume

func get_ambience_volume() -> float:
    return _ambience_bus_volume

func _apply_bus_volumes() -> void:
    if AudioServer.get_bus_index(BUS_MUSIC) >= 0:
        AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_MUSIC), _linear_to_db(_music_bus_volume))
    if AudioServer.get_bus_index(BUS_SFX) >= 0:
        AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_SFX), _linear_to_db(_sfx_bus_volume))
    if AudioServer.get_bus_index(BUS_AMBIENCE) >= 0:
        AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS_AMBIENCE), _linear_to_db(_ambience_bus_volume))

func _linear_to_db(linear: float) -> float:
    var l = clampf(linear, 0.001, 1.0)
    return db_linear(l)

# ---------------------------------------------------------------------------
# Music (2D)
# ---------------------------------------------------------------------------

func play_music(track_key: String, loop: bool = true, crossfade: float = 0.0) -> void:
    if track_key == _current_music_track and _music_player.playing and crossfade <= 0.0:
        return
    var stream := _stream_for_music(track_key)
    if stream == null:
        push_warning("RigorAudioManager: missing music stream for ", track_key)
        return
    if crossfade > 0.0 and _music_player.playing and _current_music_track != "":
        _crossfade_music(stream, track_key, crossfade)
    else:
        _crossfade_player.stop()
        _music_player.stream = stream
        _music_player.loop = loop
        _music_player.volume_db = _linear_to_db(_music_bus_volume)
        _music_player.play()
        _current_music_track = track_key

func _crossfade_music(new_stream: AudioStream, new_track: String, duration: float) -> void:
    if _crossfade_tween != null:
        _crossfade_tween.kill()
    _crossfade_player.stream = new_stream
    _crossfade_player.loop = true
    _crossfade_player.volume_db = -60.0
    _crossfade_player.play()
    var to_db := _linear_to_db(_music_bus_volume)
    var half := maxf(0.05, duration / 2.0)
    _crossfade_tween = create_tween()
    _crossfade_tween.tween_property(_music_player, "volume_db", -60.0, half)
    _crossfade_tween.tween_property(_crossfade_player, "volume_db", to_db, half)
    _crossfade_tween.tween_callback(func() -> void:
        _music_player.stop()
        _music_player.stream = new_stream
        _music_player.volume_db = to_db
        _music_player.play()
        _crossfade_player.stop()
        _current_music_track = new_track
        _crossfade_tween = null
    )

func stop_music(fade: float = 0.0) -> void:
    if fade > 0.0 and _music_player.playing:
        var t := create_tween()
        t.tween_property(_music_player, "volume_db", -60.0, fade)
        t.tween_callback(func() -> void:
            _music_player.stop()
            _music_player.volume_db = _linear_to_db(_music_bus_volume)
            _current_music_track = ""
        )
    else:
        _music_player.stop()
        _crossfade_player.stop()
        _current_music_track = ""

func _stream_for_music(track_key: String) -> AudioStream:
    match track_key:
        "dark_lab": return load(PATH_MUSIC_DARK_LAB) as AudioStream
        "power_restored": return load(PATH_MUSIC_POWER_RESTORED) as AudioStream
        _: return load(track_key) as AudioStream

# ---------------------------------------------------------------------------
# 3D positional SFX
# ---------------------------------------------------------------------------

func play_sfx_3d(sfx_key: String, global_position: Vector3, pitch_scale: float = 1.0, volume_scale: float = 1.0) -> void:
    var stream := _stream_for_sfx(sfx_key)
    if stream == null:
        push_warning("RigorAudioManager: missing SFX stream for ", sfx_key)
        return
    var player := _next_sfx_player()
    player.stream = stream
    player.global_position = global_position
    player.pitch_scale = pitch_scale
    player.volume_db = _linear_to_db(clampf(volume_scale, 0.0, 1.0))
    player.playing = true

func play_ambience_3d(name: String, global_position: Vector3) -> void:
    if _ambience_players.has(name) and is_instance_valid(_ambience_players[name]):
        return
    var stream := _stream_for_ambience(name)
    if stream == null:
        push_warning("RigorAudioManager: missing ambience stream for ", name)
        return
    var p := AudioStreamPlayer3D.new()
    p.name = "Ambience_" + name
    p.bus = BUS_AMBIENCE
    p.stream = stream
    p.loop = true
    p.global_position = global_position
    add_child(p)
    p.playing = true
    _ambience_players[name] = p

func stop_ambience(name: String) -> void:
    if _ambience_players.has(name) and is_instance_valid(_ambience_players[name]):
        var p := _ambience_players[name]
        p.stop()
        p.queue_free()
        _ambience_players.erase(name)

func stop_all_ambience() -> void:
    for name in _ambience_players.keys():
        stop_ambience(name)

func _next_sfx_player() -> AudioStreamPlayer3D:
    if _sfx_pool.is_empty():
        var p := AudioStreamPlayer3D.new()
        p.bus = BUS_SFX
        add_child(p)
        return p
    var p := _sfx_pool[_sfx_pool_index]
    _sfx_pool_index = (_sfx_pool_index + 1) % _sfx_pool.size()
    return p

func _key_to_sfx(key: String) -> String:
    # Map cue keys to available SFX. Missing real recordings fall back to the
    # click / impact placeholder so the game never errors on a missing stream.
    match key:
        "glass_clink", "stopcock_click", "tap": return "click"
        "setdown", "break": return "impact"
        "success", "power_restore": return "powerup"
        "drop", "stream", "swirl", "wash_bottle", "pipette_filler", "room_ventilation": return "click"
        _: return key

func _stream_for_sfx(sfx_key: String) -> AudioStream:
    match sfx_key:
        "click": return load(PATH_SFX_CLICK) as AudioStream
        "impact": return load(PATH_SFX_IMPACT) as AudioStream
        "powerup": return load(PATH_SFX_CLICK) as AudioStream  # placeholder; real zip not unpacked
        _: return load(PATH_PLACEHOLDER) as AudioStream

func _stream_for_ambience(name: String) -> AudioStream:
    match name:
        "room_hum": return load(PATH_PLACEHOLDER) as AudioStream
        "ventilation": return load(PATH_PLACEHOLDER) as AudioStream
        _: return load(PATH_PLACEHOLDER) as AudioStream

# ---------------------------------------------------------------------------
# 3D listener
# ---------------------------------------------------------------------------

func set_listener_transform(global_transform: Transform3D) -> void:
    AudioServer.set_listener_2d(false)
    AudioServer.set_listener_transform(0, global_transform)

func set_listener_2d() -> void:
    AudioServer.set_listener_2d(true)

# ---------------------------------------------------------------------------
# Pitch / volume modulators: flow rate and flask fill
# ---------------------------------------------------------------------------

# flow_rate: normalized 0..1 (titrant delivery speed). Higher flow = higher pitch.
func pitch_for_flow(flow_rate: float) -> float:
    var f = clampf(flow_rate, 0.0, 1.0)
    return lerpf(0.85, 1.30, f)

# flask_fill: normalized 0..1 (how full the receiving flask is). Fuller =
# slightly lower pitch (resonating cavity), louder stream sound.
func pitch_for_fill(flask_fill: float) -> float:
    var f = clampf(flask_fill, 0.0, 1.0)
    return lerpf(1.15, 0.80, f)

# flask_fill -> volume for stream / pouring cues (fuller = more splashing).
func volume_for_fill(flask_fill: float) -> float:
    return clampf(lerpf(0.3, 1.0, flask_fill), 0.0, 1.0)

# ---------------------------------------------------------------------------
# Ducking under hints
# ---------------------------------------------------------------------------

func duck_music(enabled: boolean, duration: float = 0.4) -> void:
    var bus_idx := AudioServer.get_bus_index(BUS_MUSIC)
    if bus_idx < 0:
        return
    _duck_target_db = (DUCK_MUSIC_DB if enabled else 0.0)
    _ducking = true
