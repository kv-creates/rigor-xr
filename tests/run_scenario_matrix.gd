extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const CapsuleManagerScript = preload("res://scripts/core/capsule_manager.gd")

var _failures: Array[String] = []
var _passes := 0
var _scenarios_run := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    var adapter := ScienceAdapterScript.new() as RigorScienceAdapter

    _test_pendulum_scenarios(adapter)
    _test_beam_scenarios(adapter)
    _test_reaction_scenarios(adapter)
    _test_diffusion_scenarios(adapter)
    _test_climate_scenarios(adapter)
    _test_earthquake_scenarios(adapter)
    _test_openflume_scenarios(adapter)
    _test_exoplanet_scenarios(adapter)
    _test_battery_scenarios(adapter)
    _test_replication_workflow(adapter)

    print("\n--- MULTI-SCENARIO FUNCTIONAL TEST SUMMARY ---")
    print("Scenarios executed: ", _scenarios_run)
    print("Checks passed: ", _passes)
    print("Checks failed: ", _failures.size())
    for f in _failures:
        printerr("  [FAIL] ", f)
    quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
    if condition:
        _passes += 1
    else:
        _failures.append(message)


func _run_ok(adapter: RigorScienceAdapter, mission_id: StringName, label: String, params: Dictionary) -> Dictionary:
    _scenarios_run += 1
    var res := adapter.run_experiment(mission_id, params, {"statement": "Scenario test: " + label})
    _check(str(res.get("status", "")) == "ok", String(mission_id) + " [" + label + "] failed: " + str(res.get("summary", "")))
    if str(res.get("status", "")) == "ok":
        var proto := CapsuleManagerScript.build_blind_protocol(mission_id, params)
        var val := CapsuleManagerScript.validate_protocol(proto)
        _check(bool(val.get("ok", false)), String(mission_id) + " [" + label + "] capsule validation failed: " + str(val.get("message", "")))
    return res


func _test_pendulum_scenarios(adapter: RigorScienceAdapter) -> void:
    var low := _run_ok(adapter, &"pendulum", "min_small_angle_moon", {"length_m": 0.35, "initial_angle_deg": 5.0, "gravity_m_s2": 1.62})
    var mid := _run_ok(adapter, &"pendulum", "default_earth", {"length_m": 1.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    var high := _run_ok(adapter, &"pendulum", "max_large_angle_jupiter", {"length_m": 2.0, "initial_angle_deg": 85.0, "gravity_m_s2": 20.0})

    if low.status == "ok" and mid.status == "ok" and high.status == "ok":
        _check(float(high.metrics.approximation_error_percent) > float(mid.metrics.approximation_error_percent), "pendulum: larger angle must increase approximation error")
        _check(float(mid.metrics.approximation_error_percent) > float(low.metrics.approximation_error_percent), "pendulum: 35° error must exceed 5° error")
        _check(float(low.metrics.finite_amplitude_period_s) > float(low.metrics.small_angle_period_s), "pendulum: finite-amplitude period must exceed small-angle period")


func _test_beam_scenarios(adapter: RigorScienceAdapter) -> void:
    var stiff := _run_ok(adapter, &"beam", "short_stiff_light", {"span_m": 0.5, "load_n": 50.0, "youngs_modulus_gpa": 300.0, "second_moment_m4": 0.0002})
    var def := _run_ok(adapter, &"beam", "default_steel", {"span_m": 2.0, "load_n": 1000.0, "youngs_modulus_gpa": 200.0, "second_moment_m4": 0.0000667})
    var flex := _run_ok(adapter, &"beam", "long_soft_heavy", {"span_m": 5.0, "load_n": 5000.0, "youngs_modulus_gpa": 1.0, "second_moment_m4": 0.000001})

    if stiff.status == "ok" and def.status == "ok" and flex.status == "ok":
        _check(float(flex.metrics.midspan_deflection_mm) > float(def.metrics.midspan_deflection_mm), "beam: flexible scenario must deflect more than default")
        _check(float(def.metrics.midspan_deflection_mm) > float(stiff.metrics.midspan_deflection_mm), "beam: default must deflect more than stiff scenario")
        _check(is_equal_approx(float(def.metrics.maximum_bending_moment_Nm), 500.0), "beam: default max bending moment should be PL/4 = 500 N·m")


func _test_reaction_scenarios(adapter: RigorScienceAdapter) -> void:
    var cold := _run_ok(adapter, &"reaction_landscape", "min_1250K", {"temperature_k": 1250.0})
    var mid := _run_ok(adapter, &"reaction_landscape", "mid_1450K", {"temperature_k": 1450.0})
    var hot := _run_ok(adapter, &"reaction_landscape", "max_1650K", {"temperature_k": 1650.0})

    if cold.status == "ok" and mid.status == "ok" and hot.status == "ok":
        _check(float(hot.metrics.rate_constant_s_1) > float(mid.metrics.rate_constant_s_1), "reaction: rate constant must increase with temperature (1650 > 1450)")
        _check(float(mid.metrics.rate_constant_s_1) > float(cold.metrics.rate_constant_s_1), "reaction: rate constant must increase with temperature (1450 > 1250)")
        _check(str(hot.reference_series.get("evidence_type", "")) == "calculated", "reaction: NIST reference table must be tagged calculated")


func _test_diffusion_scenarios(adapter: RigorScienceAdapter) -> void:
    var slow := _run_ok(adapter, &"diffusion", "min_diffusivity_short_time", {"diffusivity_m2_s": 1e-12, "domain_length_m": 0.001, "initial_concentration": 0.5, "elapsed_s": 0.1})
    var mid := _run_ok(adapter, &"diffusion", "default_mid", {"diffusivity_m2_s": 1.7e-11, "domain_length_m": 0.0002, "initial_concentration": 1.0, "elapsed_s": 10.0})
    var fast := _run_ok(adapter, &"diffusion", "high_diffusivity_long_time", {"diffusivity_m2_s": 1e-8, "domain_length_m": 0.0001, "initial_concentration": 2.0, "elapsed_s": 120.0})

    if slow.status == "ok" and mid.status == "ok" and fast.status == "ok":
        _check(float(fast.metrics.diffusion_length_mm) > float(mid.metrics.diffusion_length_mm), "diffusion: fast scenario must have larger diffusion length")
        _check(float(mid.metrics.diffusion_length_mm) > float(slow.metrics.diffusion_length_mm), "diffusion: mid scenario must have larger diffusion length than slow")
        _check(is_equal_approx(float(fast.metrics.centre_concentration_relative), 1.0), "diffusion: fully mixed C0=2.0 should equilibrate near 1.0")


func _test_climate_scenarios(adapter: RigorScienceAdapter) -> void:
    var b1959 := _run_ok(adapter, &"climate_co2", "baseline_1959", {"baseline_year": 1959.0})
    var b1990 := _run_ok(adapter, &"climate_co2", "baseline_1990", {"baseline_year": 1990.0})
    var b2024 := _run_ok(adapter, &"climate_co2", "baseline_2024", {"baseline_year": 2024.0})

    if b1959.status == "ok" and b1990.status == "ok" and b2024.status == "ok":
        _check(float(b1959.metrics.absolute_change_ppm) > float(b1990.metrics.absolute_change_ppm), "climate: 1959→latest CO2 change must exceed 1990→latest")
        _check(float(b1990.metrics.absolute_change_ppm) > float(b2024.metrics.absolute_change_ppm), "climate: 1990→latest CO2 change must exceed 2024→latest")


func _test_earthquake_scenarios(adapter: RigorScienceAdapter) -> void:
    var all_m6 := _run_ok(adapter, &"earthquake_catalog", "1900_m6", {"start_year": 1900.0, "minimum_magnitude": 6.0})
    var recent_m7 := _run_ok(adapter, &"earthquake_catalog", "2000_m7", {"start_year": 2000.0, "minimum_magnitude": 7.0})
    var historic_m85 := _run_ok(adapter, &"earthquake_catalog", "1900_m8_5", {"start_year": 1900.0, "minimum_magnitude": 8.5})

    if all_m6.status == "ok" and recent_m7.status == "ok" and historic_m85.status == "ok":
        _check(int(all_m6.metrics.event_count) > int(recent_m7.metrics.event_count), "quake: broader window must have more events")
        _check(int(recent_m7.metrics.event_count) > int(historic_m85.metrics.event_count), "quake: M7+ since 2000 must exceed M8.5+ since 1900")
        _check(float(historic_m85.metrics.largest_event_magnitude) >= 9.0, "quake: largest recorded event should be M9.0+")


func _test_openflume_scenarios(adapter: RigorScienceAdapter) -> void:
    var codes := [9, 13, 17, 22, 27, 33, 40]
    for code in codes:
        var res := _run_ok(adapter, &"openflume_piv", "code_" + str(code), {"gate_condition_code": float(code)})
        if res.status == "ok":
            _check(int(res.metrics.measured_profile_samples) == 58, "openflume: code " + str(code) + " must have 58 samples")
            _check(str(res.series[0].get("evidence_type", "")) == "observed", "openflume: code " + str(code) + " must be tagged observed")


func _test_exoplanet_scenarios(adapter: RigorScienceAdapter) -> void:
    var all_planets := _run_ok(adapter, &"exoplanet_population", "all_methods", {
        "minimum_discovery_year": 1992.0,
        "discovery_method_code": 0.0,
        "maximum_radius_earth": 50.0,
        "maximum_orbital_period_days": 36500.0
    })
    var transit_small := _run_ok(adapter, &"exoplanet_population", "transit_small_recent", {
        "minimum_discovery_year": 2015.0,
        "discovery_method_code": 1.0,
        "maximum_radius_earth": 4.0,
        "maximum_orbital_period_days": 100.0
    })
    var rv_giants := _run_ok(adapter, &"exoplanet_population", "radial_velocity_all", {
        "minimum_discovery_year": 1995.0,
        "discovery_method_code": 2.0,
        "maximum_radius_earth": 50.0,
        "maximum_orbital_period_days": 36500.0
    })
    var ttv := _run_ok(adapter, &"exoplanet_population", "ttv_all", {
        "minimum_discovery_year": 2000.0,
        "discovery_method_code": 5.0,
        "maximum_radius_earth": 50.0,
        "maximum_orbital_period_days": 36500.0
    })

    if all_planets.status == "ok" and transit_small.status == "ok" and rv_giants.status == "ok":
        _check(int(all_planets.metrics.filtered_planet_count) > int(transit_small.metrics.filtered_planet_count), "exoplanet: all methods must exceed filtered transit subset")
        _check(int(all_planets.metrics.filtered_planet_count) > int(rv_giants.metrics.filtered_planet_count), "exoplanet: all methods must exceed radial velocity subset")
        _check(str(transit_small.metrics.discovery_method_filter) == "Transit", "exoplanet: method filter label should be Transit")
    if ttv.status == "ok":
        _check(int(ttv.metrics.filtered_planet_count) >= 2, "exoplanet: TTV subset should return valid planets")


func _test_battery_scenarios(adapter: RigorScienceAdapter) -> void:
    # Test all 30 real measured traces across all 8 cells and 6 chemistries
    var valid_cases := [
        # BATT_001 APR LiFePO4
        {"name": "APR_charge_20", "b": 1.0, "c": 0.0, "s": 20.0},
        {"name": "APR_charge_40", "b": 1.0, "c": 0.0, "s": 40.0},
        {"name": "APR_charge_50", "b": 1.0, "c": 0.0, "s": 50.0},
        {"name": "APR_charge_60", "b": 1.0, "c": 0.0, "s": 60.0},
        {"name": "APR_charge_80", "b": 1.0, "c": 0.0, "s": 80.0},
        {"name": "APR_charge_100", "b": 1.0, "c": 0.0, "s": 100.0},
        {"name": "APR_discharge_0", "b": 1.0, "c": 1.0, "s": 0.0},
        {"name": "APR_discharge_20", "b": 1.0, "c": 1.0, "s": 20.0},
        {"name": "APR_discharge_40", "b": 1.0, "c": 1.0, "s": 40.0},
        {"name": "APR_discharge_50", "b": 1.0, "c": 1.0, "s": 50.0},
        {"name": "APR_discharge_60", "b": 1.0, "c": 1.0, "s": 60.0},
        {"name": "APR_discharge_80", "b": 1.0, "c": 1.0, "s": 80.0},
        # BATT_002 BSE LiFePO4
        {"name": "BSE_charge_50", "b": 2.0, "c": 0.0, "s": 50.0},
        {"name": "BSE_charge_60", "b": 2.0, "c": 0.0, "s": 60.0},
        {"name": "BSE_charge_100", "b": 2.0, "c": 0.0, "s": 100.0},
        {"name": "BSE_discharge_0", "b": 2.0, "c": 1.0, "s": 0.0},
        {"name": "BSE_discharge_50", "b": 2.0, "c": 1.0, "s": 50.0},
        {"name": "BSE_discharge_60", "b": 2.0, "c": 1.0, "s": 60.0},
        # BATT_003–008 (charge 100%, discharge 0%)
        {"name": "SG_charge_100", "b": 3.0, "c": 0.0, "s": 100.0},
        {"name": "SG_discharge_0", "b": 3.0, "c": 1.0, "s": 0.0},
        {"name": "LG_charge_100", "b": 4.0, "c": 0.0, "s": 100.0},
        {"name": "LG_discharge_0", "b": 4.0, "c": 1.0, "s": 0.0},
        {"name": "OEM_charge_100", "b": 5.0, "c": 0.0, "s": 100.0},
        {"name": "OEM_discharge_0", "b": 5.0, "c": 1.0, "s": 0.0},
        {"name": "LI_charge_100", "b": 6.0, "c": 0.0, "s": 100.0},
        {"name": "LI_discharge_0", "b": 6.0, "c": 1.0, "s": 0.0},
        {"name": "AR_charge_100", "b": 7.0, "c": 0.0, "s": 100.0},
        {"name": "AR_discharge_0", "b": 7.0, "c": 1.0, "s": 0.0},
        {"name": "AU_charge_100", "b": 8.0, "c": 0.0, "s": 100.0},
        {"name": "AU_discharge_0", "b": 8.0, "c": 1.0, "s": 0.0},
    ]
    for c in valid_cases:
        var params := {"battery_index": c.b, "conditioning_code": c.c, "soc_percent": c.s}
        var res := _run_ok(adapter, &"battery_ocv", c.name, params)
        if res.status == "ok":
            _check(int(res.metrics.source_samples) == 1441, "battery " + c.name + " must have 1441 source samples")
            _check(str(res.series[0].get("evidence_type", "")) == "observed", "battery " + c.name + " must be tagged observed")

    # Confirm genuinely missing SOC combinations are rejected (never fabricated)
    var missing_cases := [
        {"name": "APR_charge_0", "b": 1.0, "c": 0.0, "s": 0.0},
        {"name": "APR_discharge_100", "b": 1.0, "c": 1.0, "s": 100.0},
        {"name": "SG_charge_50", "b": 3.0, "c": 0.0, "s": 50.0},
    ]
    for m in missing_cases:
        _scenarios_run += 1
        var missing_res := adapter.run_experiment(&"battery_ocv", {"battery_index": m.b, "conditioning_code": m.c, "soc_percent": m.s})
        _check(str(missing_res.get("status", "")) == "error", "battery: missing SOC combination (" + m.name + ") must be rejected cleanly")


func _test_replication_workflow(adapter: RigorScienceAdapter) -> void:
    var params := {"span_m": 2.5, "load_n": 1500.0, "youngs_modulus_gpa": 110.0, "second_moment_m4": 0.00004}
    var orig := adapter.run_experiment(&"beam", params, {"statement": "original"})
    var proto := CapsuleManagerScript.build_blind_protocol(&"beam", params)
    var path := "user://rigor_matrix_replication_test.json"
    var saved := CapsuleManagerScript.save_protocol(path, proto)
    _check(bool(saved.ok), "replication: save blind protocol failed")
    var loaded := CapsuleManagerScript.load_protocol(path)
    _check(bool(loaded.ok), "replication: load blind protocol failed")
    var replica := adapter.run_experiment(&"beam", loaded.protocol.parameters, {"statement": "independent replica"})
    var cmp := CapsuleManagerScript.compare_results(orig, replica, 0.001)
    _check(bool(cmp.ok) and bool(cmp.within_tolerance), "replication: identical parameters must replicate within 0.1%")
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
