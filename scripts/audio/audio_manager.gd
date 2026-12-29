extends Node
class_name RigorAudioManager

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — Nemotron audio layer
#
# Manages the Music / SFX / Ambience buses, 3D positional SFX and ambience,
# 2D music with crossfade and ducking, and the pitch/volume modulators used
# by the chemistry interactions (impact speed, pour rate, temperature).
#
# Register as an Autoload ("RigorAudioManager") in Project Settings so every
# scene can call RigorAudioManager.play_sfx_3d(...) directly.
#
# Signals this layer emits (connect these from the lab / chemistry code):
#   music_started(track_name: String)
#   music_stopped()
#   music_crossfading(from_track: String, to_track: String)
#   volume_changed(bus: String, volume_db: float)
#   sfx_played(sfx_name: String, position: Vector3)
#   ambience_started(name: String)
#   ambience_stopped(name: String)
#   hint_ducking_started()
#   hint_ducking_ended()
#
# Placeholder WAVs live in assets/audio/. See assets/audio/AUDIO_LICENSES.csv
# for the CC0 sources that must replace them (Freesound downloads need login).
# ---------------------------------------------------------------------------

signal music_started(track_name: String)
signal music_stopped()
signal music_crossfading(from_track: String, to_track: String)
signal volume_changed(bus: String, volume_db: float)
signal sfx_played(sfx_name: String, position: Vector3)
signal ambience_started(name: String)
signal ambience_stopped(name: String)
signal hint_ducking_started()
signal hint_ducking_ended()

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"
const BUS_MASTER := "Master"

# Paths relative to res://assets/audio/. Replace placeholder filenames with the
# real CC0 downloads once they are fetched (see AUDIO_LICENSES.csv).
const PATH_MUSIC_DARK_LAB := "res://assets/audio/music/music_dark_lab_loop.wav"
const PATH_MUSIC_POWER_RESTORED := "res://assets/audio/music/music_power_restored_loop.wav"
const PATH_SFX_FOOTSTEPS_TILE := "res://assets/audio/sfx/sfx_footsteps_tile.wav"
const PATH_SFX_GLASS_PICKUP := "res://assets/audio/sfx/sfx_glass_pickup.wav"
const PATH_SFX_CLINK := "res://assets/audio/sfx/sfx_clink.wav"
const PATH_SFX_SETDOWN := "res://assets/audio/sfx/sfx_setdown.wav"
const PATH_SFX_BREAK := "res://assets/audio/sfx/sfx_break.wav"
const PATH_SFX_POURING := "res://assets/audio/sfx/sfx_pouring.wav"
const PATH_SFX_BUBBLING := "res://assets/audio/sfx/sfx_bubbling.wav"
const PATH_SFX_STIRRER_MOTOR := "res://assets/audio/sfx/sfx_stirrer_motor.wav"
const PATH_SFX_HOTPLATE := "res://assets/audio/sfx/sfx_hotplate.wav"
const PATH_SFX_BUTTONS := "res://assets/audio/sfx/sfx_buttons.wav"
const PATH_SFX_SUCCESS := "res://assets/audio/sfx/sfx_success.wav"
const PATH_SFX_ERROR := "res://assets/audio/sfx/sfx_error.wav"
const PATH_SFX_POWER_RESTORE := "res://assets/audio/sfx/sfx_power_restore.wav"
const PATH_AMBIENCE_ROOM_HUM := "res://assets/audio/ambience/ambience_room_hum.wav"
const PATH_AMBIENCE_VENTILATION := "res://assets/audio/ambience/ambience_ventilation.wav"

# 3D player pools (reused so we do not spawn/free nodes constantly).
var _music_player: AudioStreamPlayer
var _crossfade_player: AudioStreamPlayer
var _sfx_pool: Array[AudioStreamPlayer3D] = []
var _ambience_players: Dictionary = {}
var _sfx_pool_index := 0

var _music_bus_volume := 1.0
var _sfx_bus_volume := 1.0
var _ambience_bus_volume := 1.0
var _current_music_track: String = ""
var _crossfade_tween: Tween
# Ducking state interpolated in _process (bus_volume_db is a method, not a tweenable property).
var _duck_target_db := 0.0
var _duck_current_db := 0.0
var _ducking := false

# Ducking: "hints" (PATCH station hints / spoken cues) duck the music bed.
const DUCK_MUSIC_DB := -12.0  # how far music drops under a hint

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
    # Pre-warm a small pool of 3D SFX players.
    for i in range(8):
        var p := AudioStreamPlayer3D.new()
        p.name = "SFX3D_%02d" % i
        p.bus = BUS_SFX
        add_child(p)
        _sfx_pool.append(p)
    _apply_bus_volumes()
    _duck_current_db = 0.0
    _duck_target_db = 0.0

func _process(delta: float) -> void:
    # Smooth the music bus toward the duck target so duck/unduck is a fade,
    # not a step. Applied on top of the master bus volume.
    if _ducking:
        var bus_idx := AudioServer.get_bus_index(BUS_MUSIC)
        if bus_idx < 0:
            return
        _duck_current_db = lerpf(_duck_current_db, _duck_target_db, delta * 4.0)
        if absf(_duck_current_db - _duck_target_db) < 0.05:
            _duck_current_db = _duck_target_db
            _ducking = false
            hint_ducking_ended.emit()
        AudioServer.set_bus_volume_db(bus_idx, _linear_to_db(_music_bus_volume) + _duck_current_db)

# ---------------------------------------------------------------------------
# Bus setup
# ---------------------------------------------------------------------------

func _ensure_buses() -> void:
    for name in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
        if AudioServer.get_bus_index(name) < 0:
            AudioServer.add_bus(name)
            # Route each new bus straight to Master so the three level buses are
            # independent gain stages feeding the master output.
            AudioServer.set_bus_parent(AudioServer.get_bus_index(name), AudioServer.get_bus_index(BUS_MASTER))

# ---------------------------------------------------------------------------
# Volume controls (linear 0..1 -> dB)
# ---------------------------------------------------------------------------

func set_music_volume(linear: float) -> void:
    _music_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()
    volume_changed.emit(BUS_MUSIC, _linear_to_db(_music_bus_volume))

func set_sfx_volume(linear: float) -> void:
    _sfx_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()
    volume_changed.emit(BUS_SFX, _linear_to_db(_sfx_bus_volume))

func set_ambience_volume(linear: float) -> void:
    _ambience_bus_volume = clampf(linear, 0.0, 1.0)
    _apply_bus_volumes()
    volume_changed.emit(BUS_AMBIENCE, _linear_to_db(_ambience_bus_volume))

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
    return db_linear(l)  # Godot built-in: linear -> dB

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
        music_started.emit(track_key)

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
    # Fade out the old player and fade in the new one in parallel (crossfade).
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
        music_started.emit(new_track)
    )
    music_crossfading.emit(_current_music_track, new_track)

func stop_music(fade: float = 0.0) -> void:
    if fade > 0.0 and _music_player.playing:
        var t := create_tween()
        t.tween_property(_music_player, "volume_db", -60.0, fade)
        t.tween_callback(func() -> void:
            _music_player.stop()
            _music_player.volume_db = _linear_to_db(_music_bus_volume)
            _current_music_track = ""
            music_stopped.emit()
        )
    else:
        _music_player.stop()
        _crossfade_player.stop()
        _current_music_track = ""
        music_stopped.emit()

func _stream_for_music(track_key: String) -> AudioStream:
    match track_key:
        "dark_lab": return load(PATH_MUSIC_DARK_LAB) as AudioStream
        "power_restored": return load(PATH_MUSIC_POWER_RESTORED) as AudioStream
        _: return load(track_key) as AudioStream  # allow a direct resource path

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
    sfx_played.emit(sfx_key, global_position)

func play_ambience_3d(name: String, global_position: Vector3) -> void:
    if _ambience_players.has(name) and is_instance_valid(_ambience_players[name]):
        return  # already playing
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
    ambience_started.emit(name)

func stop_ambience(name: String) -> void:
    if _ambience_players.has(name) and is_instance_valid(_ambience_players[name]):
        var p := _ambience_players[name]
        p.stop()
        p.queue_free()
        _ambience_players.erase(name)
        ambience_stopped.emit(name)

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

func _stream_for_sfx(sfx_key: String) -> AudioStream:
    match sfx_key:
        "footsteps_tile": return load(PATH_SFX_FOOTSTEPS_TILE) as AudioStream
        "glass_pickup": return load(PATH_SFX_GLASS_PICKUP) as AudioStream
        "clink": return load(PATH_SFX_CLINK) as AudioStream
        "setdown": return load(PATH_SFX_SETDOWN) as AudioStream
        "break": return load(PATH_SFX_BREAK) as AudioStream
        "pouring": return load(PATH_SFX_POURING) as AudioStream
        "bubbling": return load(PATH_SFX_BUBBLING) as AudioStream
        "stirrer_motor": return load(PATH_SFX_STIRRER_MOTOR) as AudioStream
        "hotplate": return load(PATH_SFX_HOTPLATE) as AudioStream
        "buttons": return load(PATH_SFX_BUTTONS) as AudioStream
        "success": return load(PATH_SFX_SUCCESS) as AudioStream
        "error": return load(PATH_SFX_ERROR) as AudioStream
        "power_restore": return load(PATH_SFX_POWER_RESTORE) as AudioStream
        _: return load(sfx_key) as AudioStream  # direct resource path

func _stream_for_ambience(name: String) -> AudioStream:
    match name:
        "room_hum": return load(PATH_AMBIENCE_ROOM_HUM) as AudioStream
        "ventilation": return load(PATH_AMBIENCE_VENTILATION) as AudioStream
        _: return load(name) as AudioStream

# ---------------------------------------------------------------------------
# 3D listener
# ---------------------------------------------------------------------------

func set_listener_transform(global_transform: Transform3D) -> void:
    AudioServer.set_listener_2d(false)
    AudioServer.set_listener_transform(0, global_transform)

func set_listener_2d() -> void:
    AudioServer.set_listener_2d(true)

# ---------------------------------------------------------------------------
# Pitch / volume modulators (impact speed, pour rate, temperature)
# ---------------------------------------------------------------------------

# impact_speed: m/s (0..~12). Returns a pitch_scale. Faster hits are higher pitched.
func pitch_for_impact(impact_speed: float) -> float:
    var s = clampf(impact_speed, 0.0, 12.0)
    return lerpf(0.75, 1.35, s / 12.0)

# impact_speed: m/s. Returns a volume_scale (0..1). Faster hits are louder.
func volume_for_impact(impact_speed: float) -> float:
    var s = clampf(impact_speed, 0.0, 12.0)
    return lerpf(0.35, 1.0, s / 12.0)

# pour_rate: normalized 0..1 (how fast liquid is pouring). Returns volume_scale.
func volume_for_pour(pour_rate: float) -> float:
    return clampf(lerpf(0.25, 1.0, pour_rate), 0.0, 1.0)

# temperature_k: kelvin. Hotter liquids make the stirrer/hotplate higher pitched.
func pitch_for_temperature(temperature_k: float) -> float:
    var t = clampf((temperature_k - 273.0) / 727.0, 0.0, 1.0)
    return lerpf(0.85, 1.30, t)

# temperature_k: kelvin -> volume_scale for hotplate hum (hotter = louder hum).
func volume_for_temperature(temperature_k: float) -> float:
    var t = clampf((temperature_k - 273.0) / 727.0, 0.0, 1.0)
    return lerpf(0.15, 0.9, t)

# ---------------------------------------------------------------------------
# Ducking under hints (PATCH / spoken cues)
# ---------------------------------------------------------------------------

func duck_music(enabled: boolean, duration: float = 0.4) -> void:
    var bus_idx := AudioServer.get_bus_index(BUS_MUSIC)
    if bus_idx < 0:
        return
    var base_db := _linear_to_db(_music_bus_volume)
    _duck_target_db = (DUCK_MUSIC_DB if enabled else 0.0)
    _ducking = true
    if enabled:
        hint_ducking_started.emit()
    # _process interpolates _duck_current_db toward _duck_target_db and applies it.
