extends RefCounted
class_name RigorLearningProgress

const PROGRESS_PATH := "user://learning_progress.json"
const SCHEMA := "rigor-xr.learning-progress"


static func load_records() -> Dictionary:
    if not FileAccess.file_exists(PROGRESS_PATH):
        return {}
    var file := FileAccess.open(PROGRESS_PATH, FileAccess.READ)
    if file == null:
        return {}
    var parser := JSON.new()
    var error := parser.parse(file.get_as_text())
    file.close()
    if error != OK or not (parser.data is Dictionary):
        return {}
    var data: Dictionary = parser.data
    if str(data.get("schema", "")) != SCHEMA:
        return {}
    var experiences: Variant = data.get("experiences", {})
    return experiences if experiences is Dictionary else {}


static func record_completion(mission_id: StringName, score: float = 1.0, evidence: Dictionary = {}) -> Dictionary:
    var experiences := load_records()
    experiences[String(mission_id)] = {
        "completed": true,
        "mastery_score": clampf(score, 0.0, 1.0),
        "updated_at": Time.get_datetime_string_from_system(true),
        "evidence": _compact_evidence(evidence)
    }
    var payload := {
        "schema": SCHEMA,
        "schema_version": "1.0.0",
        "experiences": experiences
    }
    var absolute_directory := ProjectSettings.globalize_path("user://")
    var error := DirAccess.make_dir_recursive_absolute(absolute_directory)
    if error != OK and error != ERR_ALREADY_EXISTS:
        return {"ok": false, "message": error_string(error)}
    var file := FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
    if file == null:
        return {"ok": false, "message": error_string(FileAccess.get_open_error())}
    file.store_string(JSON.stringify(payload, "\t") + "\n")
    file.close()
    return {"ok": FileAccess.file_exists(PROGRESS_PATH), "experiences": experiences}


static func _compact_evidence(evidence: Dictionary) -> Dictionary:
    var result: Dictionary = {}
    for key in ["prediction", "parameters", "observation", "metrics", "question", "selected_answer", "responses", "questions_completed", "attempts", "model_version"]:
        if evidence.has(key):
            result[key] = evidence[key].duplicate(true) if evidence[key] is Dictionary or evidence[key] is Array else evidence[key]
    return result


static func get_completed_count() -> int:
    var count := 0
    for record: Variant in load_records().values():
        if record is Dictionary and bool(record.get("completed", false)):
            count += 1
    return count


static func get_record(mission_id: StringName) -> Dictionary:
    var records := load_records()
    var record: Variant = records.get(String(mission_id), {})
    return record if record is Dictionary else {}
