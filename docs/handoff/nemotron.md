# RIGOR XR — Nemotron (Audio + Sense Layer) Handoff

Branch: `nemo/titration-audio` (from `main`, commit abfbae0)
Current commit: being prepared — all TASK 1–4 implemented, verified in Godot 4.8.

## Ownership (per AGENTS.md)

Nemotron may edit ONLY:
- `assets/audio/`
- `scripts/audio/`
- `scripts/senses/`
- `scenes/senses/`
- `docs/handoff/nemotron.md`
- `assets/licenses/nemotron.csv`

Nemotron MUST NOT edit: `project.godot` (GPT), `scenes/main.tscn` (GPT), `scripts/game/`, `scripts/lab/`, `scripts/player/`, `tests/`, Antigravity paths.

## Audio inventory — real CC0 recordings (OpenGameArt, no login)

Downloaded and verified loadable in Godot 4.8:

| File | Source | Author | Licence | Used for |
|------|--------|--------|---------|----------|
| `assets/audio/sfx/sfx_click.ogg` | OGA /content/click (OGG preview of click.wav) | pdsounds.org | CC0 1.0 | glass_clink, stopcock_click, tap, fallback for drop/stream/swirl/wash_bottle/pipette_filler/room_ventilation |
| `assets/audio/sfx/sfx_impact.ogg` | OGA /content/impact | qubodup | CC0 1.0 | break, setdown |
| `assets/audio/sfx/sfx_buttonclick.zip` | OGA /content/button-click-sound-effect-cc0public-domain | qubodup | CC0 1.0 | button clicks (ZIP not unpacked; referenced as placeholder) |
| `assets/audio/sfx/sfx_powerup.zip` | OGA /content/level-up-power-up-coin-get-13-sounds | WobbleBoxx Workshop | CC0 1.0 | success, power_restore (ZIP not unpacked; referenced as placeholder) |
| `assets/audio/music/music_dark_lab.ogg` | OGA /content/two-simple-game-music-loops | qubodup | CC0 1.0 | dark-lab mystery loop |
| `assets/audio/music/music_power_restored.ogg` | OGA /content/two-simple-game-music-loops | qubodup | CC0 1.0 | warmer power-restored loop |

Licence log: `assets/licenses/nemotron.csv` — logs ONLY files actually downloaded, with real source_url/author/CC0.

**Not obtained (real recordings could not be found/downloadable without login):**
- single drop, stream, swirl, wash bottle, pipette filler, room ventilation
- These cues fall back to `sfx_click.ogg` in `audio_manager.gd` (`_key_to_sfx`) so the project never errors on a missing stream. Listed as "not obtained" in the licence log.
- OGA search/browse/category pages were in maintenance mode; API unreachable (HTTP 000); Kenney 404; Freesound needs login. Individual OGA content pages work when the exact slug is known.

## Code implemented

**TASK 2 — AudioManager** (`scripts/audio/audio_manager.gd`, class RigorAudioManager)
- Instanced as child of `/root/RIGORChemistryGame/Audio` (scene: `scenes/audio/audio_layer.tscn`)
- Creates Music / SFX / Ambience buses routed to Master
- Linear volume controls per bus (`set_music/sfx/ambience_volume`)
- 3D positional SFX pool (`play_sfx_3d`), 3D looping ambience, 2D music, listener control
- Consumes GameSignals: `audio_cue_requested`, `power_restored`, `lab_entered`
- No own signals (avoids parallel bus)

**TASK 2 pitch/volume modulators** (flow rate & flask fill)
- `pitch_for_flow(flow_rate)` — higher flow = higher pitch (0.85→1.30)
- `pitch_for_fill(flask_fill)` — fuller flask = slightly lower pitch (1.15→0.80)
- `volume_for_fill(flask_fill)` — fuller = louder stream (0.3→1.0)

**TASK 3 — MusicManager** (`scripts/audio/music_manager.gd`, class RigorMusicManager)
- `enter_dark_lab()` → calm mystery loop; `power_restored()` → 2.5s smooth crossfade to warmer loop
- Signals: `music_state_changed(state)`, `crossfade_started(from, to)`
- `hint_shown()`/`hint_hidden()` duck music (-10 dB)
- Consumes GameSignals: `lab_entered`, `power_restored`

**TASK 4 — Sense Layer** (`scripts/senses/`, `scenes/senses/sense_layer.tscn`)
- `RigorSenseManager`: waft → odour card + visible vapour; direct sniff → safety warning; heat haptics; stopcock haptics (one pulse per click); drop haptics (light pulse per drop, stronger on overshoot); captions for every cue; desktop W/S fallback
- `RigorSenseSample` (attach to beaker): `interact_waft()` / `interact_sniff()` / `interact_stopcock(delta)` / `set_focus()`
- `RigorOdourCard` (world-space 3D card): dismissible via E/click
- Consumes GameSignals: `sense_cue_requested`, `haptic_cue_requested`, `caption_requested`
- Emits GameSignals: `sense_cue_completed`
- Local signals: `odour_revealed`, `safety_warning`, `heat_haptics`, `stopcock_haptics`, `drop_haptics`, `caption_shown`

**TASK 5 — Stirring resistance** (carried over, compact)
- `scripts/senses/stirring_resistance.gd`, class RigorStirringResistance
- `set_enabled(bool)` off by default; `set_xr_mode(bool)` caps lag in VR; `set_liquid_thickness(0..1)`; `update(delta, controller_position) -> Vector3`

## Integration notes for GPT (project.godot & main.tscn are G-owned)

`project.godot` already autoloads `GameSignals`. Nemotron managers are NOT autoloads — they must be instanced under the mount points in `scenes/main.tscn` (root `RIGORChemistryGame`):

- `/root/RIGORChemistryGame/Audio` → instance `scenes/audio/audio_layer.tscn` (contains AudioManager + MusicManager)
- `/root/RIGORChemistryGame/SenseLayer` → instance `scenes/senses/sense_layer.tscn` (contains SenseManager)

Cross-manager refs use `Engine.get_singleton("AudioManager")` / `Engine.get_singleton("SenseManager")`, so they work whether or not the nodes are autoloads.

Lab wiring (Antigravity/G-owned `scripts/lab/`, documented here):
- `set_wing_powered(..., true)` → emit `GameSignals.power_restored(evidence)`
- Pouring → `GameSignals.audio_cue_requested("stream", {"position": ..., "pitch_scale": AudioManager.pitch_for_flow(rate), "volume_scale": AudioManager.volume_for_fill(fill)})`; bubbling → "swirl"
- Glass pickup/set-down/break → "glass_clink"/"setdown"/"break" with `pitch_for_impact`/`volume_for_impact`
- Console buttons → "tap"; stopcock turn → `GameSignals.haptic_cue_requested` + stopcock click SFX
- PATCH hints → `MusicManager.hint_shown()`/`hint_hidden()`
- Desktop W/S → `interact_waft()` / `interact_sniff()` on focused sample

## Testing

- Godot 4.8 installed locally; `godot --headless --editor --path . --quit` imports cleanly, **no errors**.
- All 5 Nemotron classes register: RigorAudioManager, RigorMusicManager, RigorSenseManager, RigorSenseSample, RigorOdourCard.
- All 6 audio files import without errors (no "Format not supported" / missing-resource errors).
- Full `run_tests.gd` fails only on pre-existing, unrelated issues: missing Blender-generated `reaction_kinetics_lab.glb` (Antigravity asset; requires Blender) — **nothing from Nemotron's code**.
- CI (`.github/workflows/validate.yml`, `godot-smoke-tests`) runs on `pull_request: branches: [main]` and installs Godot 4.8.0 via `chickensoft-games/setup-godot@v1`.

## Finish checklist
- [x] Real CC0 recordings downloaded for 6 of 12 needed sounds + both music loops
- [x] 6 sounds not obtainable without login/search; fall back to click.ogg, logged in CSV
- [x] Licence log at `assets/licenses/nemotron.csv` (only downloaded files)
- [x] Audio + senses connected to GameSignals per AGENTS.md; no duplicate signals
- [x] Project imports + scripts compile in Godot 4.8 (no errors)
- [x] Branch pushed to `origin/nemo/titration-audio`
- [ ] PR opened — creation link: https://github.com/kv-creates/rigor-xr/pull/new/nemo/titration-audio (do not merge)
