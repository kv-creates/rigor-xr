extends RefCounted
class_name RigorScienceAdapter

const MODEL_VERSION := "rigor-science-1.3.0"
const EXPERIMENTAL_PENDULUM_PATH := "res://data/experimental/pendulum/len1_cond1_1.csv"
const EXPERIMENTAL_BEAM_PATH := "res://data/experimental/beam/cantilever_acceleration_downsampled.csv"
const EXPERIMENTAL_CHEMISTRY_PATH := "res://data/experimental/chemistry/nist_2008_bentz_striebel_rate_table.csv"
const EXPERIMENTAL_DIFFUSION_PATH := "res://data/experimental/diffusion/measured_alexa647_coefficients.csv"
const NOAA_MLO_PATH := "res://data/experimental/environment/noaa_mlo_monthly_co2.csv"
const NOAA_GLOBAL_PATH := "res://data/experimental/environment/noaa_global_monthly_co2.csv"
const EARTHQUAKE_PATH := "res://data/experimental/geoscience/usgs_world_m6_plus_since_1900.csv"
const OPENFLUME_PIV_PATH := "res://data/experimental/hydraulics/openflume_piv_speed_profiles.csv"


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
                "length_m": Vector2(0.35, 2.0),
                "initial_angle_deg": Vector2(5.0, 85.0),
                "gravity_m_s2": Vector2(1.0, 20.0)
            }
        &"beam":
            bounds = {
                "span_m": Vector2(0.5, 5.0),
                "load_n": Vector2(50.0, 5000.0),
                "youngs_modulus_gpa": Vector2(1.0, 300.0),
                "second_moment_m4": Vector2(0.000001, 0.0002)
            }
        &"reaction_landscape":
            bounds = {"temperature_k": Vector2(1250.0, 1650.0)}
        &"diffusion":
            bounds = {
                "diffusivity_m2_s": Vector2(0.000000000001, 0.00000001),
                "domain_length_m": Vector2(0.000001, 0.001),
                "initial_concentration": Vector2(0.1, 2.0),
                "elapsed_s": Vector2(0.1, 120.0)
            }
        &"climate_co2":
            bounds = {"baseline_year": Vector2(1958.0, 2024.0)}
        &"earthquake_catalog":
            bounds = {
                "start_year": Vector2(1900.0, 2026.0),
                "minimum_magnitude": Vector2(6.0, 9.0)
            }
        &"openflume_piv":
            bounds = {"gate_condition_code": Vector2(9.0, 40.0)}
        _:
            return {"ok": false, "message": "No validated model exists for this mission."}

    for key: String in bounds:
        if not p.has(key):
            return {"ok": false, "message": "Missing required parameter: " + key}
        var value := float(p[key])
        if not is_finite(value):
            return {"ok": false, "message": "Parameter is not finite: " + key}
        var limits: Vector2 = bounds[key]
        if value < limits.x or value > limits.y:
            return {"ok": false, "message": key + " is outside the validated educational range."}
    if mission_id == &"openflume_piv" and not [9, 13, 17, 22, 27, 33, 40].has(int(round(float(p["gate_condition_code"])))):
        return {"ok": false, "message": "Select one of the seven measured OpenFlume source condition codes."}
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
            "points": reference_points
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
            "style": "line"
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
            "style": "scatter"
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
            "style": "scatter"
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
        "series": [{"label": "NOAA raw monthly mean  /  Mauna Loa station", "x_unit": "decimal year", "y_unit": "CO₂ (ppm)", "points": mlo.points, "style": "line"}],
        "reference_series": {
            "label": "NOAA raw monthly mean  /  global marine surface",
            "x_unit": "decimal year",
            "y_unit": "CO₂ (ppm)",
            "points": global.points,
            "style": "line"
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
        "series": [{"label": "Observed catalogue events per year", "x_unit": "year", "y_unit": "event count", "points": annual_points}],
        "reference_series": {
            "label": "USGS-ComCat event epicentres  /  sampled for display from real catalogue rows",
            "x_unit": "longitude (°)",
            "y_unit": "latitude (°)",
            "points": epicentre_points,
            "style": "scatter"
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
            "style": "line"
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




func _error(message: String) -> Dictionary:
    return {"status": "error", "summary": message, "metrics": {}, "assumptions": []}
