extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const CapsuleManagerScript = preload("res://scripts/core/capsule_manager.gd")
const HUDScript = preload("res://scripts/ui/experiment_hud.gd")
const ChartScript = preload("res://scripts/ui/experiment_chart.gd")

var _failures: Array[String] = []
var _passes := 0


func _init() -> void:
    _run.call_deferred()


func _run() -> void:
    _test_capsule_vulnerabilities()
    _test_science_input_fuzzing()
    _test_evidence_labeling_integrity()
    _test_hud_and_chart_edge_cases()

    print("\n--- EDGE & VULNERABILITY TEST SUMMARY ---")
    print("Passed: ", _passes)
    print("Failed: ", _failures.size())
    for f in _failures:
        printerr("  [FAIL] ", f)
    quit(0 if _failures.is_empty() else 1)


func _check(condition: bool, message: String) -> void:
    if condition:
        _passes += 1
    else:
        _failures.append(message)


func _test_capsule_vulnerabilities() -> void:
    # 1. Type confusion on schema_version
    var p_str_ver := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 1.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    p_str_ver["schema_version"] = "1"
    _check(not bool(CapsuleManagerScript.validate_protocol(p_str_ver).ok), "schema_version as string '1' must be rejected")

    var p_bool_ver := p_str_ver.duplicate(true)
    p_bool_ver["schema_version"] = true
    _check(not bool(CapsuleManagerScript.validate_protocol(p_bool_ver).ok), "schema_version as bool true must be rejected")

    var p_float_ver := p_str_ver.duplicate(true)
    p_float_ver["schema_version"] = 1.9
    _check(not bool(CapsuleManagerScript.validate_protocol(p_float_ver).ok), "schema_version as float 1.9 must be rejected")

    # 2. Blind protocol leaking prediction/result fields
    var p_leak := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 1.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    p_leak["prediction"] = {"statement": "leaked"}
    p_leak["result"] = {"status": "ok"}
    _check(not bool(CapsuleManagerScript.validate_protocol(p_leak).ok), "blind protocol containing leaked prediction/result must be rejected")

    # 3. Out-of-bounds parameter values inside capsule
    var p_oob := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 99999.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(not bool(CapsuleManagerScript.validate_protocol(p_oob).ok), "capsule with out-of-range length_m must be rejected")

    # 4. Missing required parameters in capsule
    var p_missing := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 1.0})
    _check(not bool(CapsuleManagerScript.validate_protocol(p_missing).ok), "capsule missing required parameters must be rejected")

    # 5. Unknown/injected parameter keys in capsule
    var p_extra := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 1.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81, "injected_key": 123})
    _check(not bool(CapsuleManagerScript.validate_protocol(p_extra).ok), "capsule with unknown parameter key must be rejected")

    # 6. Oversized JSON file DoS check
    var big_path := "user://rigor_oversized_test.json"
    var f := FileAccess.open(big_path, FileAccess.WRITE)
    if f != null:
        var chunk := " ".repeat(65536)
        for _i in range(20): # ~1.3 MB
            f.store_string(chunk)
        f.store_string("{}")
        f.close()
        var loaded := CapsuleManagerScript.load_protocol(big_path)
        _check(not bool(loaded.ok) and str(loaded.message).to_lower().contains("large"), "oversized capsule file must be rejected before parsing")
        DirAccess.remove_absolute(ProjectSettings.globalize_path(big_path))


func _test_science_input_fuzzing() -> void:
    var adapter := ScienceAdapterScript.new() as RigorScienceAdapter

    # Non-numeric string
    var r_str := adapter.run_experiment(&"pendulum", {"length_m": "abc", "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_str.get("status", "")) == "error", "string parameter 'abc' must return error status")

    # Bool parameter
    var r_bool := adapter.run_experiment(&"pendulum", {"length_m": true, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_bool.get("status", "")) == "error", "bool parameter must return error status")

    # Null parameter
    var r_null := adapter.run_experiment(&"pendulum", {"length_m": null, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_null.get("status", "")) == "error", "null parameter must return error status")

    # Array / Dictionary parameter
    var r_arr := adapter.run_experiment(&"pendulum", {"length_m": [1.0], "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_arr.get("status", "")) == "error", "array parameter must return error status")

    var r_dict := adapter.run_experiment(&"pendulum", {"length_m": {}, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_dict.get("status", "")) == "error", "dictionary parameter must return error status")

    # NaN / INF
    var r_nan := adapter.run_experiment(&"pendulum", {"length_m": NAN, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_nan.get("status", "")) == "error", "NAN parameter must return error status")

    var r_inf := adapter.run_experiment(&"pendulum", {"length_m": INF, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(r_inf.get("status", "")) == "error", "INF parameter must return error status")

    # Fractional discrete code
    var r_frac_piv := adapter.run_experiment(&"openflume_piv", {"gate_condition_code": 22.4})
    _check(str(r_frac_piv.get("status", "")) == "error", "fractional OpenFlume code 22.4 must be rejected")

    var r_frac_soc := adapter.run_experiment(&"battery_ocv", {"battery_index": 1.0, "conditioning_code": 0.0, "soc_percent": 80.4})
    _check(str(r_frac_soc.get("status", "")) == "error", "fractional battery SOC 80.4 must be rejected")

    # Negative/extreme diffusion edge (smallest valid values)
    var r_diff_min := adapter.run_experiment(&"diffusion", {
        "diffusivity_m2_s": 1e-12,
        "domain_length_m": 1e-6,
        "initial_concentration": 0.1,
        "elapsed_s": 0.1
    })
    _check(str(r_diff_min.get("status", "")) == "ok", "diffusion at lower valid bounds must succeed")


func _test_evidence_labeling_integrity() -> void:
    var adapter := ScienceAdapterScript.new() as RigorScienceAdapter

    var climate := adapter.run_experiment(&"climate_co2", {"baseline_year": 1959.0})
    _check(str(climate.series[0].get("evidence_type", "")) == "observed", "climate_co2 primary series must be tagged evidence_type='observed'")

    var quake := adapter.run_experiment(&"earthquake_catalog", {"start_year": 1900.0, "minimum_magnitude": 6.0})
    _check(str(quake.series[0].get("evidence_type", "")) == "catalogue", "earthquake_catalog primary series must be tagged evidence_type='catalogue'")

    var piv := adapter.run_experiment(&"openflume_piv", {"gate_condition_code": 22.0})
    _check(str(piv.series[0].get("evidence_type", "")) == "observed", "openflume_piv primary series must be tagged evidence_type='observed'")

    var chem := adapter.run_experiment(&"reaction_landscape", {"temperature_k": 1450.0})
    _check(str(chem.reference_series.get("evidence_type", "")) == "calculated", "reaction_landscape NIST table reference_series must be tagged evidence_type='calculated'")

    var beam := adapter.run_experiment(&"beam", {"span_m": 2.0, "load_n": 1000.0, "youngs_modulus_gpa": 200.0, "second_moment_m4": 0.0000667})
    _check(str(beam.reference_series.get("evidence_type", "")) == "observed", "beam cantilever reference_series must be tagged evidence_type='observed'")

    var diff := adapter.run_experiment(&"diffusion", {"diffusivity_m2_s": 1.7e-11, "domain_length_m": 0.0002, "initial_concentration": 1.0, "elapsed_s": 10.0})
    _check(str(diff.reference_series.get("evidence_type", "")) == "observed", "diffusion Alexa 647 reference_series must be tagged evidence_type='observed'")

    var pend := adapter.run_experiment(&"pendulum", {"length_m": 1.0, "initial_angle_deg": 35.0, "gravity_m_s2": 9.81})
    _check(str(pend.reference_series.get("evidence_type", "")) == "observed", "pendulum PASCO reference_series must be tagged evidence_type='observed'")


func _test_hud_and_chart_edge_cases() -> void:
    # Check OptionButton value label refresh on apply_blind_protocol
    var hud := HUDScript.new() as RigorExperimentHUD
    root.add_child(hud)
    hud.configure(MissionCatalogScript.get_by_id(&"battery_ocv"))
    var protocol := CapsuleManagerScript.build_blind_protocol(&"battery_ocv", {
        "battery_index": 3.0,
        "conditioning_code": 1.0,
        "soc_percent": 50.0
    })
    hud.apply_blind_protocol(protocol)
    var controls: Dictionary = hud.get("_parameter_controls")
    var soc_opt := controls["soc_percent"] as OptionButton
    var soc_container := soc_opt.get_parent()
    var soc_header := soc_container.get_child(0)
    var soc_val_label := soc_header.get_child(1) as Label
    _check(soc_val_label.text.begins_with("50"), "apply_blind_protocol must update OptionButton value label (got: " + soc_val_label.text + ")")

    # Check chart non-finite point safety (ensure no error when configured with NaN/INF)
    var chart := ChartScript.new() as RigorExperimentChart
    chart.configure([{"x_unit": "x", "y_unit": "y", "points": [{"x": 0.0, "y": NAN}, {"x": 1.0, "y": INF}]}])
    _check(chart != null, "chart accepts non-finite points safely")

    # Check integer count formatting (14477 should NOT be formatted as 1.4477e+04)
    var formatted_count := str(hud.call("_format_metric_value", 14477))
    _check(formatted_count == "14477", "integer metric 14477 should format cleanly without scientific notation (got: " + formatted_count + ")")

    # Long mission names must remain readable in the compact HUD header.
    hud.configure(MissionCatalogScript.get_by_id(&"reaction_landscape"))
    var chemistry_title := hud.find_child("MissionTitle", true, false) as Label
    _check(chemistry_title != null and chemistry_title.text == "Chemistry Wing", "Chemistry HUD must retain its complete mission title")

    # The longest world name must wrap across two lines instead of truncating.
    hud.configure(MissionCatalogScript.get_by_id(&"openflume_piv"))
    var flow_title := hud.find_child("MissionTitle", true, false) as Label
    _check(flow_title != null and flow_title.text == "Inspect measured water flow", "OpenFlume HUD must retain its complete mission title")
    _check(flow_title != null and flow_title.max_lines_visible == 2 and flow_title.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART, "Long mission titles must wrap instead of truncating")
    chart.free()
    hud.queue_free()
