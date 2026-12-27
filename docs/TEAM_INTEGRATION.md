# Team integration contract

This document is the boundary between the XR/product workstream and the science workstream.

## Ownership

**XR/product workstream:**
- `scripts/app/`
- `scripts/catalog/`
- `scripts/lab/`
- `scripts/ui/`
- `scripts/xr/`
- `scenes/`
- `project.godot`, root UI, and product/build documentation

**Science workstream (Paarth):**
- `scripts/science/`
- `tests/science/`
- science-specific documentation and reference calculations

Avoid editing the same files. If a project setting or shared contract must change, coordinate it in one small commit.

## Required adapter

Create this file:

`res://scripts/science/science_adapter.gd`

It should extend `RefCounted` and implement:

```gdscript
extends RefCounted

func run_experiment(
    mission_id: StringName,
    parameters: Dictionary,
    prediction: Dictionary
) -> Dictionary:
    # Validate input, route to the appropriate model, and return a result.
    return {
        "status": "ok",
        "summary": "Human-readable, scientifically accurate result summary.",
        "metrics": {
            # Numeric values with documented units.
        },
        "assumptions": [],
        "model_version": "your-model-version"
    }
```

The UI loads the adapter only when that exact path exists. There is no autoload registration to coordinate. Return a dictionary; do not return a Node or scene. Keep the model layer independent of UI and XR nodes.

## Mission IDs and UI parameters

These IDs are stable API identifiers. The parameter IDs below are dictionary keys sent unchanged to the adapter. Values are numeric; the unit is metadata for the UI and must be honoured by the model.

| Mission ID | Parameter IDs |
|---|---|
| `pendulum` | `length_m`, `initial_angle_deg`, `gravity_m_s2` |
| `beam` | `span_m`, `load_n`, `youngs_modulus_gpa`, `second_moment_m4` |
| `reaction_landscape` | `activation_energy_kj_mol`, `reaction_enthalpy_kj_mol`, `reaction_progress` |
| `diffusion` | `diffusivity_m2_s`, `domain_length_m`, `initial_concentration`, `elapsed_s` |

The catalogue is the source of UI labels, slider ranges, defaults, and units. The adapter must independently validate required keys, finiteness, physical bounds, and units. Do not silently change a parameter's meaning or unit.

## Result contract

Required:
- `status`: `"ok"` or a stable error code.
- `summary`: a short learner-facing explanation.
- `metrics`: dictionary of numeric values with units documented in `assumptions` or a dedicated metadata field.

Recommended:
- `assumptions`: array of strings.
- `model_version`: stable version string.
- `series`: arrays of numeric `x`/`y` points for a plot.

The interface treats this object as data. It does not infer a missing unit or invent a result.

## Prediction

The HUD locks a learner's statement before the run and passes it as `prediction.statement`. The adapter may preserve it in the result/capsule; it must not mutate or replace the original prediction.

## Integration check

1. Add the adapter file without changing the UI scripts.
2. Run the Godot smoke tests.
3. Launch each mission; confirm parameter keys match the model schema.
4. Confirm missing/invalid inputs return a clear error result.
5. Confirm repeated identical parameters produce deterministic output when the model is defined as deterministic.
