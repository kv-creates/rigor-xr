# RIGOR: Afterhours — Nemotron (Audio + Sense Layer) Handoff

Branch: `nemo/nemotron-audio-senses` (created from `main`, pulled latest)
Session: single TASK — "Nemotron: audio and Sense Layer" (TASK 1–5)

## Status

All five sub-tasks are implemented as new code under the allowed folders.
Godot 4.8 is **not installed** in this environment, so the project could not
be imported/run and the .wav placeholders could not be validated in-engine.
Treat the code as "review-ready, needs an in-engine pass" — see "Testing".

---

## What is done

### TASK 1 — Audio assets downloaded + licence log
Folder: `assets/audio/` (`ambience/`, `sfx/`, `music/`)

17 placeholder WAV files were generated (valid RIFF/WAV, 22050 Hz mono) so the
AudioStream nodes reference real files and will not crash on missing streams.
They are **tones/silence placeholders**, not final CC0 recordings.

Files:
- `assets/audio/ambience/ambience_room_hum.wav`
- `assets/audio/ambience/ambience_ventilation.wav`
- `assets/audio/sfx/sfx_footsteps_tile.wav`
- `assets/audio/sfx/sfx_glass_pickup.wav`
- `assets/audio/sfx/sfx_clink.wav`
- `assets/audio/sfx/sfx_setdown.wav`
- `assets/audio/sfx/sfx_break.wav`
- `assets/audio/sfx/sfx_pouring.wav`
- `assets/audio/sfx/sfx_bubbling.wav`
- `assets/audio/sfx/sfx_stirrer_motor.wav`
- `assets/audio/sfx/sfx_hotplate.wav`
- `assets/audio/sfx/sfx_buttons.wav`
- `assets/audio/sfx/sfx_success.wav`
- `assets/audio/sfx/sfx_error.wav`
- `assets/audio/sfx/sfx_power_restore.wav`
- `assets/audio/music/music_dark_lab_loop.wav`
- `assets/audio/music/music_power_restored_loop.wav`

Licence register: `assets/audio/AUDIO_LICENSES.csv` (columns match the project's
`assets/LICENSES.csv`: path, asset_name, source_url, author, license,
verification_status, notes). Every entry is CC0 1.0. Sources cited:
Freesound (CC0 filter), Kenney (kenney.nl UI sounds), OpenGameArt (CC0).

**CC0 downloads still needed:** the placeholders must be replaced with real CC0
recordings. Freesound downloads require a **logged-in account** — fetch these
files from Freesound (use the CC0 filter):
- room hum, ventilation, footsteps on tile, glass break, pouring, bubbling,
  stirrer motor, hotplate, power restore
Kenney and OpenGameArt entries are typically direct-download (no login) but the
exact file URL/author must be verified on each file page before replacing.

**Files to fetch (Freesound, login required):**
`ambience_room_hum`, `ambience_ventilation`, `sfx_footsteps_tile`,
`sfx_break`, `sfx_pouring`, `sfx_bubbling`, `sfx_stirrer_motor`, `sfx_hotplate`,
`sfx_power_restore`.

### TASK 2 — AudioManager
`scripts/audio/audio_manager.gd` (class_name `RigorAudioManager`)

- Creates `Music` / `SFX` / `Ambience` buses routed to `Master` via `AudioServer`
  (`_ensure_buses` in `_ready`).
- Linear 0–1 volume controls for each bus: `set_music_volume`,
  `set_sfx_volume`, `set_ambience_volume` (stored linear, applied as dB via
  `db_linear`). Emits `volume_changed(bus, volume_db)`.
- 3D positional SFX via a pooled `AudioStreamPlayer3D` (`play_sfx_3d`),
  3D looping ambience (`play_ambience_3d` / `stop_ambience` / `stop_all_ambience`),
  2D music (`play_music` / `stop_music`).
- Listener control: `set_listener_transform` / `set_listener_2d`.
- Pitch/volume modulators:
  - `pitch_for_impact(impact_speed)` / `volume_for_impact(impact_speed)` (m/s)
  - `volume_for_pour(pour_rate)` (0–1)
  - `pitch_for_temperature(temperature_k)` / `volume_for_temperature(temperature_k)`
- Signals: `music_started`, `music_stopped`, `music_crossfading`,
  `volume_changed`, `sfx_played`, `ambience_started`, `ambience_stopped`,
  `hint_ducking_started`, `hint_ducking_ended`.
- Registered as project autoload `AudioManager` in `project.godot` `[autoload]`.

### TASK 3 — Music
`scripts/audio/music_manager.gd` (class_name `RigorMusicManager`), autoload `MusicManager`

- `enter_dark_lab()` → plays `dark_lab` loop (calm mystery loop).
- `power_restored()` → smooth crossfade (2.5 s) to `power_restored` (warmer loop).
- `music_state_changed(state)` and `crossfade_started(from, to)` signals.
- `hint_shown()` / `hint_hidden()` duck the music bus by `DUCK_MUSIC_DB` (-12 dB)
  with a smooth fade (used for PATCH / spoken hints).
- Depends on `AudioManager` autoload.

### TASK 4 — Sense Layer
`scripts/senses/sense_manager.gd` (class_name `RigorSenseManager`), autoload `SenseManager`
`scripts/senses/sense_sample.gd` (class_name `RigorSenseSample`, attach to the beaker)
`scripts/senses/odour_card.gd` (class_name `RigorOdourCard`, world-space card)
`scenes/senses/chemistry_sense_layer.tscn` (demo wiring)

- **Wafting** (`trigger_waft`): reveals an odour card (`RigorOdourCard`) above the
  sample and starts visible vapour (`GPUParticles3D`), plays a pickup SFX, shows a
  caption. Safe path.
- **Direct sniffing** (`trigger_sniff`): if the sample is `dangerous_to_sniff` and
  the user is within `SNIFF_DISTANCE`, plays `error` and shows a safety warning
  caption ("Do not sniff directly — waft instead") and emits `safety_warning`.
  Otherwise falls through to the waft reveal.
- **Heat haptics**: `update_heat_haptics(player_position, delta)` emits
  `heat_haptics(intensity 0–1)` for hot samples within `HEAT_DISTANCE`.
- **Stopcock haptics**: `update_stopcock(delta)` emits `stopcock_haptics(clicks)`
  at a notchy interval while `start_stopcock_turn()`/`stop_stopcock_turn()` is
  active, plus a `clink` SFX per click.
- **Captions for every cue**: `show_caption(text, duration)` shows an on-screen
  caption band (CanvasLayer, bottom-center) and emits `caption_shown`.
- **Desktop keyboard fallback**: the player controller should map `W` → waft and
  `S` → sniff the focused sample (see "Wiring into the lab" below).
- Signals: `odour_revealed`, `safety_warning`, `caption_shown`, `heat_haptics`,
  `stopcock_haptics`, `sample_focused`, `sample_unfocused`.

### TASK 5 — Stirring resistance
`scripts/senses/stirring_resistance.gd` (class_name `RigorStirringResistance`)

- `set_enabled(bool)` — off by default (off by option).
- `set_xr_mode(bool)` — in VR the lag is capped to `VR_MAX_LAG_SECONDS` (0.06 s)
  to avoid discomfort; desktop allows up to `MAX_LAG_SECONDS` (0.18 s).
- `set_liquid_thickness(0..1)` — thicker liquid → softer spring + more damping →
  the displayed hand lags further behind the controller.
- `update(delta, controller_position) -> Vector3` returns the displayed hand
  position; render that instead of the raw controller pose while stirring.
- Signal: `resistance_changed(thickness, enabled)`.

---

## Wiring into the chemistry lab (NOT yet done — see "What is next")

The existing chemistry lab lives in `scripts/lab/lab_environment.gd` and
`scenes/lab/`, which are outside the allowed edit scope for this session, so they
were **not** modified. To activate the layer in-game, connect:

1. `project.godot` — `[autoload]` already registers `AudioManager`, `MusicManager`,
   `SenseManager`. (Done.)
2. `lab_environment.gd` `_build_chemistry_prep_beaker`:
   - Add a `RigorSenseSample` to the beaker and fill odour data
     (name "Acetaldehyde vapour", dangerous_to_sniff=true, has_stopcock=true,
     vapour_color, heat_level).
   - Replace the existing `_chemistry_pour_audio`/`_make_chemistry_pour_audio` with
     `AudioManager.play_sfx_3d("pouring", beaker.global_position, 1.0,
     AudioManager.volume_for_pour(pour_rate))` while pouring, and
     `AudioManager.play_sfx_3d("bubbling", ...)` when bubbling.
   - Glass pick-up / set-down / break:
     `AudioManager.play_sfx_3d("glass_pickup", ...)`, `"setdown"`, `"break"`,
     with `pitch_for_impact(impact_speed)` / `volume_for_impact(impact_speed)`
     on the break (impact speed from `linear_velocity.length()`).
   - Buttons on the console: `AudioManager.play_sfx_3d("buttons", ...)` on press.
   - Power restore: `MusicManager.power_restored()` + `AudioManager.play_sfx_3d("power_restore", ...)`
     inside `set_wing_powered(..., true)`.
3. `lab_environment.gd` `_process`/physics:
   - Call `SenseManager.update_heat_haptics(player_position, delta)` each frame;
     feed `heat_haptics(intensity)` to the controller rumble (desktop:
     `Input.set_vibration`; VR: OpenXR vibration via the action map).
   - Call `SenseManager.update_stopcock(delta)` while a stopcock is turned;
     feed `stopcock_haptics(clicks)` to rumble.
   - Map desktop keys `W` (waft) and `S` (sniff) on the focused sample
     (`SenseSample.interact_waft()` / `interact_sniff()`).
4. `lab_environment.gd` `set_wing_powered` → `MusicManager.enter_dark_lab()`
   (offline) / `MusicManager.power_restored()` (online); duck music with
   `MusicManager.hint_shown()`/`hint_hidden()` when PATCH hints show.
5. Stirring: feed the controller position to `RigorStirringResistance.update(...)`
   and render the returned position as the displayed hand while the liquid is
   thickening; gate with `set_enabled` (option) and `set_xr_mode`.

---

## Licence & third-party

- Application source: MIT (root `LICENSE`).
- New audio placeholders: stand-in tones, **not** licensed recordings — replace
  per `assets/audio/AUDIO_LICENSES.csv` before any release.
- All intended audio sources are CC0 1.0. Freesound entries require login to
  download; see "Files to fetch" above.
- `project.godot` and `assets/LICENSES.csv` were touched only to add the autoload
  block; no existing asset licences were changed.

---

## Testing

- Godot 4.8 is not installed here; `godot --headless` / project import could not
  be run. No in-engine validation performed.
- Before merging: open the project in Godot 4.8, allow imports, run
  `scenes/app_root.tscn`, verify the Chemistry wing loads, the autoloads resolve,
  music crossfades on power restore, captions appear, and WAFT/SNIFF keyboard
  fallback works on desktop.
- Run the project checks: `godot --headless --xr-mode off --editor --path . --quit`
  and `godot --headless --xr-mode off --path . --script res://tests/run_tests.gd`.

---

## What is next

1. Fetch the 9 Freesound CC0 recordings (login required) and replace the
   placeholder WAVs; update `assets/audio/AUDIO_LICENSES.csv` with real URLs,
   authors and `verification_status = verified`.
2. Wire the lab connections listed above into `scripts/lab/lab_environment.gd`
   (pour/bubbling/break SFX, power-restore music, buttons, beaker sense sample,
   heat/stopcock haptics, W/S keyboard fallback).
3. Plug player/controller position into `update_heat_haptics` and rumble output
   (desktop `Input.set_vibration`; VR OpenXR vibration).
4. Plug `RigorStirringResistance` into the stirring hand display; expose the
   enable option and VR clamp.
5. In-engine QA pass on desktop + Android OpenXR; then commit, push, open PR.
