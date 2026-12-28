extends RefCounted
class_name RigorScienceAdapter

const MODEL_VERSION := "rigor-science-1.5.0"
const EXPERIMENTAL_PENDULUM_PATH := "res://data/experimental/pendulum/len1_cond1_1.csv"
const EXPERIMENTAL_BEAM_PATH := "res://data/experimental/beam/cantilever_acceleration_downsampled.csv"
const EXPERIMENTAL_CHEMISTRY_PATH := "res://data/experimental/chemistry/nist_2008_bentz_striebel_rate_table.csv"
const EXPERIMENTAL_DIFFUSION_PATH := "res://data/experimental/diffusion/measured_alexa647_coefficients.csv"
const NOAA_MLO_PATH := "res://data/experimental/environment/noaa_mlo_monthly_co2.csv"
const NOAA_GLOBAL_PATH := "res://data/experimental/environment/noaa_global_monthly_co2.csv"
const EARTHQUAKE_PATH := "res://data/experimental/geoscience/usgs_world_m6_plus_since_1900.csv"
const OPENFLUME_PIV_PATH := "res://data/experimental/hydraulics/openflume_piv_speed_profiles.csv"
const NASA_EXOPLANET_PATH := "res://data/experimental/astronomy/nasa_pscomppars_2026-11-03.csv"
const BATTERY_DATA_DIR := "res://data/experimental/electrochemistry"
const BATTERY_SOURCE_CODES := ["", "apr", "bse", "sg", "lg", "oem", "li", "ar", "au"]
const BATTERY_METADATA := {
    1: {"cell_id":"BATT_001", "name":"Lithium Werks APR", "chemistry":"LiFePO4", "capacity_mah":1100.0, "nominal_voltage_v":3.3, "internal_resistance_mohm":12.6, "form_factor":"18650"},
    2: {"cell_id":"BATT_002", "name":"BSE", "chemistry":"LiFePO4", "capacity_mah":1500.0, "nominal_voltage_v":3.2, "internal_resistance_mohm":35.0, "form_factor":"18650"},
    3: {"cell_id":"BATT_003", "name":"Samsung SG", "chemistry":"NMC", "capacity_mah":2500.0, "nominal_voltage_v":3.6, "internal_resistance_mohm":18.0, "form_factor":"18650"},
    4: {"cell_id":"BATT_004", "name":"LG", "chemistry":"LiCoO2", "capacity_mah":1500.0, "nominal_voltage_v":3.65, "internal_resistance_mohm":20.0, "form_factor":"18650"},
    5: {"cell_id":"BATT_005", "name":"Shenzhen OEM", "chemistry":"LiCoO2", "capacity_mah":1200.0, "nominal_voltage_v":3.7, "internal_resistance_mohm":30.0, "form_factor":"18650"},
    6: {"cell_id":"BATT_006", "name":"Liter Energy LI", "chemistry":"LiPo", "capacity_mah":2500.0, "nominal_voltage_v":3.7, "internal_resistance_mohm":47.0, "form_factor":"10450"},
    7: {"cell_id":"BATT_007", "name":"ARTS Energy AR", "chemistry":"NiCd", "capacity_mah":800.0, "nominal_voltage_v":1.2, "internal_resistance_mohm":30.0, "form_factor":"AA"},
    8: {"cell_id":"BATT_008", "name":"Auchan AU", "chemistry":"NiMH", "capacity_mah":1500.0, "nominal_voltage_v":1.2, "internal_resistance_mohm":35.0, "form_factor":"AA"}
}


func run_experiment(mission_id: StringName, parameters: Dictionary, prediction: Dictionary = {}) -> Dictionary:
    var validation := _validate_parameters(mission_id, parameters)
    if not bool(validation.get("ok", false)):
        return _error(str(validation.get("message", "Invalid experiment parameters.")))

    var result: Dictionary
    match mission_id:
        &"pendulum":
            result = _run_pendulum(parameters)
        &"beam":
            result = _run_beam(parameters)
        &"reaction_landscape":
            result = _run_reaction_kinetics(parameters)
        &"diffusion":
            result = _run_diffusion(parameters)
        &"climate_co2":
            result = _run_climate_co2(parameters)
        &"earthquake_catalog":
            result = _run_earthquake_catalog(parameters)
        &"openflume_piv":
            result = _run_openflume_piv(parameters)
        &"exoplanet_population":
            result = _run_exoplanet_population(parameters)
        &"battery_ocv":
            result = _run_battery_ocv(parameters)
        &"monsoon_city":
            result = _run_monsoon_city(parameters)
        _:
            return _error("Unknown mission ID: " + String(mission_id))

    result["mission_id"] = String(mission_id)
    result["model_version"] = MODEL_VERSION
    result["prediction"] = prediction.duplicate(true)
    return result


func _validate_parameters(mission_id: StringName, p: Dictionary) -> Dictionary:
    var bounds: Dictionary = {}
    match mission_id:
        &"pendulum":
            bounds = {
                "length_m": [0.35, 2.0],
                "initial_angle_deg": [5.0, 85.0],
                "gravity_m_s2": [1.0, 20.0]
            }
        &"beam":
            bounds = {
                "span_m": [0.5, 5.0],
                "load_n": [50.0, 5000.0],
                "youngs_modulus_gpa": [1.0, 300.0],
                "second_moment_m4": [0.000001, 0.0002]
            }
        &"reaction_landscape":
            bounds = {"temperature_k": [1250.0, 1650.0]}
        &"diffusion":
            bounds = {
                "diffusivity_m2_s": [0.000000000001, 0.00000001],
                "domain_length_m": [0.000001, 0.001],
                "initial_concentration": [0.1, 2.0],
                "elapsed_s": [0.1, 120.0]
            }
        &"climate_co2":
            bounds = {"baseline_year": [1958.0, 2024.0]}
        &"earthquake_catalog":
            bounds = {
                "start_year": [1900.0, 2026.0],
                "minimum_magnitude": [6.0, 9.0]
            }
        &"openflume_piv":
            bounds = {"gate_condition_code": [9.0, 40.0]}
        &"exoplanet_population":
            bounds = {
                "minimum_discovery_year": [1992.0, 2026.0],
                "discovery_method_code": [0.0, 7.0],
                "maximum_radius_earth": [0.2, 50.0],
                "maximum_orbital_period_days": [1.0, 36500.0]
            }
        &"battery_ocv":
            bounds = {
                "battery_index": [1.0, 8.0],
                "conditioning_code": [0.0, 1.0],
                "soc_percent": [0.0, 100.0]
            }
        &"monsoon_city":
            bounds = {
                "rainfall_mm": [30.0, 240.0],
                "storm_duration_h": [1.0, 6.0],
                "impervious_pct": [20.0, 90.0],
                "green_infrastructure_pct": [0.0, 50.0],
                "soil_infiltration_mm_h": [2.0, 60.0],
                "detention_storage_m3": [0.0, 900.0],
                "drainage_capacity_m3_h": [100.0, 1600.0]
            }
        _:
            return {"ok": false, "message": "No validated model exists for this mission."}

    for key: String in bounds:
        if not p.has(key):
            return {"ok": false, "message": "Missing required parameter: " + key}
        var raw_value: Variant = p[key]
        if not (raw_value is int or raw_value is float):
            return {"ok": false, "message": "Parameter must be numeric: " + key}
        var value := float(raw_value)
        if not is_finite(value):
            return {"ok": false, "message": "Parameter is not finite: " + key}
        var limits: Array = bounds[key]
        if value < float(limits[0]) or value > float(limits[1]):
            return {"ok": false, "message": key + " is outside the validated educational range."}
    if mission_id == &"openflume_piv":
        var gate_val := float(p["gate_condition_code"])
        if not is_equal_approx(gate_val, round(gate_val)) or not [9, 13, 17, 22, 27, 33, 40].has(int(round(gate_val))):
            return {"ok": false, "message": "Select one of the seven measured OpenFlume source condition codes."}
    if mission_id == &"exoplanet_population":
        var method_val := float(p["discovery_method_code"])
        if not is_equal_approx(method_val, round(method_val)) or not [0, 1, 2, 3, 4, 5, 6, 7].has(int(round(method_val))):
            return {"ok": false, "message": "Select a discovery-method code listed in the catalogue control."}
    if mission_id == &"monsoon_city":
        if float(p["green_infrastructure_pct"]) > float(p["impervious_pct"]):
            return {"ok": false, "message": "Green infrastructure conversion cannot exceed the available hard-surface area in this model."}
    if mission_id == &"battery_ocv":
        var batt_val := float(p["battery_index"])
        var cond_val := float(p["conditioning_code"])
        var soc_val := float(p["soc_percent"])
        if not is_equal_approx(batt_val, round(batt_val)) or not [1, 2, 3, 4, 5, 6, 7, 8].has(int(round(batt_val))):
            return {"ok": false, "message": "Select one of the eight battery cells in the source dataset."}
        if not is_equal_approx(cond_val, round(cond_val)) or not [0, 1].has(int(round(cond_val))):
            return {"ok": false, "message": "Conditioning must be charge (0) or discharge (1)."}
        if not is_equal_approx(soc_val, round(soc_val)) or not [0, 20, 40, 50, 60, 80, 100].has(int(round(soc_val))):
            return {"ok": false, "message": "Select a source-recorded SOC level: 0, 20, 40, 50, 60, 80, or 100 percent."}
    return {"ok": true}


func _run_pendulum(p: Dictionary) -> Dictionary:
    var length := float(p["length_m"])
    var angle_deg := float(p["initial_angle_deg"])
    var gravity := float(p["gravity_m_s2"])
    var theta := deg_to_rad(angle_deg)
    var k := sin(theta * 0.5)
    var k_complement := sqrt(maxf(0.0, 1.0 - k * k))
    var exact_period := 4.0 * sqrt(length / gravity) * _complete_elliptic_k_agm(k_complement)
    var small_angle_period := 2.0 * PI * sqrt(length / gravity)
    var delta_percent := (exact_period / small_angle_period - 1.0) * 100.0
    var points: Array[Dictionary] = []
    var omega := 0.0
    var current_theta := theta
    var dt := exact_period / 180.0
    var time := 0.0
    for index in range(361):
        points.append({"x": time, "y": rad_to_deg(current_theta)})
        var state := _rk4_pendulum_step(current_theta, omega, dt, length, gravity)
        current_theta = float(state.x)
        omega = float(state.y)
        time += dt

    var reference_points := _load_experimental_pendulum_trace()
    return {
        "status": "ok",
        "summary": "At " + String.num(angle_deg, 1) + "°, the finite-amplitude period is " + String.num(exact_period, 4) + " s, " + String.num(delta_percent, 2) + "% longer than the small-angle estimate.",
        "metrics": {
            "small_angle_period_s": small_angle_period,
            "finite_amplitude_period_s": exact_period,
            "approximation_error_percent": delta_percent,
            "initial_angle_deg": angle_deg,
            "gravity_m_s2": gravity,
            "measured_reference_points": reference_points.size()
        },
        "assumptions": [
            "Ideal simple pendulum: point mass, massless inextensible string, no pivot friction, and no air drag.",
            "Finite-amplitude period uses the complete elliptic integral evaluated by the arithmetic-geometric mean.",
            "The comparison formula T₀ = 2π√(L/g) is valid in the small-angle limit.",
            "The plotted ideal trajectory is a fourth-order Runge–Kutta integration of θ¨ + (g/L)sin(θ) = 0.",
            "The source PASCO sensor trace is a separate damped experiment, not the same run as this ideal model."
        ],
        "series": [{"label": "Calculated ideal finite-amplitude trajectory", "x_unit": "time (s)", "y_unit": "angle (°)", "points": points}],
        "reference_series": {
            "label": "PASCO measured sensor trace  /  0.236 m pendulum, air-only damping",
            "x_unit": "time (s)",
            "y_unit": "measured angle (°)",
            "points": reference_points,
            "evidence_type": "observed"
        }
    }


func _complete_elliptic_k_agm(complementary_modulus: float) -> float:
    var a := 1.0
    var b := maxf(complementary_modulus, 0.000000001)
    for _iteration in range(32):
        var next_a := (a + b) * 0.5
        var next_b := sqrt(a * b)
        if absf(next_a - next_b) < 1e-14:
            a = next_a
            break
        a = next_a
        b = next_b
    return PI / (2.0 * a)


func _rk4_pendulum_step(theta: float, omega: float, dt: float, length: float, gravity: float) -> Vector2:
    var k1_theta := omega
    var k1_omega := -(gravity / length) * sin(theta)
    var k2_theta := omega + 0.5 * dt * k1_omega
    var k2_omega := -(gravity / length) * sin(theta + 0.5 * dt * k1_theta)
    var k3_theta := omega + 0.5 * dt * k2_omega
    var k3_omega := -(gravity / length) * sin(theta + 0.5 * dt * k2_theta)
    var k4_theta := omega + dt * k3_omega
    var k4_omega := -(gravity / length) * sin(theta + dt * k3_theta)
    var next_theta := theta + dt * (k1_theta + 2.0 * k2_theta + 2.0 * k3_theta + k4_theta) / 6.0
    var next_omega := omega + dt * (k1_omega + 2.0 * k2_omega + 2.0 * k3_omega + k4_omega) / 6.0
    return Vector2(next_theta, next_omega)


func _load_experimental_pendulum_trace() -> Array[Dictionary]:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(EXPERIMENTAL_PENDULUM_PATH):
        return points
    var file := FileAccess.open(EXPERIMENTAL_PENDULUM_PATH, FileAccess.READ)
    if file == null:
        return points
    file.get_line()
    var index := 0
    while not file.eof_reached():
        var columns := file.get_line().strip_edges().split(",")
        if columns.size() >= 3 and index % 5 == 0 and columns[0].is_valid_float() and columns[1].is_valid_float():
            points.append({"x": float(columns[0]), "y": rad_to_deg(float(columns[1]))})
        index += 1
    file.close()
    return points


func _run_beam(p: Dictionary) -> Dictionary:
    var span := float(p["span_m"])
    var load := float(p["load_n"])
    var youngs_modulus_pa := float(p["youngs_modulus_gpa"]) * 1e9
    var second_moment := float(p["second_moment_m4"])
    var deflection_m := load * pow(span, 3.0) / (48.0 * youngs_modulus_pa * second_moment)
    var points: Array[Dictionary] = []
    for index in range(101):
        var x := span * float(index) / 100.0
        var deflection := 0.0
        if x <= span * 0.5:
            deflection = load * x * (3.0 * span * span - 4.0 * x * x) / (48.0 * youngs_modulus_pa * second_moment)
        else:
            var mirrored_x := span - x
            deflection = load * mirrored_x * (3.0 * span * span - 4.0 * mirrored_x * mirrored_x) / (48.0 * youngs_modulus_pa * second_moment)
        points.append({"x": x, "y": -deflection * 1000.0})
    var measured := _load_beam_reference_trace()
    return {
        "status": "ok",
        "summary": "The ideal simply supported beam deflects " + String.num(deflection_m * 1000.0, 3) + " mm at mid-span under the specified central point load.",
        "metrics": {
            "midspan_deflection_mm": deflection_m * 1000.0,
            "maximum_bending_moment_Nm": load * span / 4.0,
            "flexural_rigidity_Nm2": youngs_modulus_pa * float(p["second_moment_m4"]),
            "separate_measured_cantilever_points": measured.size()
        },
        "assumptions": [
            "Euler–Bernoulli beam theory; linear elastic, homogeneous, prismatic beam.",
            "Simply supported ends and a static central point load.",
            "Small deflection, no shear deformation, no self-weight, and no plasticity.",
            "The real cantilever acceleration trace has different support conditions and a different measured variable; it is not a validation dataset for the static deflection equation.",
            "This is an educational model, not a structural design or safety assessment."
        ],
        "series": [{"label": "Calculated simply supported beam deflection", "x_unit": "position (m)", "y_unit": "deflection (mm)", "points": points}],
        "reference_series": {
            "label": "REAL MEASURED CANTILEVER VIBRATION  /  separate free-vibration experiment",
            "x_unit": "time (s)",
            "y_unit": "acceleration (m/s²)",
            "points": measured,
            "style": "line",
            "evidence_type": "observed"
        }
    }


func _load_beam_reference_trace() -> Array[Dictionary]:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(EXPERIMENTAL_BEAM_PATH):
        return points
    var file := FileAccess.open(EXPERIMENTAL_BEAM_PATH, FileAccess.READ)
    if file == null:
        return points
    file.get_csv_line()
    var index := 0
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() >= 2 and index % 2 == 0 and columns[0].is_valid_float() and columns[1].is_valid_float():
            points.append({"x": float(columns[0]), "y": float(columns[1])})
        index += 1
    file.close()
    return points


func _run_reaction_kinetics(p: Dictionary) -> Dictionary:
    const PRE_EXPONENTIAL_FACTOR := 2.8e14
    const ACTIVATION_ENERGY_J_MOL := 309049.0
    const GAS_CONSTANT := 8.314462618
    var temperature := float(p["temperature_k"])
    var rate_constant := PRE_EXPONENTIAL_FACTOR * exp(-ACTIVATION_ENERGY_J_MOL / (GAS_CONSTANT * temperature))
    var points: Array[Dictionary] = []
    for index in range(101):
        var sample_temperature := 1250.0 + 400.0 * float(index) / 100.0
        var sample_rate := PRE_EXPONENTIAL_FACTOR * exp(-ACTIVATION_ENERGY_J_MOL / (GAS_CONSTANT * sample_temperature))
        points.append({"x": sample_temperature, "y": sample_rate})
    return {
        "status": "ok",
        "summary": "At " + String.num(temperature, 0) + " K, the NIST-recorded shock-tube Arrhenius fit gives k = " + String.num_scientific(rate_constant) + " s⁻¹.",
        "metrics": {
            "temperature_K": temperature,
            "rate_constant_s_1": rate_constant,
            "pre_exponential_factor_s_1": PRE_EXPONENTIAL_FACTOR,
            "activation_energy_kJ_mol": ACTIVATION_ENERGY_J_MOL / 1000.0,
            "reaction_order": 1.0
        },
        "assumptions": [
            "Reaction: CH₃CHO → CH₃· + HCO·; first-order unimolecular gas-phase decomposition.",
            "Reported NIST Arrhenius expression: k = A exp(−Ea/RT), A = 2.8×10¹⁴ s⁻¹ and Ea = 309.049 kJ/mol.",
            "The NIST source record identifies a shock-tube experiment, direct absolute rate measurement, 1250–1650 K, and 2.90 bar.",
            "The NIST reference markers are tabulated values calculated from the published Arrhenius expression, not independent raw detector samples.",
            "High-temperature gas-phase result; not a room-temperature or solution-phase rate prediction."
        ],
        "series": [{"label": "Rate expression from NIST experiment", "x_unit": "temperature (K)", "y_unit": "rate constant (s⁻¹)", "points": points}],
        "reference_series": {
            "label": "NIST tabulated rate constants  /  calculated from fit",
            "x_unit": "temperature (K)",
            "y_unit": "rate constant (s⁻¹)",
            "points": _load_nist_rate_table(),
            "style": "scatter",
            "evidence_type": "calculated"
        }
    }


func _load_nist_rate_table() -> Array[Dictionary]:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(EXPERIMENTAL_CHEMISTRY_PATH):
        return points
    var file := FileAccess.open(EXPERIMENTAL_CHEMISTRY_PATH, FileAccess.READ)
    if file == null:
        return points
    file.get_csv_line()
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() >= 2 and columns[0].is_valid_float() and columns[1].is_valid_float():
            points.append({"x": float(columns[0]), "y": float(columns[1])})
    file.close()
    return points


func _run_diffusion(p: Dictionary) -> Dictionary:
    var diffusivity := float(p["diffusivity_m2_s"])
    var length := float(p["domain_length_m"])
    var initial_concentration := float(p["initial_concentration"])
    var elapsed := float(p["elapsed_s"])
    var points: Array[Dictionary] = []
    const TERMS := 100
    for sample in range(101):
        var x := length * float(sample) / 100.0
        var concentration := initial_concentration * 0.5
        for n in range(1, TERMS + 1):
            var coefficient := 2.0 * initial_concentration * sin(PI * float(n) * 0.5) / (PI * float(n))
            var wave_number := PI * float(n) / length
            concentration += coefficient * cos(wave_number * x) * exp(-diffusivity * wave_number * wave_number * elapsed)
        points.append({"x": x * 1000.0, "y": maxf(0.0, concentration)})
    var reference := _load_measured_diffusion_coefficients()
    return {
        "status": "ok",
        "summary": "After " + String.num(elapsed, 2) + " s, the concentration step has smoothed by diffusion. The model mean remains conserved under no-flux boundaries.",
        "metrics": {
            "centre_concentration_relative": float(points[50]["y"]),
            "initial_mean_concentration_relative": initial_concentration * 0.5,
            "diffusion_length_mm": sqrt(2.0 * diffusivity * elapsed) * 1000.0,
            "diffusivity_um2_s": diffusivity * 1e12,
            "measured_reference_rows": reference.size()
        },
        "assumptions": [
            "One-dimensional Fickian diffusion with constant diffusivity.",
            "Finite domain with no-flux (Neumann) boundaries at both ends.",
            "Initial condition is a left-half step profile: C₀ on the left half and zero on the right.",
            "The 100-term cosine series is a calculated continuum solution, not a measured particle trace.",
            "The measured Alexa 647 coefficients are a separate confocal-microscopy reference experiment, not measurements of this step-profile run."
        ],
        "series": [{"label": "Calculated 1D Fickian concentration profile", "x_unit": "position (mm)", "y_unit": "relative concentration", "points": points}],
        "reference_series": {
            "label": "MEASURED ALEXA 647 DIFFUSION COEFFICIENTS  /  confocal linescan study",
            "x_unit": "glycerol concentration (wt %)",
            "y_unit": "diffusion coefficient (μm²/s)",
            "points": reference,
            "style": "scatter",
            "evidence_type": "observed"
        }
    }


func _load_measured_diffusion_coefficients() -> Array[Dictionary]:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(EXPERIMENTAL_DIFFUSION_PATH):
        return points
    var file := FileAccess.open(EXPERIMENTAL_DIFFUSION_PATH, FileAccess.READ)
    if file == null:
        return points
    file.get_csv_line()
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() >= 3 and columns[0].is_valid_float() and columns[1].is_valid_float() and columns[2].is_valid_float():
            points.append({"x": float(columns[0]), "y": float(columns[1]), "y_error": float(columns[2])})
    file.close()
    return points


func _run_climate_co2(p: Dictionary) -> Dictionary:
    var mlo := _load_noaa_co2_series(NOAA_MLO_PATH, false)
    var global := _load_noaa_co2_series(NOAA_GLOBAL_PATH, true)
    if mlo.points.size() < 500 or global.points.size() < 400:
        return _error("NOAA CO₂ source data is missing or incomplete.")
    var baseline_year := int(round(float(p["baseline_year"])))
    var baseline_total := 0.0
    var baseline_count := 0
    var latest_mlo: Dictionary = mlo.points.back()
    var latest_global: Dictionary = global.points.back()
    for point: Dictionary in mlo.points:
        if int(point["year"]) == baseline_year:
            baseline_total += float(point["y"])
            baseline_count += 1
    if baseline_count == 0:
        return _error("The selected baseline year has no valid monthly measurements.")
    var baseline_mean := baseline_total / float(baseline_count)
    var latest_value := float(latest_mlo["y"])
    return {
        "status": "ok",
        "summary": "NOAA's Mauna Loa monthly record rises from " + String.num(baseline_mean, 2) + " ppm in " + str(baseline_year) + " to " + String.num(latest_value, 2) + " ppm in " + str(latest_mlo["date"]) + ". The app reports measurements and source-processed trends, not a climate forecast.",
        "metrics": {
            "baseline_year": baseline_year,
            "baseline_mean_ppm": baseline_mean,
            "latest_mlo_ppm": latest_value,
            "latest_mlo_month": str(latest_mlo["date"]),
            "absolute_change_ppm": latest_value - baseline_mean,
            "relative_change_percent": (latest_value / baseline_mean - 1.0) * 100.0,
            "latest_global_mean_ppm": float(latest_global["y"]),
            "mlo_monthly_observations": mlo.points.size(),
            "global_monthly_observations": global.points.size(),
            "source_updated_utc": "2026-12-27"
        },
        "assumptions": [
            "The MLO series is a station record at Mauna Loa Observatory, not a global average.",
            "The second series is NOAA's global marine-surface monthly mean, compiled with its own network coverage and uncertainty.",
            "The NOAA source trend column is provider-processed and shown separately from monthly average observations.",
            "Negative NOAA sentinel values are missing/quality metadata and are not treated as physical CO₂ concentrations.",
            "This dataset is observational climate evidence; the app does not generate a future climate projection."
        ],
        "series": [{"label": "NOAA raw monthly mean  /  Mauna Loa station", "x_unit": "decimal year", "y_unit": "CO₂ (ppm)", "points": mlo.points, "style": "line", "evidence_type": "observed"}],
        "reference_series": {
            "label": "NOAA raw monthly mean  /  global marine surface",
            "x_unit": "decimal year",
            "y_unit": "CO₂ (ppm)",
            "points": global.points,
            "style": "line",
            "evidence_type": "observed"
        },
        "additional_series": [{
            "label": "NOAA MLO deseasonalized trend  /  provider-processed field",
            "x_unit": "decimal year",
            "y_unit": "CO₂ trend (ppm)",
            "points": _load_noaa_trend_series(mlo.points),
            "style": "line"
        }]
    }



func _load_noaa_trend_series(monthly_points: Array) -> Array[Dictionary]:
    var trend_points: Array[Dictionary] = []
    for point: Dictionary in monthly_points:
        if point.has("trend") and float(point["trend"]) > 0.0:
            trend_points.append({"x": float(point["x"]), "y": float(point["trend"])})
    return trend_points


func _load_noaa_co2_series(path: String, is_global: bool) -> Dictionary:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(path):
        return {"points": points}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"points": points}
    file.get_csv_line()
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() < 4:
            continue
        if not columns[1].is_valid_float() or not columns[2].is_valid_float():
            continue
        var average := float(columns[2])
        var decimal_year := float(columns[1])
        if average <= 0.0:
            continue
        var year_month := str(columns[0])
        var trend_index := 3 if not is_global else 4
        var point := {"x": decimal_year, "y": average, "year": int(year_month.substr(0, 4)), "date": year_month}
        if trend_index < columns.size() and columns[trend_index].is_valid_float() and float(columns[trend_index]) > 0.0:
            point["trend"] = float(columns[trend_index])
        points.append(point)
    file.close()
    return {"points": points}


func _run_earthquake_catalog(p: Dictionary) -> Dictionary:
    var selected := _load_earthquake_events(int(round(float(p["start_year"]))), float(p["minimum_magnitude"]))
    var events: Array = selected.events
    if events.is_empty():
        return _error("No source-catalogue events match the selected year and magnitude filters.")
    var yearly_counts: Dictionary = selected.yearly_counts
    var years: Array = yearly_counts.keys()
    years.sort()
    var annual_points: Array[Dictionary] = []
    for year in years:
        annual_points.append({"x": float(year), "y": float(yearly_counts[year])})
    var epicentre_points: Array[Dictionary] = []
    var stride := maxi(1, int(ceil(float(events.size()) / 2500.0)))
    for index in range(events.size()):
        if index % stride != 0:
            continue
        var event: Dictionary = events[index]
        epicentre_points.append({
            "x": float(event["longitude"]),
            "y": float(event["latitude"]),
            "size": float(event["magnitude"]),
            "magnitude": float(event["magnitude"])
        })
    return {
        "status": "ok",
        "summary": str(events.size()) + " real USGS-ComCat events of magnitude " + String.num(float(p["minimum_magnitude"]), 1) + "+ are in the selected catalogue window from " + str(int(round(float(p["start_year"])))) + " to the 29 October 2026 snapshot.",
        "metrics": {
            "event_count": events.size(),
            "minimum_magnitude": float(p["minimum_magnitude"]),
            "start_year": int(round(float(p["start_year"]))),
            "snapshot_date": "2026-10-29",
            "largest_event_magnitude": float(selected.maximum_magnitude),
            "mean_event_magnitude": float(selected.mean_magnitude),
            "events_with_depth": int(selected.events_with_depth),
            "mean_reported_depth_km": float(selected.mean_depth_km)
        },
        "assumptions": [
            "Catalogue is a CC BY 4.0 attributed snapshot of USGS ComCat-derived event records; data snapshot date is 29 October 2026.",
            "The included source catalogue is worldwide preferred-magnitude M6+ events since 1900. User filters can raise the minimum magnitude and shorten the start year.",
            "The mission shows observed event counts and epicentres; it is not an earthquake prediction or hazard forecast.",
            "Historical network coverage, event detection, magnitude scales, and review practices changed through time. Different magnitude types are not perfectly interchangeable.",
            "Blank depth values remain missing and are not imputed."
        ],
        "series": [{"label": "Observed catalogue events per year", "x_unit": "year", "y_unit": "event count", "points": annual_points, "evidence_type": "catalogue"}],
        "reference_series": {
            "label": "USGS-ComCat event epicentres  /  sampled for display from real catalogue rows",
            "x_unit": "longitude (°)",
            "y_unit": "latitude (°)",
            "points": epicentre_points,
            "style": "scatter",
            "evidence_type": "catalogue"
        },
        "visualization_events": selected.display_events
    }


func _load_earthquake_events(start_year: int, minimum_magnitude: float) -> Dictionary:
    var events: Array[Dictionary] = []
    var display_events: Array[Dictionary] = []
    var yearly_counts: Dictionary = {}
    var maximum_magnitude := -INF
    var magnitude_sum := 0.0
    var depth_sum := 0.0
    var depth_count := 0
    if not FileAccess.file_exists(EARTHQUAKE_PATH):
        return {"events": events, "display_events": display_events, "yearly_counts": yearly_counts, "maximum_magnitude": 0.0, "mean_magnitude": 0.0, "events_with_depth": 0, "mean_depth_km": 0.0}
    var file := FileAccess.open(EARTHQUAKE_PATH, FileAccess.READ)
    if file == null:
        return {"events": events, "display_events": display_events, "yearly_counts": yearly_counts, "maximum_magnitude": 0.0, "mean_magnitude": 0.0, "events_with_depth": 0, "mean_depth_km": 0.0}
    file.get_csv_line()
    var source_index := 0
    while not file.eof_reached():
        var columns := file.get_csv_line()
        source_index += 1
        if columns.size() < 11:
            continue
        var timestamp := str(columns[0])
        if timestamp.length() < 4 or not timestamp.substr(0, 4).is_valid_int():
            continue
        var year := int(timestamp.substr(0, 4))
        if year < start_year or not columns[4].is_valid_float() or not columns[1].is_valid_float() or not columns[2].is_valid_float():
            continue
        var magnitude := float(columns[4])
        if magnitude < minimum_magnitude:
            continue
        var event := {
            "time": timestamp,
            "latitude": float(columns[1]),
            "longitude": float(columns[2]),
            "magnitude": magnitude,
            "place": str(columns[6]),
            "usgs_id": str(columns[7])
        }
        var has_depth := columns[3].is_valid_float()
        if has_depth:
            event["depth_km"] = float(columns[3])
            depth_sum += float(columns[3])
            depth_count += 1
        events.append(event)
        yearly_counts[year] = int(yearly_counts.get(year, 0)) + 1
        maximum_magnitude = maxf(maximum_magnitude, magnitude)
        magnitude_sum += magnitude
        if source_index % 7 == 0 or display_events.size() < 120:
            display_events.append(event)
    file.close()
    return {
        "events": events,
        "display_events": display_events,
        "yearly_counts": yearly_counts,
        "maximum_magnitude": maximum_magnitude if not events.is_empty() else 0.0,
        "mean_magnitude": magnitude_sum / float(events.size()) if not events.is_empty() else 0.0,
        "events_with_depth": depth_count,
        "mean_depth_km": depth_sum / float(depth_count) if depth_count > 0 else 0.0
    }


func _run_openflume_piv(p: Dictionary) -> Dictionary:
    var condition_code := int(round(float(p["gate_condition_code"])))
    var points := _load_openflume_piv_profile(condition_code)
    if points.size() != 58:
        return _error("The selected OpenFlume PIV profile is missing or incomplete.")
    var velocity_sum := 0.0
    var standard_deviation_sum := 0.0
    var minimum_velocity := INF
    var maximum_velocity := -INF
    for point: Dictionary in points:
        var velocity := float(point["y"])
        velocity_sum += velocity
        standard_deviation_sum += float(point["y_error"])
        minimum_velocity = minf(minimum_velocity, velocity)
        maximum_velocity = maxf(maximum_velocity, velocity)
    var mean_velocity := velocity_sum / float(points.size())
    var mean_reported_std := standard_deviation_sum / float(points.size())
    return {
        "status": "ok",
        "summary": "OpenFlume PIV condition " + str(condition_code) + " contains 58 measured horizontal-velocity samples. The mean of the recorded profile is " + String.num(mean_velocity, 3) + " cm/s; mean source-reported standard deviation is " + String.num(mean_reported_std, 3) + " cm/s.",
        "metrics": {
            "source_condition_code": condition_code,
            "measured_profile_samples": points.size(),
            "mean_horizontal_velocity_cm_s": mean_velocity,
            "minimum_horizontal_velocity_cm_s": minimum_velocity,
            "maximum_horizontal_velocity_cm_s": maximum_velocity,
            "mean_reported_standard_deviation_cm_s": mean_reported_std
        },
        "assumptions": [
            "All plotted velocity and standard-deviation values are from the OpenFlume source CSV, acquired using particle image velocimetry (PIV).",
            "The x-axis is the sample's row ordinal in the source file. The included CSV has no explicit physical coordinate; this axis must not be read as millimetres, depth or distance from the wall.",
            "The error bars represent the source's reported standard deviation (cm/s), not a confidence interval or standard error.",
            "The condition codes 09, 13, 17, 22, 27, 33 and 40 are preserved from the source filenames; no unit is inferred for the code.",
            "This is measured experimental profile exploration; no synthetic CFD solution or interpolated velocity field is generated."
        ],
        "series": [{
            "label": "MEASURED OPENFLUME PIV HORIZONTAL VELOCITY",
            "x_unit": "source sample order (unitless)",
            "y_unit": "horizontal velocity (cm/s)",
            "points": points,
            "style": "line",
            "evidence_type": "observed"
        }],
        "evidence_source": "Brown University Harris Lab OpenFlume repository / Experimental Validation / PIV speed sweep / CC BY-SA 4.0"
    }


func _load_openflume_piv_profile(condition_code: int) -> Array[Dictionary]:
    var points: Array[Dictionary] = []
    if not FileAccess.file_exists(OPENFLUME_PIV_PATH):
        return points
    var file := FileAccess.open(OPENFLUME_PIV_PATH, FileAccess.READ)
    if file == null:
        return points
    file.get_csv_line()
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() < 4:
            continue
        if not columns[0].is_valid_int() or not columns[1].is_valid_int():
            continue
        if int(columns[0]) != condition_code:
            continue
        if not columns[2].is_valid_float() or not columns[3].is_valid_float():
            continue
        points.append({
            "x": float(columns[1]),
            "y": float(columns[2]),
            "y_error": float(columns[3])
        })
    file.close()
    return points





func _run_exoplanet_population(p: Dictionary) -> Dictionary:
    if not FileAccess.file_exists(NASA_EXOPLANET_PATH):
        return _error("The NASA Exoplanet Archive snapshot is missing.")
    var file := FileAccess.open(NASA_EXOPLANET_PATH, FileAccess.READ)
    if file == null:
        return _error("The NASA Exoplanet Archive snapshot could not be opened.")
    var header := file.get_csv_line()
    var name_index := header.find("pl_name")
    var year_index := header.find("disc_year")
    var method_index := header.find("discoverymethod")
    var radius_index := header.find("pl_rade")
    var period_index := header.find("pl_orbper")
    var distance_index := header.find("sy_dist")
    var temperature_index := header.find("pl_eqt")
    if min(name_index, year_index, method_index, radius_index, period_index) < 0:
        file.close()
        return _error("NASA catalogue schema does not match the documented PSCompPars snapshot.")

    var minimum_year := int(round(float(p["minimum_discovery_year"])))
    var method_code := int(round(float(p["discovery_method_code"])))
    var maximum_radius := float(p["maximum_radius_earth"])
    var maximum_period := float(p["maximum_orbital_period_days"])
    var selected_method := _exoplanet_method_from_code(method_code)
    var points: Array[Dictionary] = []
    var visual_records: Array[Dictionary] = []
    var radii: Array[float] = []
    var periods: Array[float] = []
    var annual_counts: Dictionary = {}
    var method_counts: Dictionary = {}
    var total_catalogue_rows := 0
    var filtered_rows := 0

    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() <= max(radius_index, period_index, method_index, year_index, name_index):
            continue
        if not columns[year_index].is_valid_int():
            continue
        total_catalogue_rows += 1
        var year := int(columns[year_index])
        var method := str(columns[method_index]).strip_edges()
        if year < minimum_year:
            continue
        if method_code > 0 and method != selected_method and not (method_code == 7 and not ["Transit", "Radial Velocity", "Microlensing", "Imaging", "Transit Timing Variations", "Eclipse Timing Variations"].has(method)):
            continue
        if not columns[radius_index].is_valid_float() or not columns[period_index].is_valid_float():
            continue
        var radius := float(columns[radius_index])
        var period := float(columns[period_index])
        if radius <= 0.0 or radius > maximum_radius or period <= 0.0 or period > maximum_period:
            continue

        filtered_rows += 1
        annual_counts[year] = int(annual_counts.get(year, 0)) + 1
        method_counts[method] = int(method_counts.get(method, 0)) + 1
        radii.append(radius)
        periods.append(period)
        points.append({
            "x": log(period) / log(10.0),
            "y": radius,
            "size": clampf(sqrt(radius) * 2.4, 2.0, 8.0)
        })

        if visual_records.size() < 6451:
            var visual_record := {
                "name": str(columns[name_index]),
                "radius_earth": radius,
                "orbital_period_days": period,
                "discovery_method": method,
                "discovery_year": year
            }
            if distance_index >= 0 and columns.size() > distance_index and columns[distance_index].is_valid_float():
                visual_record["system_distance_pc"] = float(columns[distance_index])
            if temperature_index >= 0 and columns.size() > temperature_index and columns[temperature_index].is_valid_float():
                visual_record["equilibrium_temperature_k"] = float(columns[temperature_index])
            visual_records.append(visual_record)
    file.close()

    if filtered_rows < 2:
        return _error("No complete NASA catalogue rows match the selected filters.")

    radii.sort()
    periods.sort()
    var median_radius := _median_float_array(radii)
    var median_period := _median_float_array(periods)
    var years: Array = annual_counts.keys()
    years.sort()
    var annual_points: Array[Dictionary] = []
    for year in years:
        annual_points.append({"x": float(year), "y": float(annual_counts[year])})

    var representative_planets: Array[Dictionary] = []
    var bands: Array = [Vector2(0.2, 1.5), Vector2(1.5, 2.5), Vector2(2.5, 4.0), Vector2(4.0, 50.0)]
    var band_names := ["Terrestrial-size", "Super-Earth-size", "Sub-Neptune-size", "Giant-size"]
    for band_index in range(bands.size()):
        var band: Vector2 = bands[band_index]
        for record: Dictionary in visual_records:
            var radius := float(record["radius_earth"])
            if radius >= band.x and radius < band.y:
                var picked := record.duplicate(true)
                picked["display_class"] = band_names[band_index]
                representative_planets.append(picked)
                break

    var method_summary := ""
    for method_name in method_counts:
        method_summary += str(method_name) + ": " + str(method_counts[method_name]) + "  "
    return {
        "status": "ok",
        "summary": str(filtered_rows) + " NASA catalogue planets match the selected filters. Median radius is " + String.num(median_radius, 2) + " Earth radii; median orbital period is " + String.num(median_period, 2) + " days.",
        "metrics": {
            "source_catalogue_rows": total_catalogue_rows,
            "filtered_planet_count": filtered_rows,
            "median_planet_radius_earth": median_radius,
            "median_orbital_period_days": median_period,
            "minimum_discovery_year": minimum_year,
            "discovery_method_filter": "All" if method_code == 0 else selected_method if method_code < 7 else "Other methods",
            "discovery_method_counts": method_counts,
            "method_distribution_summary": method_summary.strip_edges()
        },
        "assumptions": [
            "Source is the NASA Exoplanet Archive PSCompPars confirmed-planet composite table snapshot downloaded 2026-11-03 (6,451 source rows).",
            "PSCompPars provides one composite row per planet for population analysis. NASA cautions that parameters within a row may be selected from different literature references and may not form one self-consistent published solution.",
            "The displayed x-axis is log10 of the source orbital period in days; the original source values are not altered.",
            "Catalogue rows without a positive radius and orbital period, or outside the requested filters, are excluded from the scatter plot. Missing values are not imputed.",
            "Discovery counts are aggregate counts of this fixed archive snapshot, not rates of future discoveries.",
            "Discovery methods have different selection biases. This catalogue is not an unbiased census of all planetary systems.",
            "The 3D atlas selects real catalogue rows but uses logarithmic visual spacing and non-physical planet scales. It is a visual index, not an orbital mechanics simulation."
        ],
        "series": [{
            "label": "NASA CONFIRMED EXOPLANET CATALOGUE",
            "x_unit": "log10 orbital period (days)",
            "y_unit": "planet radius (Earth radii)",
            "points": points,
            "style": "scatter",
            "evidence_type": "catalogue"
        }],
        "additional_series": [{
            "label": "NASA catalogue discoveries by year",
            "x_unit": "discovery year",
            "y_unit": "confirmed planets in snapshot",
            "points": annual_points,
            "style": "line",
            "evidence_type": "catalogue aggregation"
        }],
        "visualization_planets": representative_planets,
        "evidence_source": "NASA Exoplanet Archive / Planetary Systems Composite Parameters / snapshot 2026-11-03"
    }


func _exoplanet_method_from_code(code: int) -> String:
    match code:
        1: return "Transit"
        2: return "Radial Velocity"
        3: return "Microlensing"
        4: return "Imaging"
        5: return "Transit Timing Variations"
        6: return "Eclipse Timing Variations"
        _: return ""


func _median_float_array(values: Array[float]) -> float:
    if values.is_empty():
        return 0.0
    var middle := values.size() / 2
    if values.size() % 2 == 1:
        return values[middle]
    return (values[middle - 1] + values[middle]) * 0.5


func _run_monsoon_city(p: Dictionary) -> Dictionary:
    # A deliberately transparent, one-hectare teaching catchment. This is not a
    # calibrated hydrology model and must not be used for a real flood decision.
    const AREA_M2 := 10000.0
    const IMPERVIOUS_RUNOFF_FACTOR := 0.90
    const GREEN_RUNOFF_FACTOR := 0.10

    var rainfall_mm := float(p["rainfall_mm"])
    var duration_h := float(p["storm_duration_h"])
    var impervious_fraction := float(p["impervious_pct"]) / 100.0
    var green_fraction := minf(float(p["green_infrastructure_pct"]) / 100.0, impervious_fraction)
    var natural_pervious_fraction := 1.0 - impervious_fraction
    var remaining_hard_fraction := impervious_fraction - green_fraction
    var soil_infiltration := float(p["soil_infiltration_mm_h"])
    var rainfall_volume_m3 := rainfall_mm * AREA_M2 / 1000.0

    var natural_infiltration_depth := minf(rainfall_mm, soil_infiltration * duration_h)
    var green_infiltration_depth := minf(rainfall_mm, soil_infiltration * duration_h * 2.5)
    var natural_rain_m3 := rainfall_volume_m3 * natural_pervious_fraction
    var green_rain_m3 := rainfall_volume_m3 * green_fraction
    var hard_rain_m3 := rainfall_volume_m3 * remaining_hard_fraction

    var natural_infiltration_m3 := AREA_M2 * natural_pervious_fraction * natural_infiltration_depth / 1000.0
    var green_infiltration_m3 := AREA_M2 * green_fraction * green_infiltration_depth / 1000.0
    var hard_runoff_m3 := hard_rain_m3 * IMPERVIOUS_RUNOFF_FACTOR
    var natural_excess_m3 := maxf(natural_rain_m3 - natural_infiltration_m3, 0.0)
    var green_excess_m3 := maxf(green_rain_m3 - green_infiltration_m3, 0.0)
    var natural_runoff_m3 := natural_excess_m3 * 0.35
    var green_runoff_m3 := green_excess_m3 * GREEN_RUNOFF_FACTOR
    var generated_runoff_m3 := hard_runoff_m3 + natural_runoff_m3 + green_runoff_m3
    var infiltrated_m3 := natural_infiltration_m3 + green_infiltration_m3

    var storage_m3 := float(p["detention_storage_m3"])
    var drainage_capacity_m3 := float(p["drainage_capacity_m3_h"]) * duration_h
    var drainage_used_m3 := minf(generated_runoff_m3, drainage_capacity_m3)
    var detention_used_m3 := minf(storage_m3, maxf(generated_runoff_m3 - drainage_used_m3, 0.0))
    var overflow_m3 := maxf(generated_runoff_m3 - drainage_used_m3 - detention_used_m3, 0.0)
    var managed_runoff_m3 := drainage_used_m3 + detention_used_m3
    var other_surface_retention_m3 := maxf(rainfall_volume_m3 - infiltrated_m3 - generated_runoff_m3, 0.0)
    var detention_fill_fraction := detention_used_m3 / storage_m3 if storage_m3 > 0.0 else 0.0

    # Reference case removes both nature-based conversion and detention.
    var baseline_parameters := p.duplicate(true)
    baseline_parameters["green_infrastructure_pct"] = 0.0
    baseline_parameters["detention_storage_m3"] = 0.0
    var baseline := _calculate_monsoon_water_balance(baseline_parameters)
    var baseline_runoff_m3 := float(baseline["generated_runoff_m3"])
    var baseline_overflow_m3 := float(baseline["overflow_m3"])
    var baseline_infiltrated_m3 := float(baseline["infiltrated_m3"])
    var baseline_surface_retention_m3 := float(baseline["other_surface_retention_m3"])
    var runoff_reduction_pct := 0.0
    if baseline_runoff_m3 > 0.0:
        runoff_reduction_pct = (baseline_runoff_m3 - generated_runoff_m3) / baseline_runoff_m3 * 100.0

    var overflow_fraction := overflow_m3 / maxf(generated_runoff_m3, 1.0)
    var status := "WITHIN MODEL CAPACITY"
    if overflow_fraction > 0.35:
        status = "HIGH MODELLED OVERFLOW"
    elif overflow_m3 > 0.0:
        status = "MODELLED OVERFLOW"
    var chart_maximum := maxf(rainfall_volume_m3, 1.0)
    var points := [
        {"x": 0.0, "y": infiltrated_m3, "label": "Infiltrated"},
        {"x": 1.0, "y": generated_runoff_m3, "label": "Runoff"},
        {"x": 2.0, "y": other_surface_retention_m3, "label": "Retention"}
    ]
    var baseline_points := [
        {"x": 0.0, "y": baseline_infiltrated_m3, "label": "Infiltrated"},
        {"x": 1.0, "y": baseline_runoff_m3, "label": "Runoff"},
        {"x": 2.0, "y": baseline_surface_retention_m3, "label": "Retention"}
    ]
    var summary := "The intervention generates " + String.num(generated_runoff_m3, 1) + " m³ of runoff, compared with " + String.num(baseline_runoff_m3, 1) + " m³ in the baseline (" + String.num(runoff_reduction_pct, 1) + "% lower). Modelled overflow after drainage and detention is " + String.num(overflow_m3, 1) + " m³."
    return {
        "status": "ok",
        "summary": summary,
        "metrics": {
            "catchment_area_m2": AREA_M2,
            "rainfall_volume_m3": rainfall_volume_m3,
            "generated_runoff_m3": generated_runoff_m3,
            "infiltrated_volume_m3": infiltrated_m3,
            "detention_storage_m3": storage_m3,
            "drainage_available_volume_m3": drainage_capacity_m3,
            "drainage_used_m3": drainage_used_m3,
            "detention_used_m3": detention_used_m3,
            "detention_fill_fraction": detention_fill_fraction,
            "managed_runoff_m3": managed_runoff_m3,
            "other_surface_retention_m3": other_surface_retention_m3,
            "overflow_volume_m3": overflow_m3,
            "baseline_runoff_m3": baseline_runoff_m3,
            "baseline_overflow_m3": baseline_overflow_m3,
            "runoff_reduction_vs_baseline_percent": runoff_reduction_pct,
            "model_status": status
        },
        "assumptions": [
            "This is a transparent educational comparison model for a schematic 1 hectare catchment. It is not calibrated to a real neighbourhood or measured storm.",
            "Rainfall is spatially uniform over the catchment and constant in intensity for the selected duration.",
            "The remaining hard-surface fraction uses a 0.90 runoff factor. Natural pervious land uses a 0.35 factor on rainfall in excess of its infiltration capacity. Green infrastructure uses a 0.10 factor on its excess rainfall.",
            "Green infrastructure converts an equal area of hard surface into a permeable intervention area. Its infiltration capacity is set to 2.5 times the selected soil infiltration rate as an explicit teaching assumption.",
            "Drainage is applied first at a constant event-volume capacity; detention stores the residual up to its stated capacity. Surface retention implied by the runoff factors is reported separately and is not routed through time.",
            "Routing, surcharge, spatial flow paths, soil saturation history and time-varying rainfall are not represented.",
            "The displayed overflow is a comparative model output, not an inundation depth, flood probability, property-level risk estimate or engineering design result."
        ],
        "series": [{
            "label": "INTERVENTION / EVENT WATER BALANCE",
            "heading": "INTERVENTION / MODELLED WATER BALANCE",
            "x_unit": "water-balance component",
            "y_unit": "event water volume (m³)",
            "y_max": chart_maximum,
            "points": points,
            "style": "bar",
            "evidence_type": "calculated"
        }],
        "reference_series": {
            "label": "BASELINE / NO GREEN INFRASTRUCTURE OR DETENTION",
            "heading": "BASELINE / MODELLED WATER BALANCE",
            "x_unit": "water-balance component",
            "y_unit": "event water volume (m³)",
            "y_max": chart_maximum,
            "points": baseline_points,
            "style": "bar",
            "evidence_type": "calculated"
        },
        "evidence_source": "RIGOR educational catchment model v1.0 / schematic model / no site observations"
    }


func _calculate_monsoon_water_balance(p: Dictionary) -> Dictionary:
    const AREA_M2 := 10000.0
    var rainfall_mm := float(p["rainfall_mm"])
    var duration_h := float(p["storm_duration_h"])
    var impervious_fraction := float(p["impervious_pct"]) / 100.0
    var green_fraction := minf(float(p["green_infrastructure_pct"]) / 100.0, impervious_fraction)
    var natural_fraction := 1.0 - impervious_fraction
    var remaining_hard_fraction := impervious_fraction - green_fraction
    var infiltration_rate := float(p["soil_infiltration_mm_h"])
    var rain_volume := rainfall_mm * AREA_M2 / 1000.0
    var natural_infiltration := AREA_M2 * natural_fraction * minf(rainfall_mm, infiltration_rate * duration_h) / 1000.0
    var green_infiltration := AREA_M2 * green_fraction * minf(rainfall_mm, infiltration_rate * duration_h * 2.5) / 1000.0
    var hard_runoff := rain_volume * remaining_hard_fraction * 0.90
    var natural_runoff := maxf(rain_volume * natural_fraction - natural_infiltration, 0.0) * 0.35
    var green_runoff := maxf(rain_volume * green_fraction - green_infiltration, 0.0) * 0.10
    var runoff := hard_runoff + natural_runoff + green_runoff
    var overflow := maxf(runoff - float(p["detention_storage_m3"]) - float(p["drainage_capacity_m3_h"]) * duration_h, 0.0)
    return {
        "rainfall_volume_m3": rain_volume,
        "generated_runoff_m3": runoff,
        "infiltrated_m3": natural_infiltration + green_infiltration,
        "other_surface_retention_m3": maxf(rain_volume - (natural_infiltration + green_infiltration) - runoff, 0.0),
        "overflow_m3": overflow
    }


func _run_battery_ocv(p: Dictionary) -> Dictionary:
    var battery_index := int(round(float(p["battery_index"])))
    var conditioning_code := int(round(float(p["conditioning_code"])))
    var soc_percent := int(round(float(p["soc_percent"])))
    var metadata: Dictionary = BATTERY_METADATA[battery_index]
    var selected := _load_battery_ocv_trace(battery_index, conditioning_code, soc_percent)
    var points: Array = selected.get("points", [])
    if points.size() != 1441:
        return _error(str(selected.get("message", "The selected battery/SOC combination is not present in the source dataset.")))

    var opposite_code := 1 - conditioning_code
    var opposite := _load_battery_ocv_trace(battery_index, opposite_code, soc_percent)
    var opposite_points: Array = opposite.get("points", [])
    var initial_voltage := float(points[0]["y"])
    var one_hour_voltage := _battery_voltage_at(points, 1.0)
    var six_hour_voltage := _battery_voltage_at(points, 6.0)
    var final_voltage := float(points.back()["y"])
    var duration_hours := float(points.back()["x"])
    var condition_label := "charge-conditioned" if conditioning_code == 0 else "discharge-conditioned"
    var reference: Dictionary = {}
    if opposite_points.size() == 1441:
        reference = {
            "label": "OPPOSITE CONDITIONING / REAL SOURCE MEASUREMENTS",
            "x_unit": "relaxation time (h)",
            "y_unit": "open-circuit voltage (V)",
            "points": opposite_points,
            "style": "line",
            "evidence_type": "observed"
        }
    var summary := str(metadata["cell_id"]) + " / " + str(metadata["chemistry"]) + " / " + str(soc_percent) + "% SOC / " + condition_label + ". Measured OCV changes from " + String.num(initial_voltage, 4) + " V to " + String.num(final_voltage, 4) + " V across " + String.num(duration_hours, 1) + " h."
    if opposite_points.is_empty():
        summary += " No opposite-conditioning trace exists for this SOC in the published source file."
    return {
        "status": "ok",
        "summary": summary,
        "metrics": {
            "battery_index": battery_index,
            "battery_id": str(metadata["cell_id"]),
            "chemistry": str(metadata["chemistry"]),
            "manufacturer_source_code": BATTERY_SOURCE_CODES[battery_index],
            "nominal_capacity_mAh": float(metadata["capacity_mah"]),
            "nominal_voltage_V": float(metadata["nominal_voltage_v"]),
            "internal_resistance_mOhm": float(metadata["internal_resistance_mohm"]),
            "conditioning": "charge" if conditioning_code == 0 else "discharge",
            "soc_percent": soc_percent,
            "initial_ocv_V": initial_voltage,
            "ocv_after_1h_V": one_hour_voltage,
            "ocv_after_6h_V": six_hour_voltage,
            "ocv_after_24h_V": final_voltage,
            "total_relaxation_change_mV": (final_voltage - initial_voltage) * 1000.0,
            "source_samples": points.size(),
            "source_sampling_interval_minutes": 1.0
        },
        "assumptions": [
            "Every point in the plot is read directly from the selected 24-hour OCV source CSV. No point is generated, smoothed, resampled, or interpolated.",
            "The source measurement starts after charge/discharge conditioning when the source/load is disconnected; this is an OCV relaxation trace, not a load-under-current voltage curve.",
            "The source reports ambient temperature 23 °C ± 2 °C, ambient relative humidity 65 ± 20% RH, a 60-second sampling interval, and 10 GΩ instrument input impedance.",
            "Cell chemistry, nominal capacity, nominal voltage and internal resistance are source-reported metadata; they are not recalculated by RIGOR.",
            "Where a same-cell, same-SOC opposite-conditioning trace exists, it is shown as a separate source-measured comparison. Missing SOC traces are not estimated.",
            "The app does not claim to estimate state of charge, state of health, remaining useful life, or battery safety from this relaxation record."
        ],
        "series": [{
            "label": "MEASURED OPEN-CIRCUIT VOLTAGE / " + str(metadata["cell_id"]) + " / " + str(soc_percent) + "% SOC",
            "x_unit": "relaxation time (h)",
            "y_unit": "open-circuit voltage (V)",
            "points": points,
            "style": "line",
            "evidence_type": "observed"
        }],
        "reference_series": reference,
        "battery_metadata": metadata,
        "visualization_battery_index": battery_index,
        "evidence_source": "Voicila et al. / IEEE DataPort DOI 10.21227/651q-8v82 / CC BY 4.0"
    }


func _load_battery_ocv_trace(battery_index: int, conditioning_code: int, soc_percent: int) -> Dictionary:
    if battery_index < 1 or battery_index >= BATTERY_SOURCE_CODES.size():
        return {"points": [], "message": "Unknown battery index."}
    var condition := "charge" if conditioning_code == 0 else "discharge"
    var code := str(BATTERY_SOURCE_CODES[battery_index])
    var path := BATTERY_DATA_DIR.path_join("ocv_relaxation_24h__24h_" + condition + "_" + code + ".csv")
    if not FileAccess.file_exists(path):
        return {"points": [], "message": "The selected source CSV is missing."}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"points": [], "message": "The selected source CSV could not be opened."}
    var headers := file.get_csv_line()
    var column_name := str(BATTERY_METADATA[battery_index]["cell_id"]) + "_OCV_V_" + ("%02d" % soc_percent) + "-SOC"
    var value_index := headers.find(column_name)
    if value_index < 0:
        file.close()
        return {"points": [], "message": "This cell and conditioning mode do not contain a measured " + str(soc_percent) + "% SOC trace. Select an SOC level listed in that CSV's source README."}
    var points: Array[Dictionary] = []
    while not file.eof_reached():
        var columns := file.get_csv_line()
        if columns.size() <= value_index or columns.is_empty():
            continue
        if not columns[0].is_valid_float() or not columns[value_index].is_valid_float():
            continue
        points.append({"x": float(columns[0]), "y": float(columns[value_index])})
    file.close()
    return {"points": points, "source_column": column_name, "path": path}


func _battery_voltage_at(points: Array, hour: float) -> float:
    var closest_value := float(points[0]["y"])
    var closest_delta := INF
    for point: Dictionary in points:
        var delta := absf(float(point["x"]) - hour)
        if delta < closest_delta:
            closest_delta = delta
            closest_value = float(point["y"])
        if delta < 0.0001:
            break
    return closest_value



func _error(message: String) -> Dictionary:
    return {"status": "error", "summary": message, "metrics": {}, "assumptions": []}
