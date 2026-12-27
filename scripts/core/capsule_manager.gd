extends RefCounted
class_name RigorCapsuleManager

const SCHEMA_VERSION := 1
const VALID_MISSIONS := [&"pendulum", &"beam", &"reaction_landscape", &"diffusion", &"climate_co2", &"earthquake_catalog", &"openflume_piv"]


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
    if int(protocol.get("schema_version", -1)) != SCHEMA_VERSION:
        return {"ok": false, "message": "Unsupported capsule schema version."}
    var mission_id := StringName(str(protocol.get("mission_id", "")))
    if not VALID_MISSIONS.has(mission_id):
        return {"ok": false, "message": "Capsule contains an unknown mission ID."}
    var parameters: Variant = protocol.get("parameters", null)
    if not (parameters is Dictionary) or parameters.is_empty():
        return {"ok": false, "message": "Capsule parameters are missing."}
    for key: Variant in parameters:
        if not (parameters[key] is float or parameters[key] is int):
            return {"ok": false, "message": "Capsule parameter values must be numeric."}
        if not is_finite(float(parameters[key])):
            return {"ok": false, "message": "Capsule contains a non-finite parameter."}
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
