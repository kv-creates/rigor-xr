# GPT handoff — RIGOR XR / The Mystery Bottle

## Current task

Replace the previous reaction-kinetics experience with one hands-on volumetric analysis mission. Work is being done on branch gpt/titration, branched from main at a9a4deacb5a18b8c53a8112cb1b74bdc09272f19.

## Intended product state

The player enters the furnished analytical lab directly. The single mission determines unknown HCl concentration using 0.100 mol/L NaOH. Every mission action is a 3D world-object interaction. The UI is a read-only status HUD plus a pause/accessibility panel.

The procedure includes PPE, burette conditioning/filling/funnel removal, air-bubble flushing, eye-level meniscus readings, 25.0 mL pipetting with filler, phenolphthalein, rotating stopcock, swirling/dropwise endpoint, two concordant titres (≤0.10 mL), physical keypad result, unseen transfer diagnosis, waste sorting, glassware cleaning and local teacher report.

## Code layout

- scripts/science/titration_chemistry.gd: stoichiometry, actual-moles pH, dilution invariance, titrant/measurement effects.
- scripts/lab/lab_environment.gd: GPT runtime host and relay; imports furnished room via Antigravity subclass.
- scripts/lab/titration/: world props, procedure state, offline repair robot, read-only HUD and report export.
- scripts/game/: mission definition, game root and shared signals.
- scripts/ui/: accessibility-only pause panel.
- tests/run_tests.gd: chemistry and scene contract.
- tests/run_full_playthrough.gd: deterministic in-world interactions and transfer case.
- tests/capture_full_gameplay.gd: five screenshots from the running scene.
- .github/workflows/validate.yml: import, tests, screenshots and platform exports.
- docs/TITRATION_SPEC.md: node/signal/ownership contract.

## Agent ownership

- GPT: game, science, UI, tests, CI and product docs.
- Antigravity: scenes, models, textures, shaders and scripts/interaction/.
- Nemotron: audio and senses.

Keep Antigravity and Nemotron source folders stable unless a cross-agent contract change is coordinated. Stable interaction names and signal signatures are documented in docs/TITRATION_SPEC.md.

## Validation status

The work in this handoff has not yet been validated by the current branch's GitHub Actions run. Do not describe it as passing until the exact PR head has green import, unit, playthrough, capture and export jobs. No local Godot runtime or headset test is claimed.

## Resume checklist

1. Inspect the branch and newest PR head before editing.
2. Fix only real failures; do not relax test thresholds.
3. Verify all five gameplay PNGs are runtime captures from capture_full_gameplay.gd.
4. Update this handoff with exact CI run URL, tested commit SHA and merge SHA after success.
5. Merge only when required CI checks are green for the unchanged head.
