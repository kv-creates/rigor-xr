# Mission and integration contract

The ScienceAdapter is the single source of quantitative results. It is independent of the renderer and headset runtime.

## Runtime interface

    func run_experiment(mission_id: StringName, parameters: Dictionary, prediction: Dictionary = {}) -> Dictionary

Successful result dictionary fields:
- status: "ok"
- summary: learner-facing result
- metrics: numeric calculated/source summaries, with units in key names where practical
- assumptions: source and model boundaries
- model_version: stable science module version
- series: calculated or selected main plot
- reference_series: separate source observations/table values; optional
- evidence_source: source attribution; optional
- visualization_events: source-derived event positions for the geoscience globe; optional

Invalid input returns status = "error" and a message. Do not clamp invalid input silently or fabricate missing observations.

## Mission IDs and parameters

- pendulum: length_m, initial_angle_deg, gravity_m_s2
- beam: span_m, load_n, youngs_modulus_gpa, second_moment_m4
- reaction_landscape: temperature_k
- diffusion: diffusivity_m2_s, domain_length_m, initial_concentration, elapsed_s
- climate_co2: baseline_year
- earthquake_catalog: start_year, minimum_magnitude
- openflume_piv: gate_condition_code (only the seven source codes)
- exoplanet_population: minimum_discovery_year, discovery_method_code, maximum_radius_earth, maximum_orbital_period_days
- battery_ocv: battery_index, conditioning_code (0 = charge, 1 = discharge), soc_percent (recorded source levels only)

## Data rule

Every source file and its licence/provenance README lives under data/experimental/. Do not create substitute measurements, synthetic traces, or synthetic physical coordinate axes. Where the CSV does not supply a coordinate (OpenFlume PIV), use row index only and label the limitation. NASA uses a dated PSCompPars snapshot, not a live query. Battery cell/SOC combinations must be checked against the actual CSV header; unavailable traces must be rejected.

## Blind replication

Use RigorCapsuleManager.build_blind_protocol(), save_protocol() and load_protocol(). A capsule must not include the original prediction/outcome. The science adapter validates imported parameters again.
