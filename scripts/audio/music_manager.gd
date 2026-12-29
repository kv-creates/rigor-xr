extends Node
class_name RigorMusicManager

# ---------------------------------------------------------------------------
# RIGOR: Afterhours — Nemotron music layer
#
# Drives the two Chemistry-wing music states:
#   * "dark_lab"        — calm mystery loop while the wing is offline
#   * "power_restored"  — warmer loop after the wing power relay is restored
#
# Integration (per AGENTS.md shared signal bus):
#   * consumes GameSignals.lab_entered(mission_id) -> dark-lab music
#   * consumes GameSignals.power_restored(evidence) -> smoother crossfade to the warmer loop
#
# Depends on RigorAudioManager (project autoload).
# ---------------------------------------------------------------------------

signal music_state_changed(state: String)
signal crossfade_started(from_state: String, to_state: String)

var _audio: RigorAudioManager
var _state: String = ""   # "" | "dark_lab" | "power_restored"

func _ready() -> void:
    var _audio_singleton := Engine.get_singleton("AudioManager")
    if _audio_singleton:
        _audio = _audio_singleton as RigorAudioManager
    if GameSignals:
        GameSignals.lab_entered.connect(_on_lab_entered)
        GameSignals.power_restored.connect(_on_power_restored)

func _on_lab_entered(mission_id: StringName) -> void:
    if str(mission_id) == "reaction_landscape" or str(mission_id) == "chemistry":
        enter_dark_lab()

func _on_power_restored(evidence: Dictionary) -> void:
    power_restored()

func enter_dark_lab() -> void:
    _switch_to("dark_lab")

func power_restored() -> void:
    _switch_to("power_restored")

func _switch_to(target: String) -> void:
    if _state == target:
        return
    var from_state := _state
    _state = target
    if _audio:
        if target == "dark_lab":
            _audio.play_music("dark_lab", true, 2.5)
        elif target == "power_restored":
            _audio.play_music("power_restored", true, 2.5)
    crossfade_started.emit(from_state, target)
    music_state_changed.emit(target)

# Duck music under a hint (e.g. a PATCH station spoken cue), restore when the
# hint clears. Call hint_shown() when a hint appears and hint_hidden() when it
# is dismissed.
func hint_shown() -> void:
    if _audio:
        _audio.duck_music(true, 0.5)

func hint_hidden() -> void:
    if _audio:
        _audio.duck_music(false, 0.5)

func get_state() -> String:
    return _state
