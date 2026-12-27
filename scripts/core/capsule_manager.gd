extends RefCounted
class_name RigorCapsuleManager

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const SCHEMA_VERSION := 1
const MAX_CAPSULE_BYTES := 262144


static func build_blind_protocol(mission_id: StringName, parameters: Dictionary) -> Dictionary:
    return {
        "format": "rigor-blind-protocol",
        "schema_version": SCHEMA_VERSION,
        "mission_id": String(mission_id),
        "created_utc": Time.get_datetime_string_from_system(true),
        "parameters": parameters.duplicate(true),
        "protocol_note": "Protocol only. The original learner's prediction and outcome are intentionally excluded."
    }


static func validate_protocol(protocol: Dictionary) -> Dictionary:
    if str(protocol.get("format", "")) != "rigor-blind-protocol":
        return {"ok": false, "message": "This is not a RIGOR blind protocol."}
    var raw_version: Variant = protocol.get("schema_version", null)
    var valid_version := (raw_version is int and int(raw_version) == SCHEMA_VERSION) or (raw_version is float and is_equal_approx(float(raw_version), float(SCHEMA_VERSION)))
    if not valid_version:
        return {"ok": false, "message": "Unsupported capsule schema version."}
    if protocol.has("prediction") or protocol.has("result"):
        return {"ok": false, "message": "Blind protocol must not contain a prediction or result."}
    var mission_id := StringName(str(protocol.get("mission_id", "")))
    var mission := MissionCatalogScript.get_by_id(mission_id)
    if mission == null:
        return {"ok": false, "message": "Capsule contains an unknown mission ID."}
    var parameters: Variant = protocol.get("parameters", null)
    if not (parameters is Dictionary) or parameters.is_empty():
        return {"ok": false, "message": "Capsule parameters are missing."}
    var param_specs: Dictionary = {}
    for spec: Dictionary in mission.parameters:
        param_specs[str(spec.get("id", ""))] = spec
    for key: Variant in parameters:
        if not (key is String) or not param_specs.has(str(key)):
            return {"ok": false, "message": "Capsule contains an unknown parameter key: " + str(key)}
        var raw_value: Variant = parameters[key]
        if not (raw_value is float or raw_value is int):
            return {"ok": false, "message": "Capsule parameter values must be numeric."}
        var value := float(raw_value)
        if not is_finite(value):
            return {"ok": false, "message": "Capsule contains a non-finite parameter."}
        var spec: Dictionary = param_specs[str(key)]
        var min_val := float(spec.get("min", -INF))
        var max_val := float(spec.get("max", INF))
        if value < min_val or value > max_val:
            return {"ok": false, "message": "Capsule parameter '" + str(key) + "' is outside the validated range."}
        if spec.has("options"):
            var matched := false
            for option: Variant in spec.options:
                var option_value := float(option.get("value", 0.0)) if option is Dictionary else float(option)
                if is_equal_approx(value, option_value):
                    matched = true
                    break
            if not matched:
                return {"ok": false, "message": "Capsule parameter '" + str(key) + "' is not a valid option."}
    for required_key: String in param_specs:
        if not parameters.has(required_key):
            return {"ok": false, "message": "Capsule is missing required parameter: " + required_key}
    return {"ok": true, "message": "Protocol validated."}


static func save_protocol(path: String, protocol: Dictionary) -> Dictionary:
    var validation := validate_protocol(protocol)
    if not bool(validation.ok):
        return validation
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return {"ok": false, "message": "Could not write capsule: " + error_string(FileAccess.get_open_error())}
    file.store_string(JSON.stringify(protocol, "\t"))
    file.close()
    return {"ok": true, "path": path, "message": "Blind protocol saved."}


static func load_protocol(path: String) -> Dictionary:
    if not FileAccess.file_exists(path):
        return {"ok": false, "message": "Capsule file does not exist."}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"ok": false, "message": "Could not read capsule."}
    if file.get_length() > MAX_CAPSULE_BYTES:
        file.close()
        return {"ok": false, "message": "Capsule file is too large (max 256 KB)."}
    var parser := JSON.new()
    var parse_error := parser.parse(file.get_as_text())
    file.close()
    if parse_error != OK:
        return {"ok": false, "message": "Invalid JSON at line " + str(parser.get_error_line()) + ": " + parser.get_error_message()}
    if not (parser.data is Dictionary):
        return {"ok": false, "message": "Capsule root must be a JSON object."}
    var protocol: Dictionary = parser.data
    var validation := validate_protocol(protocol)
    if not bool(validation.ok):
        return validation
    return {"ok": true, "protocol": protocol, "message": "Blind protocol imported."}


static func compare_results(reference: Dictionary, replica: Dictionary, relative_tolerance: float = 0.02) -> Dictionary:
    var reference_metrics: Variant = reference.get("metrics", {})
    var replica_metrics: Variant = replica.get("metrics", {})
    if not (reference_metrics is Dictionary) or not (replica_metrics is Dictionary):
        return {"ok": false, "message": "Both results must contain metric dictionaries."}
    var comparisons: Array[Dictionary] = []
    var all_within := true
    for key: Variant in reference_metrics:
        if not replica_metrics.has(key):
            continue
        if not (reference_metrics[key] is int or reference_metrics[key] is float):
            continue
        if not (replica_metrics[key] is int or replica_metrics[key] is float):
            continue
        var original := float(reference_metrics[key])
        var repeated := float(replica_metrics[key])
        var scale := maxf(absf(original), 1e-9)
        var relative_error := absf(repeated - original) / scale
        var passed := relative_error <= relative_tolerance
        all_within = all_within and passed
        comparisons.append({
            "metric": str(key),
            "reference": original,
            "replica": repeated,
            "relative_error_percent": relative_error * 100.0,
            "within_tolerance": passed
        })
    if comparisons.is_empty():
        return {"ok": false, "message": "No common numeric metrics were available to compare."}
    return {
        "ok": true,
        "within_tolerance": all_within,
        "relative_tolerance_percent": relative_tolerance * 100.0,
        "comparisons": comparisons
    }
