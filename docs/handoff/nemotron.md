# RIGOR: Afterhours — Nemotron (Audio + Sense Layer) Handoff

Branch: `nemo/nemotron-audio-senses` (from `main`, commit abfbae0 — PR #19 merged)
Current commit on branch: `329d7a4` (placeholder audio). New GameSignals-integrated commit is being prepared.
Session: single TASK — "Nemotron: audio and Sense Layer" (TASK 1–5)

## Ownership (per AGENTS.md)

Nemotron may edit ONLY:
- `assets/audio/`
- `scripts/audio/`
- `scripts/senses/`
- `scenes/senses/`
- `docs/handoff/nemotron.md`
- `assets/licenses/nemotron.csv`

Nemotron MUST NOT edit: `project.godot` (GPT-owned), `scenes/main.tscn` (GPT-owned),
`scripts/game/`, `scripts/lab/`, `scripts/player/`, `tests/`, `AGENTS.md`, or any
Antigravity/GPT-owned path.

## What is done

### TASK 1 — Audio assets + licence log
Folder: `assets/audio/` (`ambience/`, `sfx/`, `music/`)

17 WAV files are present so every AudioStream node references a real, loadable
file (valid RIFF/WAV, 22050 Hz mono). They are **generated placeholder tones**,
not final CC0 recordings — see the blocker below.

Files:
- ambience: `ambience_room_hum.wav`, `ambience_ventilation.wav`
- sfx: `footsteps_tile`, `glass_pickup`, `clink`, `setdown`, `break`, `pouring`,
  `bubbling`, `stirrer_motor`, `hotplate`, `buttons`, `success`, `error`,
  `power_restore`
- music: `music_dark_lab_loop.wav`, `music_power_restored_loop.wav`

Licence log: `assets/licenses/nemotron.csv` (columns match the project register:
path, asset_name, source_url, author, license, verification_status, notes).
The old `assets/audio/AUDIO_LICENSES.csv` was removed (moved here).
Rule followed: a source URL is named ONLY if that exact file was downloaded from
it. Since no file was downloaded, no source is claimed as downloaded-from; every
row is marked `placeholder` and names the intended CC0 source plus whether it
needs login.

### TASK 2 — AudioManager (`scripts/audio/audio_manager.gd`, class_name RigorAudioManager)
- Creates `Music` / `SFX` / `Ambience` buses routed to `Master` (`_ensure_buses`).
- Linear 0–1 volume controls per bus: `set_music_volume`, `set_sfx_volume`,
  `set_ambience_volume` (applied as dB via `db_linear`).
- 3D positional SFX pool (`play_sfx_3d`), 3D looping ambience
  (`play_ambience_3d` / `stop_ambience` / `stop_all_ambience`), 2D music
  (`play_music` / `stop_music`), listener control.
- Pitch/volume modulators: `pitch_for_impact`, `volume_for_impact`,
  `volume_for_pour`, `pitch_for_temperature`, `volume_for_temperature`.
- Ducking under hints: `duck_music(enabled, duration)`.
- NO custom signals of its own (removed, to avoid a parallel bus). It is a pure
  consumer of `GameSignals.audio_cue_requested` / `power_restored` / `lab_entered`.

### TASK 3 — Music (`scripts/audio/music_manager.gd`, class_name RigorMusicManager)
- `enter_dark_lab()` → calm mystery loop; `power_restored()` → smoother 2.5 s
  crossfade to warmer loop.
- Signals: `music_state_changed(state)`, `crossfade_started(from, to)` (not in
  GameSignals, so not duplicates).
- Ducks under hints via `hint_shown()`/`hint_hidden()`.
- Consumes `GameSignals.lab_entered` and `GameSignals.power_restored`.

### TASK 4 — Sense Layer (`scripts/senses/`, `scenes/senses/chemistry_sense_layer.tscn`)
- `RigorSenseManager` (class_name): waft → odour card + visible vapour; direct
  sniff → safety warning; heat haptics; stopcock haptics; captions for every cue.
- `RigorSenseSample` (class_name, attach to the beaker): registers with SenseManager,
  exposes `interact_waft()` / `interact_sniff()` / `interact_stopcock(delta)` /
  `set_focus()`.
- `RigorOdourCard` (class_name, Node3D world-space card): dismissible via E/click.
- Demo scene `scenes/senses/chemistry_sense_layer.tscn` wires StirringResistance +
  a ChemistryBeaker sense sample.
- Consumes `GameSignals.sense_cue_requested` / `haptic_cue_requested` /
  `caption_requested`; emits `GameSignals.sense_cue_completed`.

### TASK 5 — Stirring resistance (`scripts/senses/stirring_resistance.gd`, class_name RigorStirringResistance)
- `set_enabled(bool)` — off by default (off by option).
- `set_xr_mode(bool)` — caps lag in VR (`VR_MAX_LAG_SECONDS` 0.06 s) to avoid
  discomfort; desktop allows up to `MAX_LAG_SECONDS` 0.18 s.
- `set_liquid_thickness(0..1)` — thicker liquid → softer spring + more damping →
  displayed hand lags behind controller.
- `update(delta, controller_position) -> Vector3` — rendered hand position.
- Signal: `resistance_changed(thickness, enabled)`.

### Integration to AGENTS.md signal bus
Both managers consume the shared `GameSignals` autoload (already registered in
main's `project.godot` as `GameSignals="*res://scripts/game/game_signals.gd"`).
Cross-manager references (MusicManager→AudioManager, SenseManager→AudioManager)
use `Engine.get_singleton("...") as Rigor...` so the scripts parse cleanly even
before GPT registers them as autoloads.

## What is next (requires GPT / ChatGPT)

### 1. project.godot autoload lines (GPT-owned — Nemotron must not edit project.godot)
Add to `project.godot` `[autoload]` (alongside the existing `GameSignals` line):

    AudioManager="res://scripts/audio/audio_manager.gd"
    MusicManager="res://scripts/audio/music_manager.gd"
    SenseManager="res://scripts/senses/sense_manager.gd"

Without these, `Engine.get_singleton("AudioManager")` etc. return null at runtime
and audio/sense cues do nothing (scripts still parse, so project imports fine).

### 2. Scene wiring (main.tscn is G-owned)
Instance Nemotron's scenes beneath the existing mount points in
`res://scenes/main.tscn` (root `RIGORChemistryGame`):
- `/root/RIGORChemistryGame/Audio` → instance AudioManager (+ MusicManager)
- `/root/RIGORChemistryGame/SenseLayer` → instance SenseManager

or register all three as autoloads (option 1) and leave the mount points empty.

### 3. Lab wiring (scripts/lab/ is Antigravity/GPT-owned; Nemotron must not edit)
Documented here for the owning agent:
- `lab_environment.gd` `_build_chemistry_prep_beaker`: add `RigorSenseSample` to
  the beaker (odour: "Acetaldehyde vapour", dangerous_to_sniff=true,
  has_stopcock=true, vapour_color, heat_level).
- Pouring: `AudioManager.play_sfx_3d("pouring", ...,
  AudioManager.volume_for_pour(pour_rate))`; bubbling: `"bubbling"`.
- Glass pick-up/set-down/break: `"glass_pickup"`, `"setdown"`, `"break"` with
  `pitch_for_impact(impact_speed)` / `volume_for_impact(impact_speed)` on break.
- Console buttons: `"buttons"` on press.
- Power restore (in `set_wing_powered(..., true)`): emit
  `GameSignals.power_restored(evidence)` (MusicManager switches music; AudioManager
  plays power_restore SFX).
- Each `_process`: `SenseManager.update_heat_haptics(player_position, delta)`;
  feed `heat_haptics(intensity)` to controller rumble. While a stopcock turns:
  `sense_sample.interact_stopcock(delta)`; feed `stopcock_haptics(clicks)` to rumble.
- Desktop keyboard fallback: `W` → `interact_waft()`, `S` → `interact_sniff()` on
  the focused sample.
- Stirring: feed controller position to `RigorStirringResistance.update(...)`;
  render returned position as the displayed hand; gate with `set_enabled` (option)
  and `set_xr_mode`.
- PATCH hints: `MusicManager.hint_shown()`/`hint_hidden()` around hint display
  (ducks music).

### 4. Real CC0 audio (BLOCKED — needs login / unreachable sources)
Every placeholder WAV must be replaced with a real CC0 recording. Attempted in this
session: Freesound.org (reachable HTTP 200 but file downloads require login),
OpenGameArt.org (homepage reachable but in maintenance mode; API subdomain
`api.opengameart.org` unreachable HTTP 000), Kenney.nl (HTTP 403 Forbidden).
raw.githubusercontent.com reachable but no known CC0 audio files to pull.

Files needing a **Freesound login** (CC0 filter): room hum, ventilation, footsteps
on tile, glass break, pouring, bubbling, stirrer motor, hotplate, power restore.
Files needing OpenGameArt/Kenney (unreachable/blocked in this env): glass pickup,
clink, setdown, buttons, success, error, both music loops.

See `assets/licenses/nemotron.csv` per-file notes. A new session should fetch these
from a machine with login/network access, replace the WAVs, and update the CSV with
real `source_url`/`author`/`verification_status = verified` (only if downloaded
from that source).

## Testing
- Godot 4.8 is NOT installed in this environment, so `godot --headless` / project
  import / tests could NOT be run locally.
- CI (`.github/workflows/validate.yml`, `godot-smoke-tests` job) runs on
  `pull_request: branches: [main]` and will import the project + run
  `res://tests/run_tests.gd` once the PR is open. It installs Godot 4.8.0 via
  `chickensoft-games/setup-godot@v1`.
- Local verification (when Godot is available):
  `godot --headless --xr-mode off --editor --path . --quit`
  `godot --headless --xr-mode off --path . --script res://tests/run_tests.gd`
  (grep log for `SCRIPT ERROR:` / `ERROR:`)

## Finish checklist (open PR, do NOT merge)
- [x] Code implemented under Nemotron-owned folders only
- [x] project.godot reverted to main (no Nemotron edits); autoload lines documented above
- [x] Licence log moved to `assets/licenses/nemotron.csv`
- [x] Audio/senses connected to GameSignals per AGENTS.md; no duplicate own signals
- [ ] Placeholders replaced with real CC0 recordings (BLOCKED: login/network)
- [ ] Project imports + tests pass (via Godot install or GitHub Actions CI on PR)
- [x] Branch pushed to `origin/nemo/nemotron-audio-senses`
- [ ] PR opened — creation link:
    https://github.com/kv-creates/rigor-xr/pull/new/nemo/nemotron-audio-senses
