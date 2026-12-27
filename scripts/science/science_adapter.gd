extends RefCounted
class_name RigorScienceAdapter

const MODEL_VERSION := "rigor-science-1.0.0"
const EXPERIMENTAL_PENDULUM_PATH := "res://data/experimental/pendulum/len1_cond1_1.csv"
const G := 9.80665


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
            result = _run_reaction_landscape(parameters)
        &"diffusion":
            result = _run_diffusion(parameters)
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
            bounds = {
                "activation_energy_kj_mol": Vector2(10.0, 180.0),
                "reaction_enthalpy_kj_mol": Vector2(-120.0, 120.0),
                "reaction_progress": Vector2(0.0, 100.0)
            }
        &"diffusion":
            bounds = {
                "diffusivity_m2_s": Vector2(0.000000000001, 0.00000001),
                "domain_length_m": Vector2(0.000001, 0.001),
                "initial_concentration": Vector2(0.1, 2.0),
                "elapsed_s": Vector2(0.1, 120.0)
            }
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

    var metrics := {
        "small_angle_period_s": small_angle_period,
        "finite_amplitude_period_s": exact_period,
        "approximation_error_percent": delta_percent,
        "initial_angle_deg": angle_deg,
        "gravity_m_s2": gravity
    }
    var assumptions := [
        "Ideal simple pendulum: point mass, massless inextensible string, no pivot friction, and no air drag.",
        "Finite-amplitude period uses the complete elliptic integral evaluated by the arithmetic-geometric mean.",
        "The comparison formula is T₀ = 2π√(L/g), valid in the small-angle limit.",
        "The plotted trajectory is a deterministic fourth-order Runge–Kutta integration of θ¨ + (g/L)sin(θ) = 0.",
        "This theoretical run is distinct from the archived sensor experiment included as a reference trace."
    ]
    var result := {
        "status": "ok",
        "summary": "At " + String.num(angle_deg, 1) + "°, the finite-amplitude period is " + String.num(exact_period, 4) + " s, " + String.num(delta_percent, 2) + "% longer than the small-angle estimate.",
        "metrics": metrics,
        "assumptions": assumptions,
        "series": [{"label": "Ideal finite-amplitude model", "x_unit": "s", "y_unit": "angle (°)", "points": points}],
        "reference_series": _load_experimental_pendulum_trace()
    }
    return result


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


func _load_experimental_pendulum_trace() -> Array:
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
        if columns.size() >= 3 and index % 5 == 0:
            points.append({
                "x": float(columns[0]),
                "y": rad_to_deg(float(columns[1]))
            })
        index += 1
    file.close()
    return points


func _run_beam(p: Dictionary) -> Dictionary:
    var span := float(p["span_m"])
    var load := float(p["load_n"])
    var youngs_modulus_pa := float(p["youngs_modulus_gpa"]) * 1e9
    var second_moment := float(p["second_moment_m4"])
    var deflection_m := load * pow(span, 3.0) / (48.0 * youngs_modulus_pa * second_moment)
    var max_moment_nm := load * span / 4.0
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
    return {
        "status": "ok",
        "summary": "The ideal simply supported beam deflects " + String.num(deflection_m * 1000.0, 3) + " mm at mid-span under the specified central point load.",
        "metrics": {
            "midspan_deflection_mm": deflection_m * 1000.0,
            "maximum_bending_moment_Nm": max_moment_nm,
            "flexural_rigidity_Nm2": youngs_modulus_pa * second_moment
        },
        "assumptions": [
            "Euler–Bernoulli beam theory; linear elastic, homogeneous, prismatic beam.",
            "Simply supported ends and a static central point load.",
            "Small deflection, no shear deformation, no self-weight, and no plasticity.",
            "The model is for education only and is not a structural design or safety assessment."
        ],
        "series": [{"label": "Calculated elastic deflection", "x_unit": "position (m)", "y_unit": "deflection (mm)", "points": points}]
    }


func _run_reaction_landscape(p: Dictionary) -> Dictionary:
    var activation := float(p["activation_energy_kj_mol"])
    var enthalpy := float(p["reaction_enthalpy_kj_mol"])
    var progress := float(p["reaction_progress"]) / 100.0
    var energy_at_progress := _reaction_energy(progress, activation, enthalpy)
    var points: Array[Dictionary] = []
    for index in range(101):
        var x := float(index) / 100.0
        points.append({"x": x * 100.0, "y": _reaction_energy(x, activation, enthalpy)})
    return {
        "status": "ok",
        "summary": "The profile has a " + String.num(activation, 1) + " kJ/mol forward activation barrier and a reaction enthalpy of " + String.num(enthalpy, 1) + " kJ/mol.",
        "metrics": {
            "forward_activation_energy_kJ_mol": activation,
            "reaction_enthalpy_kJ_mol": enthalpy,
            "energy_at_selected_progress_kJ_mol": energy_at_progress,
            "reverse_activation_energy_kJ_mol": activation - enthalpy
        },
        "assumptions": [
            "This is a parameterized reaction-coordinate teaching profile, not measured spectroscopy or a quantum-chemistry calculation.",
            "Reactant energy is the zero reference; product energy is the specified reaction enthalpy.",
            "A piecewise smooth cubic profile places the transition-state maximum at the specified forward activation barrier.",
            "The profile communicates energy relationships only; it does not predict reaction rates or mechanisms."
        ],
        "series": [{"label": "Parameterized reaction-coordinate profile", "x_unit": "reaction progress (%)", "y_unit": "relative energy (kJ/mol)", "points": points}]
    }


func _reaction_energy(progress: float, activation: float, enthalpy: float) -> float:
    var x := clampf(progress, 0.0, 1.0)
    if x <= 0.5:
        var u := x * 2.0
        var smooth := u * u * (3.0 - 2.0 * u)
        return activation * smooth
    var v := (x - 0.5) * 2.0
    var smooth_product := v * v * (3.0 - 2.0 * v)
    return activation + (enthalpy - activation) * smooth_product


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
    var centre_concentration := float(points[50]["y"])
    return {
        "status": "ok",
        "summary": "After " + String.num(elapsed, 2) + " s, the concentration profile has smoothed by diffusion while total mass is conserved under no-flux boundaries.",
        "metrics": {
            "centre_concentration_relative": centre_concentration,
            "initial_mean_concentration_relative": initial_concentration * 0.5,
            "diffusion_length_mm": sqrt(2.0 * diffusivity * elapsed) * 1000.0,
            "elapsed_time_s": elapsed
        },
        "assumptions": [
            "One-dimensional Fickian diffusion with constant diffusivity.",
            "Finite domain with no-flux (Neumann) boundaries at both ends.",
            "Initial condition is a left-half step profile: concentration C₀ on the left half and zero on the right.",
            "The cosine-series solution is truncated at 100 modes; this is a continuum model, not particle-tracking data.",
            "The model is a simplified transport lesson and not a biological/clinical prediction."
        ],
        "series": [{"label": "Analytical diffusion profile", "x_unit": "position (mm)", "y_unit": "relative concentration", "points": points}]
    }


func _error(message: String) -> Dictionary:
    return {"status": "error", "summary": message, "metrics": {}, "assumptions": []}
