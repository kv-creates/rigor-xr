extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const CapsuleManagerScript = preload("res://scripts/core/capsule_manager.gd")
const LearningProgressScript = preload("res://scripts/core/learning_progress.gd")
const ScenarioLibraryScript = preload("res://scripts/catalog/scenario_library.gd")
const DATASET_PATH := "res://data/experimental/pendulum/len1_cond1_1.csv"
const BEAM_DATASET_PATH := "res://data/experimental/beam/cantilever_acceleration_downsampled.csv"
const FLUME_DATASET_PATH := "res://data/experimental/hydraulics/openflume_piv_speed_profiles.csv"
const NOAA_MLO_PATH := "res://data/experimental/environment/noaa_mlo_monthly_co2.csv"
const NOAA_GLOBAL_PATH := "res://data/experimental/environment/noaa_global_monthly_co2.csv"
const EARTHQUAKE_PATH := "res://data/experimental/geoscience/usgs_world_m6_plus_since_1900.csv"

var _failure_count := 0


func _init() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_mission_catalog()
    _test_editor_import_safety()
    _test_science_models()
    _test_scenario_matrix()
    _test_experimental_dataset()
    _test_capsule_contract()
    await _test_application_flow()
    if _failure_count > 0:
        push_error("RIGOR XR tests failed: " + str(_failure_count) + " check(s).")
        quit(1)
        return
    print("RIGOR XR tests: PASS (curated learning worlds, three-question assessment evidence, analytical model checks, bundled research assets, blind setup round-trip, app boot, XR rig, interactive 3D challenges and return navigation).")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failure_count += 1
        push_error(message)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
    _check(absf(actual - expected) <= tolerance, message + " | actual=" + str(actual) + " expected=" + str(expected))


func _test_editor_import_safety() -> void:
    var multithreaded_import := bool(ProjectSettings.get_setting("editor/import/use_multiple_threads", true))
    _check(not multithreaded_import, "Editor resource imports must remain single-threaded until the pinned Godot CSV importer race is resolved.")


func _test_mission_catalog() -> void:
    var missions: Array = MissionCatalogScript.get_all()
    _check(missions.size() == 10, "The student-facing catalogue should contain ten curated multidisciplinary science worlds.")
    var seen_ids: Dictionary = {}
    for mission in missions:
        _check(mission.is_valid(), "Mission definition failed validation: " + String(mission.mission_id))
        _check(not seen_ids.has(mission.mission_id), "Duplicate mission ID: " + String(mission.mission_id))
        seen_ids[mission.mission_id] = true
        for parameter: Dictionary in mission.parameters:
            var minimum := float(parameter.get("min", 0.0))
            var maximum := float(parameter.get("max", 0.0))
            var default_value := float(parameter.get("default", minimum))
            _check(maximum > minimum, "Parameter max must exceed min.")
            _check(default_value >= minimum and default_value <= maximum, "Parameter default is outside its range.")
            _check(float(parameter.get("step", 0.0)) > 0.0, "Parameter step must be positive.")


func _test_science_models() -> void:
    var science := ScienceAdapterScript.new() as RigorScienceAdapter
    var pendulum_parameters := {"length_m": 1.0, "initial_angle_deg": 5.0, "gravity_m_s2": 9.80665}
    var pendulum := science.run_experiment(&"pendulum", pendulum_parameters)
    _check(pendulum.status == "ok", "Pendulum model should complete.")
    _near(float(pendulum.metrics.finite_amplitude_period_s), 2.006, 0.002, "Pendulum period should approach small-angle limit.")
    _check(pendulum.series[0].points.size() == 361, "Pendulum RK4 trajectory should have 361 points.")
    var pendulum_repeat := science.run_experiment(&"pendulum", pendulum_parameters)
    _near(float(pendulum_repeat.metrics.finite_amplitude_period_s), float(pendulum.metrics.finite_amplitude_period_s), 1e-12, "Pendulum model must be deterministic.")

    var beam := science.run_experiment(&"beam", {"span_m": 2.0, "load_n": 1000.0, "youngs_modulus_gpa": 200.0, "second_moment_m4": 0.0000667})
    _check(beam.status == "ok", "Beam model should complete.")
    var beam_expected := 1000.0 * pow(2.0, 3.0) / (48.0 * 200e9 * 0.0000667) * 1000.0
    _near(float(beam.metrics.midspan_deflection_mm), beam_expected, 1e-10, "Beam formula must match Euler-Bernoulli reference.")

    var chemistry := science.run_experiment(&"reaction_landscape", {"temperature_k": 1450.0})
    _check(chemistry.status == "ok", "NIST-backed reaction kinetics model should complete.")
    var chemistry_expected := 2.8e14 * exp(-309049.0 / (8.314462618 * 1450.0))
    _near(float(chemistry.metrics.rate_constant_s_1), chemistry_expected, 1e-22, "Arrhenius rate must match the NIST source expression.")
    _check(chemistry.reference_series.points.size() == 17, "NIST acetaldehyde rate table should contain all 17 source values.")
    _check(str(chemistry.reference_series.label).contains("NIST"), "Chemistry reference trace must retain source attribution.")

    var diffusion := science.run_experiment(&"diffusion", {"diffusivity_m2_s": 0.000000000017, "domain_length_m": 0.0002, "initial_concentration": 1.0, "elapsed_s": 10.0})
    _check(diffusion.status == "ok", "Diffusion model should complete.")
    _near(float(diffusion.metrics.initial_mean_concentration_relative), 0.5, 1e-12, "No-flux diffusion mean must remain conserved.")
    _check(diffusion.series[0].points.size() == 101, "Diffusion profile should expose 101 spatial samples.")

    _check(beam.reference_series.points.size() == 14720, "Separate measured cantilever trace should supply 14,720 plotted points.")
    _check(diffusion.reference_series.points.size() == 3, "Published Alexa 647 diffusion reference should contain three measured coefficients.")
    _near(float(diffusion.reference_series.points[0].y), 53.0, 1e-12, "Alexa 647 coefficient at 50 wt% glycerol must match the published table.")
    _near(float(diffusion.reference_series.points[0].y_error), 3.0, 1e-12, "Published diffusion standard deviation must be preserved.")

    var climate := science.run_experiment(&"climate_co2", {"baseline_year": 1959.0})
    _check(climate.status == "ok", "NOAA CO₂ observations should load and analyse.")
    _check(int(climate.metrics.baseline_year) == 1959, "Selected climate baseline year should be retained.")
    _check(float(climate.metrics.latest_mlo_ppm) > 420.0, "Latest NOAA Mauna Loa concentration should exceed 420 ppm.")
    _check(climate.series[0].points.size() > 800, "NOAA Mauna Loa record should contain over 800 valid monthly observations.")
    _check(climate.reference_series.points.size() > 500, "NOAA global series should contain over 500 valid monthly observations.")
    _check(climate.additional_series.size() == 1, "NOAA processed trend should be a third separate chart series.")
    _check(climate.additional_series[0].points.size() > 800, "NOAA deseasonalized trend should preserve valid monthly points.")

    var earthquake := science.run_experiment(&"earthquake_catalog", {"start_year": 1900.0, "minimum_magnitude": 7.0})
    _check(earthquake.status == "ok", "USGS ComCat-derived earthquake catalogue should load and filter.")
    var full_earthquake_catalogue := science.run_experiment(&"earthquake_catalog", {"start_year": 1900.0, "minimum_magnitude": 6.0})
    _check(full_earthquake_catalogue.status == "ok", "Full M6+ catalogue should load.")
    _check(int(full_earthquake_catalogue.metrics.event_count) == 14477, "USGS snapshot must retain exactly 14,477 M6+ source events.")
    _check(int(earthquake.metrics.event_count) > 0, "Earthquake filter should return real catalogue events.")
    _check(earthquake.visualization_events.size() > 0, "Earthquake globe should receive real event markers.")
    _check(float(earthquake.metrics.largest_event_magnitude) >= 7.0, "Earthquake magnitude threshold must be applied.")

    var hydraulics := science.run_experiment(&"openflume_piv", {"gate_condition_code": 22.0})
    _check(hydraulics.status == "ok", "OpenFlume PIV profile should load from source CSV.")
    _check(hydraulics.series[0].points.size() == 58, "OpenFlume condition 22 must contain 58 measured rows.")
    _near(float(hydraulics.series[0].points[0].y), 23.592995435339, 1e-10, "OpenFlume first measured velocity must be preserved.")
    _near(float(hydraulics.series[0].points[0].y_error), 0.598576912102224, 1e-10, "OpenFlume first standard deviation must be preserved.")
    var invalid_flume_condition := science.run_experiment(&"openflume_piv", {"gate_condition_code": 20.0})
    _check(invalid_flume_condition.status == "error", "Unsupported OpenFlume condition codes must be rejected.")
    var exoplanets := science.run_experiment(&"exoplanet_population", {
        "minimum_discovery_year": 1992.0,
        "discovery_method_code": 0.0,
        "maximum_radius_earth": 50.0,
        "maximum_orbital_period_days": 36500.0
    })
    _check(exoplanets.status == "ok", "NASA Exoplanet Archive catalogue should load and filter.")
    _check(int(exoplanets.metrics.source_catalogue_rows) == 6451, "NASA snapshot must contain 6,451 confirmed-planet rows.")
    _check(int(exoplanets.metrics.filtered_planet_count) > 5000, "NASA population filter should preserve thousands of complete measured planet records.")
    _check(exoplanets.series[0].style == "scatter", "NASA catalogue radii and periods should render as a scatter plot.")
    _check(exoplanets.series[0].points.size() > 5000, "Exoplanet scatter should include the valid filtered source catalogue.")
    _check(exoplanets.additional_series[0].points.size() > 25, "Exoplanet discovery counts should cover the source observation years.")
    _check(exoplanets.visualization_planets.size() >= 3, "3D exoplanet atlas should receive multiple real catalogue planet records.")
    var transit_exoplanets := science.run_experiment(&"exoplanet_population", {
        "minimum_discovery_year": 1992.0,
        "discovery_method_code": 1.0,
        "maximum_radius_earth": 50.0,
        "maximum_orbital_period_days": 36500.0
    })
    _check(transit_exoplanets.status == "ok", "Transit-only exoplanet filter should return archive records.")
    _check(int(transit_exoplanets.metrics.filtered_planet_count) < int(exoplanets.metrics.filtered_planet_count), "Discovery-method filter should reduce the NASA catalogue population.")

    var monsoon_defaults := {
        "rainfall_mm": 120.0,
        "storm_duration_h": 3.0,
        "impervious_pct": 72.0,
        "green_infrastructure_pct": 18.0,
        "soil_infiltration_mm_h": 18.0,
        "detention_storage_m3": 250.0,
        "drainage_capacity_m3_h": 200.0
    }
    var monsoon_baseline := science.run_experiment(&"monsoon_city", monsoon_defaults.merged({"green_infrastructure_pct": 0.0, "detention_storage_m3": 0.0}, true))
    var monsoon_design := science.run_experiment(&"monsoon_city", monsoon_defaults)
    _check(monsoon_baseline.status == "ok" and monsoon_design.status == "ok", "MONSOON CITY should calculate baseline and intervention water balances.")
    _check(float(monsoon_design.metrics.generated_runoff_m3) < float(monsoon_baseline.metrics.generated_runoff_m3), "Green infrastructure conversion should reduce modelled generated runoff in the default scenario.")
    _check(float(monsoon_design.metrics.overflow_volume_m3) <= float(monsoon_baseline.metrics.overflow_volume_m3), "Added detention should not increase modelled event overflow.")
    _check(float(monsoon_design.metrics.detention_used_m3) <= float(monsoon_design.metrics.detention_storage_m3), "Modelled detention use must never exceed installed capacity.")
    var rainfall_balance := float(monsoon_design.metrics.rainfall_volume_m3)
    var accounted_balance := float(monsoon_design.metrics.generated_runoff_m3) + float(monsoon_design.metrics.infiltrated_volume_m3) + float(monsoon_design.metrics.other_surface_retention_m3)
    _check(absf(rainfall_balance - accounted_balance) < 0.001, "The catchment's rainfall, infiltration, runoff and surface-retention terms must close the event water balance.")
    _check(float(monsoon_design.metrics.detention_fill_fraction) > 0.0, "The default storm should visibly use some detention volume.")
    _check(float(monsoon_baseline.metrics.overflow_volume_m3) > float(monsoon_design.metrics.overflow_volume_m3), "The intervention should reduce default modelled overflow relative to the baseline.")
    _check(monsoon_design.assumptions.size() >= 5 and str(monsoon_design.evidence_source).contains("schematic"), "MONSOON CITY must disclose model assumptions and schematic provenance.")
    _check(monsoon_design.series.size() == 1 and monsoon_design.series[0].style == "bar", "MONSOON CITY should use categorical water-balance bars rather than a misleading line between unrelated quantities.")
    _check(monsoon_design.series[0].points.size() == 3 and str(monsoon_design.series[0].points[0].label) == "Infiltrated" and str(monsoon_design.series[0].points[1].label) == "Runoff", "Water-balance chart categories should be explicitly named.")
    _check(float(monsoon_design.series[0].y_max) == float(monsoon_design.reference_series.y_max), "Intervention and baseline charts must use the same vertical scale.")
    var baseline_balance := float(monsoon_baseline.metrics.infiltrated_volume_m3) + float(monsoon_baseline.metrics.generated_runoff_m3) + float(monsoon_baseline.metrics.other_surface_retention_m3)
    _check(absf(float(monsoon_baseline.metrics.rainfall_volume_m3) - baseline_balance) < 0.001, "The baseline water balance must also close.")
    var invalid_monsoon := science.run_experiment(&"monsoon_city", monsoon_defaults.merged({"green_infrastructure_pct": 80.0}, true))
    _check(invalid_monsoon.status == "error", "MONSOON CITY must reject green infrastructure area above impervious site coverage.")

    var battery := science.run_experiment(&"battery_ocv", {
        "battery_index": 1.0,
        "conditioning_code": 0.0,
        "soc_percent": 80.0
    })
    _check(battery.status == "ok", "Measured battery OCV relaxation trace should load.")
    _check(battery.series[0].points.size() == 1441, "Battery source trace should preserve all 1,441 one-minute measurements.")
    _check(battery.reference_series.points.size() == 1441, "Matching opposite-conditioning battery trace should be shown separately.")
    _check(str(battery.metrics.chemistry) == "LiFePO4", "Battery cell chemistry must match source metadata.")
    _near(float(battery.metrics.source_sampling_interval_minutes), 1.0, 1e-12, "Battery source sampling interval should remain one minute.")
    _near(float(battery.metrics.ocv_after_24h_V), float(battery.series[0].points.back().y), 1e-12, "24-hour OCV metric must be read from the final measured source row.")
    for cell_index in range(1, 9):
        var cell_result := science.run_experiment(&"battery_ocv", {
            "battery_index": float(cell_index),
            "conditioning_code": 0.0,
            "soc_percent": 100.0
        })
        _check(cell_result.status == "ok", "Full-charge source trace must load for battery index " + str(cell_index))
        if cell_result.status == "ok":
            _check(cell_result.series[0].points.size() == 1441, "Every cell trace should preserve 1,441 source rows.")
            _check(not str(cell_result.metrics.chemistry).is_empty(), "Every measured cell should retain its source chemistry label.")

    var nimh_battery := science.run_experiment(&"battery_ocv", {
        "battery_index": 8.0,
        "conditioning_code": 0.0,
        "soc_percent": 100.0
    })
    _check(nimh_battery.status == "ok", "NiMH full-charge source trace should load.")
    _check(str(nimh_battery.metrics.chemistry) == "NiMH", "NiMH source metadata should not be confused with lithium-ion chemistry.")
    var unavailable_battery_soc := science.run_experiment(&"battery_ocv", {
        "battery_index": 1.0,
        "conditioning_code": 0.0,
        "soc_percent": 0.0
    })
    _check(unavailable_battery_soc.status == "error", "Unavailable battery/SOC combinations must be rejected, never interpolated.")
    var invalid := science.run_experiment(&"beam", {"span_m": -1.0})
    _check(invalid.status == "error", "Invalid physical parameters must be rejected.")
    var unknown := science.run_experiment(&"unknown", {})
    _check(unknown.status == "error", "Unknown mission IDs must be rejected.")
    var non_finite := science.run_experiment(&"pendulum", {"length_m": INF, "initial_angle_deg": 20.0, "gravity_m_s2": 9.81})
    _check(non_finite.status == "error", "Non-finite inputs must be rejected.")


func _test_scenario_matrix() -> void:
    var science := ScienceAdapterScript.new() as RigorScienceAdapter
    var total_scenarios := 0
    for mission: RigorMissionDefinition in MissionCatalogScript.get_all():
        var scenarios: Array[Dictionary] = ScenarioLibraryScript.get_scenarios(mission.mission_id)
        _check(scenarios.size() >= 2, "Every mission needs multiple guided scenarios: " + String(mission.mission_id))
        for scenario: Dictionary in scenarios:
            var parameters: Dictionary = scenario.get("parameters", {})
            _check(not parameters.is_empty(), "Scenario needs a populated parameter set: " + str(scenario.get("title", "")))
            var result := science.run_experiment(mission.mission_id, parameters)
            _check(str(result.get("status", "")) == "ok", "Scenario must execute in the real science adapter: " + String(mission.mission_id) + " / " + str(scenario.get("title", "")) + " / " + str(result.get("summary", "")))
            for parameter: Dictionary in mission.parameters:
                var parameter_id := str(parameter.get("id", ""))
                _check(parameters.has(parameter_id), "Scenario is missing parameter " + parameter_id + " for " + String(mission.mission_id))
                if parameters.has(parameter_id):
                    var value := float(parameters[parameter_id])
                    _check(value >= float(parameter.get("min", -INF)) and value <= float(parameter.get("max", INF)), "Scenario value is outside the documented bounds: " + String(mission.mission_id) + " / " + parameter_id)
            total_scenarios += 1
    _check(total_scenarios >= 30, "RIGOR should offer multiple genuinely executable scenarios across all ten learning worlds.")


func _test_experimental_dataset() -> void:
    _check(FileAccess.file_exists(DATASET_PATH), "Bundled pendulum sensor dataset is missing.")
    var file := FileAccess.open(DATASET_PATH, FileAccess.READ)
    if file == null:
        _check(false, "Could not open pendulum sensor dataset.")
        return
    var line_count := 0
    var peak_count := 0
    while not file.eof_reached():
        var line := file.get_line().strip_edges()
        if line.is_empty():
            continue
        line_count += 1
        if line_count > 1:
            var columns := line.split(",")
            if columns.size() >= 4 and columns[3] == "1":
                peak_count += 1
    file.close()
    _check(line_count == 6001, "Expected header plus exactly 6,000 measured pendulum rows; got " + str(line_count))
    _check(peak_count == 115, "Unexpected pendulum peak-marker count; got " + str(peak_count))
    _check(_count_nonempty_lines(BEAM_DATASET_PATH) == 29441, "Cantilever source must contain a header plus 29,440 measurements.")
    _check(_count_nonempty_lines(FLUME_DATASET_PATH) == 407, "OpenFlume source must contain a header plus 406 PIV measurements.")
    _check(_count_nonempty_lines(NOAA_MLO_PATH) == 826, "NOAA MLO source row count must match the saved source snapshot.")
    _check(_count_nonempty_lines(NOAA_GLOBAL_PATH) == 574, "NOAA global source row count must match the saved source snapshot.")
    _check(_count_nonempty_lines(EARTHQUAKE_PATH) == 14478, "USGS catalogue must contain a header plus 14,477 event rows.")
    _check(_count_nonempty_lines("res://data/experimental/chemistry/nist_2008_bentz_striebel_rate_table.csv") == 18, "NIST acetaldehyde table must contain 17 source values plus header.")
    _check(_count_nonempty_lines("res://data/experimental/diffusion/measured_alexa647_coefficients.csv") == 4, "Alexa 647 table must contain three measurements plus header.")
    _check(_count_nonempty_lines("res://data/experimental/astronomy/nasa_pscomppars_2026-11-03.csv") == 6452, "NASA PSCompPars snapshot must contain a header plus 6,451 source planets.")
    var expected_battery_columns := {
        "charge_apr": ["BATT_001_OCV_V_20-SOC", "BATT_001_OCV_V_40-SOC", "BATT_001_OCV_V_50-SOC", "BATT_001_OCV_V_60-SOC", "BATT_001_OCV_V_80-SOC", "BATT_001_OCV_V_100-SOC"],
        "discharge_apr": ["BATT_001_OCV_V_00-SOC", "BATT_001_OCV_V_20-SOC", "BATT_001_OCV_V_40-SOC", "BATT_001_OCV_V_50-SOC", "BATT_001_OCV_V_60-SOC", "BATT_001_OCV_V_80-SOC"],
        "charge_bse": ["BATT_002_OCV_V_50-SOC", "BATT_002_OCV_V_60-SOC", "BATT_002_OCV_V_100-SOC"],
        "discharge_bse": ["BATT_002_OCV_V_00-SOC", "BATT_002_OCV_V_50-SOC", "BATT_002_OCV_V_60-SOC"],
        "charge_sg": ["BATT_003_OCV_V_100-SOC"], "discharge_sg": ["BATT_003_OCV_V_00-SOC"],
        "charge_lg": ["BATT_004_OCV_V_100-SOC"], "discharge_lg": ["BATT_004_OCV_V_00-SOC"],
        "charge_oem": ["BATT_005_OCV_V_100-SOC"], "discharge_oem": ["BATT_005_OCV_V_00-SOC"],
        "charge_li": ["BATT_006_OCV_V_100-SOC"], "discharge_li": ["BATT_006_OCV_V_00-SOC"],
        "charge_ar": ["BATT_007_OCV_V_100-SOC"], "discharge_ar": ["BATT_007_OCV_V_00-SOC"],
        "charge_au": ["BATT_008_OCV_V_100-SOC"], "discharge_au": ["BATT_008_OCV_V_00-SOC"]
    }
    var verified_battery_traces := 0
    for source_key: String in expected_battery_columns:
        var source_path := "res://data/experimental/electrochemistry/ocv_relaxation_24h__24h_" + source_key + ".csv"
        var source_file := FileAccess.open(source_path, FileAccess.READ)
        if source_file == null:
            _check(false, "Could not open battery source columns: " + source_path)
            continue
        var source_headers := source_file.get_csv_line()
        source_file.close()
        for expected_column: String in expected_battery_columns[source_key]:
            verified_battery_traces += 1
            _check(source_headers.has(expected_column), "Battery source header missing recorded trace " + expected_column + " in " + source_key)
    _check(verified_battery_traces == 30, "Battery OCV test must verify all 30 source traces.")

    for source_code in ["apr", "bse", "sg", "lg", "oem", "li", "ar", "au"]:
        for condition in ["charge", "discharge"]:
            var battery_path: String = "res://data/experimental/electrochemistry/ocv_relaxation_24h__24h_" + condition + "_" + source_code + ".csv"
            _check(_count_nonempty_lines(battery_path) == 1442, "Battery OCV source file must retain header plus 1,441 measurement samples: " + battery_path)


func _count_nonempty_lines(path: String) -> int:
    if not FileAccess.file_exists(path):
        return -1
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return -1
    var count := 0
    while not file.eof_reached():
        if not file.get_line().strip_edges().is_empty():
            count += 1
    file.close()
    return count

func _test_capsule_contract() -> void:
    # Every catalogue mission must support a blind protocol round-trip.
    for mission in MissionCatalogScript.get_all():
        var defaults: Dictionary = {}
        for parameter: Dictionary in mission.parameters:
            defaults[str(parameter.id)] = float(parameter.default)
        var mission_protocol := CapsuleManagerScript.build_blind_protocol(mission.mission_id, defaults)
        var validation := CapsuleManagerScript.validate_protocol(mission_protocol)
        _check(bool(validation.ok), "Blind protocol must validate for catalogue mission " + String(mission.mission_id))
        _check(not mission_protocol.has("prediction") and not mission_protocol.has("result"), "Blind protocol must exclude prediction and result for " + String(mission.mission_id))
        if not bool(validation.ok):
            continue
        var mission_path := "user://rigor_capsule_test_" + String(mission.mission_id) + ".json"
        var mission_saved := CapsuleManagerScript.save_protocol(mission_path, mission_protocol)
        _check(bool(mission_saved.ok), "Blind protocol must save for " + String(mission.mission_id))
        if bool(mission_saved.ok):
            var mission_loaded := CapsuleManagerScript.load_protocol(mission_path)
            _check(bool(mission_loaded.ok), "Blind protocol must load for " + String(mission.mission_id))
            if bool(mission_loaded.ok):
                _check(mission_loaded.protocol.parameters == defaults, "Blind protocol must preserve parameters for " + String(mission.mission_id))
            DirAccess.remove_absolute(ProjectSettings.globalize_path(mission_path))

    var protocol := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 0.5, "initial_angle_deg": 20.0, "gravity_m_s2": 9.81})
    _check(not protocol.has("prediction") and not protocol.has("result"), "Blind protocol must not leak original prediction or result.")
    _check(bool(CapsuleManagerScript.validate_protocol(protocol).ok), "A valid blind protocol should validate.")
    var invalid := protocol.duplicate(true)
    invalid["mission_id"] = "not-a-mission"
    _check(not bool(CapsuleManagerScript.validate_protocol(invalid).ok), "Unknown mission IDs must fail capsule validation.")
    var non_numeric := protocol.duplicate(true)
    non_numeric["parameters"]["length_m"] = "0.5"
    _check(not bool(CapsuleManagerScript.validate_protocol(non_numeric).ok), "Non-numeric capsule parameters must fail.")

    var path := "user://rigor_capsule_test.json"
    var saved := CapsuleManagerScript.save_protocol(path, protocol)
    _check(bool(saved.ok), "Blind capsule should save to local user storage.")
    var loaded := CapsuleManagerScript.load_protocol(path)
    _check(bool(loaded.ok), "Saved blind capsule should round-trip through JSON.")
    if bool(loaded.ok):
        _check(loaded.protocol.mission_id == "pendulum", "Capsule round-trip should preserve mission ID.")
        _check(loaded.protocol.parameters == protocol.parameters, "Capsule round-trip should preserve parameter values.")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

    var reference := {"metrics": {"period_s": 1.0, "delta_percent": 2.0}}
    var replica := {"metrics": {"period_s": 1.01, "delta_percent": 2.01}}
    var comparison := CapsuleManagerScript.compare_results(reference, replica, 0.02)
    _check(bool(comparison.ok) and bool(comparison.within_tolerance), "Independent replication metrics should compare within 2% tolerance.")


func _test_application_flow() -> void:
    var progress_path := ProjectSettings.globalize_path("user://learning_progress.json")
    DirAccess.remove_absolute(progress_path)
    var packed_scene := load("res://scenes/app_root.tscn") as PackedScene
    if packed_scene == null:
        _check(false, "Main application scene could not be loaded.")
        return
    var app := packed_scene.instantiate()
    root.add_child(app)
    await process_frame
    await process_frame

    var campus := app.get_node_or_null("RIGORResearchCampus") as RigorCampusWorld
    var player := app.get_node_or_null("DesktopResearcher") as RigorFirstPersonController
    var campus_hud := app.get_node_or_null("DesktopOverlay/CampusFieldHUD") as RigorCampusHUD
    var dashboard := app.get_node_or_null("DesktopOverlay/MissionDirectory") as RigorDashboard
    _check(campus != null, "Playable 3D research campus must be the default scene.")
    _check(player != null, "Desktop first-person researcher controller must be created.")
    _check(campus_hud != null and not campus_hud.visible, "Campus HUD should stay out of the way on the launch dashboard.")
    _check(dashboard != null and dashboard.visible, "The learning-world dashboard should be the first screen on launch.")
    if dashboard != null:
        var launch_grid := dashboard.get("_mission_grid") as GridContainer
        var first_card := launch_grid.get_child(0) as RigorMissionCard if launch_grid != null and launch_grid.get_child_count() > 0 else null
        var featured_mission := first_card.get("_mission") as RigorMissionDefinition if first_card != null else null
        _check(featured_mission != null and featured_mission.mission_id == &"monsoon_city", "CITY UNDER RAIN should be the featured first learning world on launch.")
        var featured_art := first_card.find_child("WorldArtwork", true, false) as TextureRect if first_card != null else null
        _check(featured_art != null and featured_art.texture != null, "World cards should use the authored scene artwork rather than placeholder glyphs.")
        _check(ResourceLoader.exists("res://assets/dashboard/world_city.svg") and ResourceLoader.exists("res://assets/dashboard/world_bridge.svg") and ResourceLoader.exists("res://assets/dashboard/world_swing.svg") and ResourceLoader.exists("res://assets/dashboard/world_particles.svg") and ResourceLoader.exists("res://assets/dashboard/world_chemistry.svg") and ResourceLoader.exists("res://assets/dashboard/world_climate.svg") and ResourceLoader.exists("res://assets/dashboard/world_earthquake.svg") and ResourceLoader.exists("res://assets/dashboard/world_fluid.svg") and ResourceLoader.exists("res://assets/dashboard/world_exoplanet.svg") and ResourceLoader.exists("res://assets/dashboard/world_battery.svg"), "Every learning world must ship its own original art asset.")
        dashboard.call("_open_educator_view")
        await process_frame
        var educator_overlay := dashboard.get_node_or_null("EducatorOverlay")
        _check(educator_overlay != null, "The educator view should open above the student dashboard.")
        _check(educator_overlay != null and educator_overlay.find_child("EducatorProgressPanel", true, false) is PanelContainer, "The educator view should contain a progress review panel.")
        var city_model_note := str(dashboard.call("_educator_model_note", &"monsoon_city"))
        _check(city_model_note.contains("calibrated flood forecast"), "Educator notes must disclose that City Under Rain is not a calibrated flood forecast.")
        var beam_model_note := str(dashboard.call("_educator_model_note", &"beam"))
        _check(beam_model_note.contains("structural safety assessment"), "Educator notes must prevent the bridge simulation being mistaken for a safety assessment.")
        dashboard.call("_close_educator_view")
        await process_frame
    if player != null:
        var initial_forward := -(player.global_basis.z)
        _check(initial_forward.dot(Vector3(0.0, 0.0, -1.0)) > 0.95, "The walkable campus should open facing the four learning-world entrances.")
    if campus != null:
        var door_count := 0
        for child in campus.get_children():
            if child is Area3D and (child as Area3D).is_in_group("rigor_interactable") and (child as Node).has_meta("rigor_mission_id"):
                door_count += 1
        _check(door_count == 10, "The 3D learning hub must include ten physically enterable world portals.")
        _check(campus.get_visited_count() == 0, "Campus exploration count should start at zero.")
        var welcome_sign: Label3D
        for campus_child in campus.get_children():
            if campus_child is Label3D and (campus_child as Label3D).text == "RIGOR XR":
                welcome_sign = campus_child as Label3D
                break
        _check(welcome_sign != null and absf(absf(welcome_sign.rotation.y) - PI) < 0.01 and welcome_sign.pixel_size <= 0.04, "Atrium welcome sign should face the entrance and use controlled readable scale.")
    if player != null:
        _check(player.get_camera() != null and player.get_camera().current, "Desktop player camera must be active at startup.")
        _check(not player.is_control_enabled(), "Desktop movement should be paused while the launch dashboard has focus.")

    var xr_session := app.get("_xr_session") as RigorXRSession
    _check(xr_session != null and xr_session.has_method("enable_passthrough") and xr_session.has_method("disable_passthrough"), "XR session must expose capability-gated mixed-reality controls.")
    var xr_origin := app.get_node_or_null("PersistentXROrigin") as XROrigin3D
    _check(xr_origin != null, "Persistent OpenXR origin must be created.")
    var xr_screen: Node3D = xr_origin.get_node_or_null("XRWorldSpaceInterface") if xr_origin != null else null
    _check(xr_screen != null, "World-space XR interface panel must be created.")
    var xr_viewport: SubViewport = xr_screen.get_node_or_null("Viewport") as SubViewport if xr_screen != null else null
    _check(xr_viewport != null, "World-space UI SubViewport must be created.")
    if xr_screen != null:
        var screen_mesh := xr_screen.get_node_or_null("ScreenMesh") as MeshInstance3D
        _check(screen_mesh != null, "World-space UI screen mesh must be present.")
        if screen_mesh != null and screen_mesh.mesh is QuadMesh:
            _near((screen_mesh.mesh as QuadMesh).size.x, 1.6, 1e-6, "XR UI panel width should preserve the side-mounted layout.")
        _check(xr_screen.position.x < -0.5, "XR UI panel should sit to the left of the apparatus, not occlude it.")
    if xr_origin != null:
        var left_pointer := xr_origin.get_node_or_null("LeftHand/UIFunctionPointer") as RigorXRUIPointer
        var right_pointer := xr_origin.get_node_or_null("RightHand/UIFunctionPointer") as RigorXRUIPointer
        var left_teleport := xr_origin.get_node_or_null("LeftHand/LeftTeleportController") as RigorXRTeleportController
        var right_teleport := xr_origin.get_node_or_null("RightHand/RightTeleportController") as RigorXRTeleportController
        _check(left_pointer != null and right_pointer != null, "Both tracked hands must have UI laser pointers.")
        _check(left_teleport != null and right_teleport != null, "Both tracked hands must have world interaction/teleport controllers.")
        if left_pointer != null:
            _check(left_pointer.get_node_or_null("UIRay") is RayCast3D, "Left pointer must include a raycast.")
        if right_pointer != null:
            _check(right_pointer.get_node_or_null("UIRay") is RayCast3D, "Right pointer must include a raycast.")

    if campus != null and dashboard != null:
        _check(dashboard.visible and not campus_hud.visible, "Launch dashboard should be visible above the 3D campus.")
        app.call("_toggle_directory")
        await process_frame
        _check(not dashboard.visible and campus_hud.visible and player.is_control_enabled(), "Closing the launch dashboard should hand control to the walkable campus.")
        var visit_label := campus_hud.get("_room_count") as Label
        _check(visit_label != null and visit_label.text == "00 / 10 WORLDS EXPLORED", "Campus visit counter should reflect all five learning worlds.")
        app.call("_toggle_directory")
        await process_frame
        _check(dashboard.visible and not campus_hud.visible and not player.is_control_enabled(), "The learning-world dashboard should reopen as a modal overlay.")
        app.call("_toggle_directory")
        await process_frame
        _check(not dashboard.visible and campus_hud.visible and player.is_control_enabled(), "The campus should be playable after the directory is dismissed.")

    var mission_ids: Array[StringName] = [&"monsoon_city", &"beam", &"pendulum", &"diffusion", &"reaction_landscape", &"climate_co2", &"earthquake_catalog", &"openflume_piv", &"exoplanet_population", &"battery_ocv"]
    for mission_id: StringName in mission_ids:
        var mission_spawn := campus.get_mission_spawn(mission_id) if campus != null else Transform3D.IDENTITY
        _check(mission_spawn.origin.length() > 1.0, "Every mission needs a distinct valid world-space entry spawn: " + String(mission_id))
        var room_transform := campus.get_room_transform(mission_id) if campus != null else Transform3D.IDENTITY
        _check(room_transform.origin.length() > 1.0, "Every mission needs a distinct room transform: " + String(mission_id))

        app.call("_open_mission", mission_id)
        await process_frame
        await process_frame
        var lab := app.get("_active_lab") as RigorLabEnvironment
        if lab == null:
            _check(false, "Mission did not create a lab: " + String(mission_id))
            continue
        _check(not dashboard.visible, "Mission directory should hide while a lab is open.")
        _check(not campus_hud.visible, "Campus overlay should clear from the lab workspace.")
        var configured_mission := lab.get("_mission") as RigorMissionDefinition
        _check(configured_mission != null and configured_mission.mission_id == mission_id, "The active learning world should expose its configured title and identity.")
        var room_shell := lab.get_node_or_null("SpatialLearningStage") as Node3D
        _check(room_shell != null and room_shell.visible, "Every world should use the open, lit spatial learning stage.")
        var is_afterhours_chemistry := mission_id == &"reaction_landscape"
        var cinematic_test_camera := player.get_camera() if player != null else null
        _check(cinematic_test_camera != null and cinematic_test_camera.environment != null, "Learning worlds should use the dedicated cinematic camera environment.")
        var floor_body := room_shell.get_node_or_null("WalkableLearningFloor") as StaticBody3D if room_shell != null else null
        _check(floor_body != null and floor_body.get_node_or_null("FloorCollision") is CollisionShape3D, "Every world needs a walkable collision-backed XR floor: " + String(mission_id))
        if is_afterhours_chemistry:
            _check(room_shell != null and room_shell.get_node_or_null("AfterhoursFurnishedChemistryRoom") is Node3D, "Reaction Kinetics must load the furnished Afterhours Chemistry room model.")
            _check(floor_body != null and floor_body.is_in_group("rigor_teleportable"), "Afterhours Chemistry floor must be a valid XR teleport surface.")
            _check(floor_body != null and floor_body.get_node_or_null("CentralIslandTop") is CollisionShape3D, "The Chemistry hero bench must have a stable collision-backed work surface.")
            var prep_beaker := lab.get_node_or_null("ExperimentApparatus/ChemistryPrepBeaker") as RigidBody3D
            _check(prep_beaker != null and prep_beaker.is_in_group("rigor_grabbable") and prep_beaker.is_in_group("rigor_interactable"), "Chemistry needs a physics-backed, grabbable sample-preparation beaker.")
            _check(prep_beaker != null and prep_beaker.get_node_or_null("PrepBeakerLiquidFill") is MeshInstance3D, "The sample-preparation beaker must have a visible liquid fill.")
            _check(prep_beaker != null and prep_beaker.get_node_or_null("PrepBeakerBubble_00") is MeshInstance3D, "The liquid must include visible bubble markers.")
            var chemistry_shock_tube := lab.get_node_or_null("ExperimentApparatus/ShockTubeReactionVessel") as MeshInstance3D
            _check(chemistry_shock_tube != null, "Reaction Kinetics must preserve its physical shock-tube apparatus.")
            _check(chemistry_shock_tube != null and is_equal_approx(chemistry_shock_tube.rotation_degrees.z, 90.0), "The shock tube must be presented side-on across the central island, not aimed at the entry camera.")
            var prediction_pad := lab.get_node_or_null("ExperimentApparatus/ReactionPredictionPad") as Node3D
            var prediction_switch_count := 0
            if prediction_pad != null:
                for prediction_child in prediction_pad.get_children():
                    if prediction_child is Area3D and (prediction_child as Area3D).is_in_group("rigor_interactable"):
                        prediction_switch_count += 1
            _check(prediction_switch_count == 3, "Chemistry must offer three physical prediction switches on the workbench.")
            var patch_robot_area := lab.get_node_or_null("ExperimentApparatus/PatchRobotInteraction") as Area3D
            _check(patch_robot_area != null and patch_robot_area.is_in_group("rigor_interactable") and str(patch_robot_area.get_meta("rigor_station_action", "")) == "patch_hint", "The PATCH repair robot must expose an interactable offline hint station.")
            _check(patch_robot_area != null and patch_robot_area.position.x >= 0.9, "PATCH must sit to the right of the shock tube instead of obscuring the hero apparatus.")
            _check(room_shell != null and room_shell.get_node_or_null("AfterhoursChemistryKey") is DirectionalLight3D and room_shell.get_node_or_null("AfterhoursChemistryFill") is DirectionalLight3D, "Afterhours Chemistry must use its pale softbox lighting rig.")
            _check(cinematic_test_camera != null and cinematic_test_camera.environment.ambient_light_energy >= 0.55 and not cinematic_test_camera.environment.fog_enabled, "Afterhours Chemistry must use its bright, low-fog lab environment.")
        else:
            _check(room_shell != null and room_shell.get_node_or_null("IndustrialBackWall") is MeshInstance3D, "The world stage should load its industrial environment backdrop.")
            _check(lab.get_node_or_null("AmberPracticalLight") is OmniLight3D, "The stage should provide a warm industrial practical light.")
            _check(cinematic_test_camera != null and cinematic_test_camera.environment.ambient_light_energy >= 0.40, "The industrial stage must keep the apparatus readable instead of crushing the scene into black.")
            _check(room_shell != null and room_shell.get_node_or_null("ApparatusRevealPlinth") is MeshInstance3D, "The stage should include a physical reveal plinth.")
            _check(room_shell != null and room_shell.get_node_or_null("PlinthAccentRing") is MeshInstance3D, "The stage should include its subtle perimeter light ring.")
            _check(lab.get_node_or_null("LargeSoftboxKey") is SpotLight3D and lab.get_node_or_null("CoolSoftboxFill") is SpotLight3D, "The world should have a soft key/fill lighting rig.")
        if floor_body != null:
            _check(floor_body.is_in_group("rigor_teleportable"), "Lab floor must be a valid XR teleport surface.")
        var apparatus := lab.get_node_or_null("ExperimentApparatus") as Node3D
        _check(apparatus != null and apparatus.get_child_count() > 0, "Mission needs visible, domain-specific 3D apparatus: " + String(mission_id))
        var legacy_station_count := 0
        for station_name in ["Station_Instrumentconsole", "Station_Evidencearchive", "Station_Replicationvault", "Station_Calibrationbay"]:
            if lab.get_node_or_null(station_name) != null:
                legacy_station_count += 1
        _check(legacy_station_count == 0, "Student worlds must not spawn the old research-console, evidence-archive, replication-vault or calibration-bay stations.")

        if mission_id == &"monsoon_city":
            var first_person_camera := player.get_camera() if player != null else null
            _check(first_person_camera != null and first_person_camera.current and first_person_camera.fov >= 84.0, "CITY UNDER RAIN must render from the player's first-person camera inside the room.")
            var player_local_position := room_transform.affine_inverse() * player.global_position if player != null else Vector3(100.0, 100.0, 100.0)
            _check(absf(player_local_position.x) < 6.5 and absf(player_local_position.z) < 6.5, "The player must spawn inside the laboratory's walkable bounds.")
            _check(apparatus.get_node_or_null("ModelledStreetWater") is MeshInstance3D, "MONSOON CITY should expose its model-driven street-water layer.")
            _check(apparatus.get_node_or_null("DetentionStorageTank") is MeshInstance3D, "MONSOON CITY should expose its visible detention-tank apparatus.")
            _check(apparatus.get_node_or_null("RooftopWaterTank_00") is MeshInstance3D, "MONSOON CITY should show recognisable rooftop service props.")
            _check(apparatus.get_node_or_null("CityFacadePier_00_01_01") is MeshInstance3D, "MONSOON CITY building facades should include layered architectural trim.")
            var city_title := apparatus.get_node_or_null("CityMainTitle") as Label3D
            _check(city_title != null and city_title.text == "CITY UNDER RAIN", "MONSOON CITY should use one concise world-space title.")
        elif mission_id == &"climate_co2":
            _check(apparatus.get_node_or_null("NOAACo2Visualisation") != null, "NOAA CO₂ source visualisation should exist.")
        elif mission_id == &"earthquake_catalog":
            _check(apparatus.get_node_or_null("EarthquakeGlobe") is MeshInstance3D, "Earthquake 3D globe should be created.")
        elif mission_id == &"openflume_piv":
            _check(apparatus.get_node_or_null("MeasuredPIVProfile") is Node3D, "Measured PIV profile visualisation should be created.")
        elif mission_id == &"exoplanet_population":
            _check(apparatus.get_node_or_null("ExoplanetPopulationAtlas") is Node3D, "NASA catalogue-driven 3D planetary atlas should be created.")
        elif mission_id == &"battery_ocv":
            _check(apparatus.get_node_or_null("BatteryChemistryArray") is Node3D, "Eight-cell electrochemistry stage should be created.")

        _check(lab.get("_desktop_camera") == null, "Desktop gameplay must not use the old orbit camera.")
        _check(lab.get_node_or_null("DesktopOrbitCamera") == null, "The old orbit camera must not be created in game mode.")
        _check(player != null and player.visible and player.is_control_enabled() and player.get_camera().current, "The first-person player and camera must stay active inside the laboratory.")
        var specimen_crate := lab.get_node_or_null("ExperimentApparatus/MovableSpecimenCrate") as RigidBody3D
        var glass_sample := lab.get_node_or_null("ExperimentApparatus/BreakableSampleBottle") as RigorBreakableSample
        _check(specimen_crate != null and specimen_crate.is_in_group("rigor_grabbable"), "Every laboratory must provide a physics-based movable specimen prop.")
        _check(glass_sample != null and glass_sample.is_in_group("rigor_grabbable"), "Every laboratory must provide a hand-pickable breakable sample.")
        if mission_id == &"monsoon_city" and glass_sample != null:
            glass_sample.shatter()
            var shard_count := 0
            for prop: Node in apparatus.get_children():
                if prop is RigidBody3D and String(prop.name).begins_with("GlassShard_"):
                    shard_count += 1
            _check(shard_count == 9, "A broken sample should create nine independent rigid-body debris fragments.")
        var console := lab.get_node_or_null("ExperimentApparatus/HandsOnInstrumentConsole") as Node3D
        _check(console != null, "Every laboratory must provide a physical instrument console.")
        var hand_controls := 0
        if console != null:
            for console_child in console.get_children():
                if console_child is Area3D and (console_child as Area3D).is_in_group("rigor_interactable"):
                    hand_controls += 1
        _check(hand_controls >= 4, "Instrument adjustments and run/reset actions must be physical hand-interactable controls.")
        var crate := apparatus.get_node_or_null("MovableSpecimenCrate") as RigidBody3D
        var breakable := apparatus.get_node_or_null("BreakableSampleBottle") as RigorBreakableSample
        _check(crate != null and crate.is_in_group("rigor_grabbable"), "Every lab should include a movable physics prop.")
        _check(breakable != null and breakable.is_in_group("rigor_grabbable"), "Every lab should include a breakable, hand-grabbable sample.")
        _check(player.get("_left_hand") is Node3D and player.get("_right_hand") is Node3D, "The first-person body should render animated glove hands.")
        var left_glove_hand := player.get("_left_hand") as Node3D
        var glove_palm := left_glove_hand.get_node_or_null("GripGlove") as MeshInstance3D if left_glove_hand != null else null
        var glove_material := glove_palm.material_override as StandardMaterial3D if glove_palm != null else null
        _check(glove_material != null and glove_material.albedo_color.b > glove_material.albedo_color.r * 2.0, "First-person lab gloves must use the blue protective-glove material.")
        _check(left_glove_hand != null and left_glove_hand.get_node_or_null("GloveFingerRig_00") is Node3D and left_glove_hand.get_node_or_null("GloveThumbRig") is Node3D, "First-person gloves must have independently articulated finger and thumb pivots.")
        var hud := lab.get("_hud") as RigorExperimentHUD
        _check((hud.get("_parameter_controls") as Dictionary).is_empty(), "The gameplay HUD must not create parameter sliders.")
        _check(hud != null, "Experiment HUD missing for " + String(mission_id))
        if hud == null:
            continue
        var capsule_picker := lab.get("_file_dialog") as FileDialog
        _check(capsule_picker != null and capsule_picker.get_parent() == hud, "Capsule file picker should live inside the shared experiment HUD.")
        var scenario_definitions: Array = hud.get("_scenario_definitions")
        var scenario_selector := hud.get("_scenario_selector") as OptionButton
        _check(scenario_definitions.size() >= 2 and scenario_selector != null, "Every lab must expose its playable source-bounded condition deck.")
        var initial_values: Dictionary = {}
        for parameter: Dictionary in MissionCatalogScript.get_by_id(mission_id).parameters:
            initial_values[str(parameter.id)] = float(parameter.default)
        _check((hud.get("_parameter_values") as Dictionary) == initial_values, "The physical instrument console must start from the mission's documented default settings.")
        _check(hud.has_signal("ar_requested"), "AR / passthrough option should be available inside the XR-capable lab HUD.")
        _check(hud.has_signal("evidence_passport_requested"), "Every lab should expose an evidence passport export action.")
        _check((hud.get("_passport_button") as Button).disabled, "An evidence passport must remain disabled until a result exists.")

        var defaults: Dictionary = {}
        for parameter: Dictionary in MissionCatalogScript.get_by_id(mission_id).parameters:
            defaults[str(parameter.id)] = float(parameter.default)
        var prediction_input := hud.get("_prediction_input") as LineEdit
        hud.call("_on_lock_prediction")
        _check(prediction_input.editable, "Empty predictions must remain unlocked for " + String(mission_id))
        if is_afterhours_chemistry:
            hud.call("_on_run_experiment")
            _check((lab.get("_last_result") as Dictionary).is_empty(), "Chemistry must not run before the learner commits a prediction.")
            var rise_switch := apparatus.get_node_or_null("ReactionPredictionPad/Predict_RISE") as Area3D
            _check(rise_switch != null, "The physical RISE prediction switch must exist.")
            if rise_switch != null:
                lab.call("interact_with", rise_switch)
            _check(not (lab.get("_prediction") as Dictionary).is_empty(), "A physical prediction switch must commit the learner's prediction.")
            _check(rise_switch != null and rise_switch.collision_layer == 0, "A committed Chemistry prediction should lock the prediction switches until a new trial.")
            hud.call("_on_run_experiment")
        else:
            hud.call("_on_run_experiment")
            _check((lab.get("_prediction") as Dictionary).is_empty(), "Other worlds must retain their optional prediction flow.")
        await process_frame
        _check(not (lab.get("_last_result") as Dictionary).is_empty(), "The model must run directly from current instrument settings for " + String(mission_id))
        if is_afterhours_chemistry:
            var chemistry_beaker_for_pour := apparatus.get_node_or_null("ChemistryPrepBeaker") as RigidBody3D
            var pour_stream := apparatus.get_node_or_null("ChemistryPrepPourStream") as MeshInstance3D
            var pour_audio := chemistry_beaker_for_pour.get_node_or_null("ChemistryPourSound") as AudioStreamPlayer3D if chemistry_beaker_for_pour != null else null
            var initial_fill := float(lab.get("_chemistry_beaker_fill_fraction"))
            var reaction_rate_visual := float(lab.get("_reaction_rate_visual"))
            _check(reaction_rate_visual > 0.0 and reaction_rate_visual < 1.0, "The default Chemistry setting should map inside the NIST Arrhenius calibration range.")
            _check(pour_audio != null and pour_audio.stream is AudioStreamWAV, "The sample beaker must provide a local procedural pouring sound.")
            if chemistry_beaker_for_pour != null and pour_stream != null:
                chemistry_beaker_for_pour.rotation.x = deg_to_rad(68.0)
                lab.call("_update_chemistry_prep_beaker", 0.10)
                _check(pour_stream.visible, "Tilting the grabbed sample beaker must show a visible pour stream.")
                _check(float(lab.get("_chemistry_beaker_fill_fraction")) < initial_fill, "Pouring must reduce the source beaker's visible fill level.")
                chemistry_beaker_for_pour.rotation = Vector3.ZERO
                lab.call("_update_chemistry_prep_beaker", 0.016)
        prediction_input.text = "Automated test prediction"
        hud.call("_on_lock_prediction")
        _check(not prediction_input.editable, "Prediction must lock for " + String(mission_id))
        hud.call("_on_run_experiment")
        await process_frame
        await process_frame
        _check(not hud.get("_result_label").text.is_empty(), "Result summary should render for " + String(mission_id))
        var prediction_choices := hud.get("_prediction_choice_row") as HBoxContainer
        _check(prediction_choices != null and prediction_choices.get_child_count() == 3, "Each world should offer three tap-to-select prediction choices.")
        _check(not prediction_input.visible, "The prediction flow should not require typing into a text field.")
        var assessment_panel := hud.get("_assessment_panel") as PanelContainer
        _check(assessment_panel != null and assessment_panel.name == "LearningAssessmentPanel", "A learner mastery panel should exist for each world.")
        _check(assessment_panel != null and assessment_panel.custom_minimum_size.x <= 280.0, "The mastery check must remain compact so the spatial model stays the visual focus.")
        _check(assessment_panel != null and not assessment_panel.visible, "Running the model must not force the field-check quiz open.")
        var field_check_button := hud.get("_assessment_toggle_button") as Button
        _check(field_check_button != null and not field_check_button.disabled, "A successful model run should unlock an optional field check.")
        hud.call("_toggle_assessment")
        _check(assessment_panel != null and assessment_panel.visible, "The field check should open only when the learner requests it.")
        _check(hud.has_signal("mastery_completed"), "Every world should emit a mastery-completed event.")
        var assessment_options := hud.get("_assessment_options") as VBoxContainer
        var assessment_questions: Array = hud.get("_assessment_questions")
        var expected_question_count := 4 if is_afterhours_chemistry else 3
        _check(assessment_questions.size() == expected_question_count, "Each world should present its explanation and transfer checks.")
        if is_afterhours_chemistry and assessment_questions.size() == 4:
            _check(str(assessment_questions[3].get("phase", "")) == "transfer" and str(assessment_questions[3].get("question", "")).contains("1700 K"), "Chemistry's final question must be an unseen transfer case above the fitted range.")
        _check(assessment_options != null and assessment_options.get_child_count() == 3, "Each understanding check should present three answer choices.")
        if assessment_options != null and assessment_questions.size() == expected_question_count:
            for question_index in range(expected_question_count):
                var current_options := hud.get("_assessment_options") as VBoxContainer
                var correct_answer_index := int(hud.get("_assessment_correct_index"))
                if question_index == 0:
                    var wrong_answer_index := (correct_answer_index + 1) % 3
                    (current_options.get_child(wrong_answer_index) as Button).pressed.emit()
                    await process_frame
                    _check(not bool(hud.get("_assessment_complete")), "An incorrect answer should not complete the understanding check.")
                    if is_afterhours_chemistry:
                        var repair_button := hud.get("_assessment_repair_button") as Button
                        _check(repair_button != null and repair_button.visible, "A Chemistry misconception should trigger a PATCH repair-trial action.")
                        _check(str(hud.call("get_patch_hint_summary")).contains("MISCONCEPTION DETECTED"), "PATCH must provide a targeted, offline rule-based misconception hint.")
                current_options = hud.get("_assessment_options") as VBoxContainer
                correct_answer_index = int(hud.get("_assessment_correct_index"))
                (current_options.get_child(correct_answer_index) as Button).pressed.emit()
                await process_frame
            _check(bool(hud.get("_assessment_complete")), "Correct explanation and transfer answers should complete the understanding check for " + String(mission_id))
            _check(bool(LearningProgressScript.get_record(mission_id).get("completed", false)), "A completed understanding check should persist locally for " + String(mission_id))
            _check(campus.call("is_mission_powered", mission_id), "A completed mastery check should restore power to its campus wing.")
            var campus_power_label := campus.get_node_or_null("PowerLabel_" + String(mission_id)) as Label3D
            _check(campus_power_label != null and campus_power_label.text == "POWER RESTORED", "The campus door should show its restored power state.")
            if is_afterhours_chemistry:
                var chemistry_power_label := room_shell.get_node_or_null("ChemistryPowerRelay/PowerStatusLabel") as Label3D
                _check(chemistry_power_label != null and chemistry_power_label.text == "CHEMISTRY  /  POWER RESTORED", "The Chemistry wall relay should visibly light up after mastery.")
            var saved_record: Dictionary = LearningProgressScript.get_record(mission_id)
            var saved_evidence: Dictionary = saved_record.get("evidence", {})
            _check(saved_evidence.has("prediction") and not str(saved_evidence.get("prediction", "")).is_empty(), "The learning record should preserve the learner's prediction.")
            _check(saved_evidence.has("parameters") and (saved_evidence.get("parameters", {}) as Dictionary).size() > 0, "The learning record should preserve the selected world conditions.")
            _check(saved_evidence.has("observation") and not str(saved_evidence.get("observation", "")).is_empty(), "The learning record should preserve the observed model outcome.")
            var saved_responses: Array = saved_evidence.get("responses", [])
            _check(saved_responses.size() == expected_question_count and int(saved_evidence.get("questions_completed", 0)) == expected_question_count, "The educator record should preserve each explanation and transfer answer.")
            var first_question_attempts := int(saved_responses[0].get("attempts", 0)) if not saved_responses.is_empty() else 0
            var expected_attempts := expected_question_count + 1
            _check(int(saved_evidence.get("attempts", 0)) == expected_attempts and first_question_attempts == 2, "The educator record should preserve retries and total attempt count.")
        _check(not (hud.get("_passport_button") as Button).disabled, "A successful result should enable evidence passport export for " + String(mission_id))
        if mission_id == &"monsoon_city":
            var green_tiles: Array = lab.get("_monsoon_green_tiles")
            var visible_green_tiles := 0
            for tile: MeshInstance3D in green_tiles:
                if tile.visible:
                    visible_green_tiles += 1
            _check(green_tiles.size() == 8 and visible_green_tiles == 3, "The default 18% green-infrastructure intervention should activate three of eight visible neighbourhood plots.")
            _check(room_shell != null and room_shell.visible and room_shell.get_node_or_null("PlinthAccentRing") != null, "CITY UNDER RAIN should sit inside the lit studio stage rather than float in a black void.")
            lab.call("_on_export_evidence_passport_requested")
            var notice := hud.get("_notice_label") as Label
            _check(notice != null and notice.text.contains("JSON + TEXT"), "MONSOON CITY should export both JSON and human-readable evidence passport files.")
            var passport_directory := ProjectSettings.globalize_path("user://evidence_passports")
            var passport_files := DirAccess.get_files_at(passport_directory)
            var json_filename := ""
            var text_filename := ""
            for filename: String in passport_files:
                if filename.begins_with("monsoon_city_") and filename.ends_with(".json"):
                    json_filename = filename
                elif filename.begins_with("monsoon_city_") and filename.ends_with(".txt"):
                    text_filename = filename
            _check(not json_filename.is_empty() and not text_filename.is_empty(), "Evidence passport JSON and text sidecar should exist.")
            if not json_filename.is_empty():
                var passport_file := FileAccess.open(passport_directory.path_join(json_filename), FileAccess.READ)
                if passport_file != null:
                    var parsed := JSON.new()
                    var parse_error := parsed.parse(passport_file.get_as_text())
                    passport_file.close()
                    _check(parse_error == OK and parsed.data is Dictionary, "Evidence passport JSON should be parseable.")
                    if parse_error == OK and parsed.data is Dictionary:
                        var passport_data: Dictionary = parsed.data
                        _check(str(passport_data.get("schema", "")) == "rigor-xr.evidence-passport", "Evidence passport should identify its versioned schema.")
                        _check(str(passport_data.get("mission", {}).get("id", "")) == "monsoon_city", "Evidence passport should preserve the mission identity.")
                        _check(str(passport_data.get("prediction", {}).get("statement", "")) == "Automated test prediction", "Evidence passport should preserve the locked prediction.")
            for filename: String in passport_files:
                if filename.begins_with("monsoon_city_"):
                    DirAccess.remove_absolute(passport_directory.path_join(filename))
        var hud_margin := hud.get_child(0) as MarginContainer
        var workspace_row := hud_margin.get_child(0) as HBoxContainer if hud_margin != null else null
        var stage_gap := workspace_row.get_node_or_null("Visible3DStageGap") as Control if workspace_row != null else null
        var evidence_panel := workspace_row.get_node_or_null("LearningAssessmentPanel") as PanelContainer if workspace_row != null else null
        _check(stage_gap != null, "3D apparatus viewport gap should remain beside the controls.")
        _check(evidence_panel != null and evidence_panel.custom_minimum_size.x <= 460.0, "Mastery panel must preserve the open 3D stage beside the controls.")
        if mission_id == &"pendulum":
            _check(lab.get("_pendulum_rig") is Node3D and float(lab.get("_pendulum_period")) > 0.0, "Pendulum should be a live animated apparatus after a model run.")
        elif mission_id == &"beam":
            var beam_segments: Array = lab.get("_beam_segments")
            _check(beam_segments.size() == 24, "Bridge Builder should contain 24 independently deflectable steel beam sections.")
            if not beam_segments.is_empty():
                var beam_section := beam_segments[0] as Node3D
                _check(beam_section.get_node_or_null("SteelWeb") is MeshInstance3D and beam_section.get_node_or_null("TopFlange") is MeshInstance3D and beam_section.get_node_or_null("BottomFlange") is MeshInstance3D, "Each bridge section should use a fabricated I-section profile.")
            _check(apparatus.find_child("DeflectionDial", true, false) is MeshInstance3D, "Bridge Builder should include a physical deflection dial.")
        elif mission_id == &"diffusion":
            _check((lab.get("_diffusion_particles") as Array).size() == 180, "Particle Playground should render a representative 3D concentration cloud rather than graph columns.")
            var diffusion_particles: Array = lab.get("_diffusion_particles")
            var visible_particles := 0
            for particle: MeshInstance3D in diffusion_particles:
                if particle.visible:
                    visible_particles += 1
            _check(visible_particles > 100, "A successful diffusion run should spatially redistribute the concentration markers.")

        var controls: Dictionary = hud.get("_parameter_controls")
        _check(controls.is_empty(), "No slider-based parameter controls should be created in the gameplay HUD.")
        var parameter_area: Area3D
        if console != null:
            for console_child in console.get_children():
                if console_child is Area3D and str((console_child as Node).get_meta("rigor_station_action", "")) == "parameter_change" and float((console_child as Node).get_meta("rigor_delta", 0.0)) > 0.0:
                    parameter_area = console_child as Area3D
                    break
        _check(parameter_area != null, "Each lab must contain physical plus/minus instrument switches.")
        if parameter_area != null:
            var parameter_id := str(parameter_area.get_meta("rigor_parameter_id", ""))
            var before_value := float((lab.get("_game_parameters") as Dictionary).get(parameter_id, 0.0))
            lab.call("interact_with", parameter_area)
            var after_value := float((lab.get("_game_parameters") as Dictionary).get(parameter_id, before_value))
            _check(absf(after_value - before_value) > maxf(1e-15, absf(before_value) * 0.000001), "Using a physical instrument switch should change the selected model condition.")
            _check((lab.get("_last_result") as Dictionary).is_empty(), "Changing an instrument should invalidate the previous consequence result.")
            _check((hud.get("_passport_button") as Button).disabled, "Changing conditions must invalidate the previous evidence passport.")
            if is_afterhours_chemistry:
                var retry_prediction := apparatus.get_node_or_null("ReactionPredictionPad/Predict_RISE") as Area3D
                _check(retry_prediction != null and retry_prediction.collision_layer == 2, "Changing the instrument should reopen the physical prediction switches.")
                if retry_prediction != null:
                    lab.call("interact_with", retry_prediction)
                hud.call("_on_run_experiment")
            else:
                lab.call("run_current_experiment")
            await process_frame
            _check(not (lab.get("_last_result") as Dictionary).is_empty(), "The changed condition must be executable with the mission's required prediction flow.")
        var imported := CapsuleManagerScript.build_blind_protocol(mission_id, defaults)
        hud.apply_blind_protocol(imported)
        _check((hud.get("_parameter_values") as Dictionary) == defaults, "Import must restore protocol parameters.")

        if scenario_selector != null and scenario_definitions.size() > 1:
            scenario_selector.select(1)
            scenario_selector.item_selected.emit(1)
            _check((hud.get("_parameter_values") as Dictionary) == scenario_definitions[1].parameters, "Scenario deck must apply its complete source-bounded parameter set.")
            hud.apply_blind_protocol(imported)

        _check(controls.is_empty(), "The game interface must not reintroduce legacy parameter sliders or dropdown control panels.")

        if xr_viewport != null:
            lab.call("set_xr_mode", true, xr_viewport)
            _check(hud.get_parent() == xr_viewport, "Experiment HUD should reparent into the world-space headset UI.")
            lab.call("set_xr_mode", false, xr_viewport)
            _check(hud.get_parent() is CanvasLayer, "Experiment HUD should return to its desktop canvas layer.")

        lab.emit_signal("exit_requested")
        await process_frame
        if player != null:
            _check(player.get_camera().current, "Returning to the campus should restore the first-person camera.")
        await process_frame
        _check(campus_hud.visible and campus.visible, "Leaving a mission should return to the visible 3D campus.")
        _check(not dashboard.visible, "Returning from a lab should not replace the campus with the mission menu.")
        _check(player.is_control_enabled(), "Desktop movement should resume when leaving the lab.")
    _check(LearningProgressScript.get_completed_count() == mission_ids.size(), "The learner path should count all completed worlds.")
    DirAccess.remove_absolute(progress_path)
    app.queue_free()
    await process_frame
