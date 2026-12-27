# Integration contract

The XR product and science implementation are now integrated in this repository. The canonical science implementation is scripts/science/science_adapter.gd; avoid introducing a second source of truth.

## Science API

    func run_experiment(mission_id: StringName, parameters: Dictionary, prediction: Dictionary = {}) -> Dictionary

A successful result contains status = "ok", learner-facing summary, numeric metrics, explicit assumptions, stable model_version, and plot series. Invalid or unsupported requests return status = "error" with a reason. Never silently clamp invalid input or invent missing results.

## Stable mission IDs and parameter keys

- pendulum: length_m, initial_angle_deg, gravity_m_s2.
- beam: span_m, load_n, youngs_modulus_gpa, second_moment_m4.
- reaction_landscape: activation_energy_kj_mol, reaction_enthalpy_kj_mol, reaction_progress.
- diffusion: diffusivity_m2_s, domain_length_m, initial_concentration, elapsed_s.

## Capsule handover

Use RigorCapsuleManager.build_blind_protocol(). Blind protocol exports contain mission ID, parameter values, schema version, timestamp, and a note. They intentionally omit original prediction and result.

## Verification

Run the two Godot commands in README. Add an independent reference-value test whenever a scientific equation changes. Never replace the included experimental sensor CSV with generated or modified values.
