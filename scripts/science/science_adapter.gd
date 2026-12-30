extends RefCounted
class_name RigorScienceAdapter

## Educational first-order Arrhenius fit for acetaldehyde shock-tube decomposition.
## The validated fit is limited to the source record's 1250–1650 K interval.
## Values outside that interval are not accepted as experiment runs.

const MODEL_VERSION := "rigor-chemistry-arrhenius-2.0.0"
const EXPERIMENTAL_CHEMISTRY_PATH := "res://data/experimental/chemistry/nist_2008_bentz_striebel_rate_table.csv"

const PRE_EXPONENTIAL_FACTOR_S_1 := 2.8e14
const ACTIVATION_ENERGY_J_MOL := 309049.0
const GAS_CONSTANT_J_MOL_K := 8.314462618
const FIT_MIN_TEMPERATURE_K := 1250.0
const FIT_MAX_TEMPERATURE_K := 1650.0
const SERIES_SAMPLE_COUNT := 101


static func calculate_rate_constant(temperature_k: float) -> float:
    if not is_finite(temperature_k) or temperature_k <= 0.0:
        return NAN
    return PRE_EXPONENTIAL_FACTOR_S_1 * exp(-ACTIVATION_ENERGY_J_MOL / (GAS_CONSTANT_J_MOL_K * temperature_k))


func run_experiment(mission_id: StringName, parameters: Dictionary, prediction: Dictionary = {}) -> Dictionary:
    if mission_id != &"reaction_landscape":
        return _error("Only the Chemistry Wing reaction-kinetics model is shipped in this build.")
    var validation := _validate_parameters(parameters)
    if not bool(validation.get("ok", false)):
        return _error(str(validation.get("message", "Invalid experiment parameters.")))

    var temperature := float(parameters["temperature_k"])
    var rate_constant := calculate_rate_constant(temperature)
    var points: Array[Dictionary] = []
    for index in range(SERIES_SAMPLE_COUNT):
        var sample_temperature := lerpf(FIT_MIN_TEMPERATURE_K, FIT_MAX_TEMPERATURE_K, float(index) / float(SERIES_SAMPLE_COUNT - 1))
        points.append({
            "x": sample_temperature,
            "y": calculate_rate_constant(sample_temperature)
        })

    var reference_points := _load_nist_rate_table()
    if reference_points.is_empty():
        return _error("The bundled NIST reference table is missing or unreadable.")

    return {
        "status": "ok",
        "summary": "At " + String.num(temperature, 0) + " K, the NIST-backed Arrhenius fit gives k = " + String.num_scientific(rate_constant) + " s⁻¹.",
        "mission_id": String(mission_id),
        "model_version": MODEL_VERSION,
        "prediction": prediction.duplicate(true),
        "parameters": parameters.duplicate(true),
        "metrics": {
            "temperature_K": temperature,
            "rate_constant_s_1": rate_constant,
            "pre_exponential_factor_s_1": PRE_EXPONENTIAL_FACTOR_S_1,
            "activation_energy_kJ_mol": ACTIVATION_ENERGY_J_MOL / 1000.0,
            "reaction_order": 1.0
        },
        "assumptions": [
            "Reaction: CH₃CHO → CH₃· + HCO·; first-order unimolecular gas-phase decomposition.",
            "Published fit: k = A exp(−Ea/RT), A = 2.8×10¹⁴ s⁻¹ and Ea = 309.049 kJ/mol.",
            "The source record describes shock-tube absolute-rate measurements at 2.90 bar over 1250–1650 K.",
            "The bundled NIST reference markers are tabulated values calculated from the published fit, not independent raw detector samples.",
            "The fit is not validated for room-temperature or solution-phase chemistry; the 1700 K transfer case is deliberately outside this fit interval."
        ],
        "series": [{
            "label": "NIST-backed Arrhenius expression",
            "x_unit": "temperature (K)",
            "y_unit": "rate constant (s⁻¹)",
            "points": points
        }],
        "reference_series": {
            "label": "NIST tabulated rate constants / calculated from fit",
            "x_unit": "temperature (K)",
            "y_unit": "rate constant (s⁻¹)",
            "points": reference_points,
            "style": "scatter",
            "evidence_type": "calculated"
        }
    }


func _validate_parameters(parameters: Dictionary) -> Dictionary:
    if not parameters.has("temperature_k"):
        return {"ok": false, "message": "Missing required parameter: temperature_k"}
    var raw_value: Variant = parameters["temperature_k"]
    if not (raw_value is int or raw_value is float):
        return {"ok": false, "message": "Reaction temperature must be numeric."}
    var temperature := float(raw_value)
    if not is_finite(temperature):
        return {"ok": false, "message": "Reaction temperature must be finite."}
    if temperature < FIT_MIN_TEMPERATURE_K or temperature > FIT_MAX_TEMPERATURE_K:
        return {"ok": false, "message": "Temperature is outside the validated 1250–1650 K fit interval. Treat this as extrapolation, not a model result."}
    return {"ok": true}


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


func _error(message: String) -> Dictionary:
    return {
        "status": "error",
        "summary": message,
        "mission_id": StringName("reaction_landscape"),
        "model_version": MODEL_VERSION
    }
