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


static func export_teacher_report() -> Dictionary:
    var records := load_records()
    var directory := "user://reports"
    var absolute_directory := ProjectSettings.globalize_path(directory)
    var make_error := DirAccess.make_dir_recursive_absolute(absolute_directory)
    if make_error != OK and make_error != ERR_ALREADY_EXISTS:
        return {"ok": false, "message": error_string(make_error)}

    var timestamp := Time.get_datetime_string_from_system(false).replace(":", "-").replace(" ", "_")
    var csv_path := directory.path_join("rigor-teacher-report-" + timestamp + ".csv")
    var html_path := directory.path_join("rigor-teacher-report-" + timestamp + ".html")
    var csv := "mission_id,completed,mastery_score,updated_at,question_count,attempts,prediction,observation,responses_json\n"
    var html := "<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1\"><title>RIGOR XR — Teacher Evidence Report</title><style>body{font:16px system-ui,sans-serif;background:#101c2b;color:#e8f2f3;margin:0;padding:32px}main{max-width:1000px;margin:auto}h1{letter-spacing:.08em}p{color:#afc5cd}table{border-collapse:collapse;width:100%;background:#17283a;border-radius:12px;overflow:hidden}th,td{text-align:left;padding:12px;border-bottom:1px solid #31475a;vertical-align:top}th{color:#85dbc5}small{color:#afc5cd}</style></head><body><main><h1>RIGOR XR — TEACHER EVIDENCE REPORT</h1><p>Locally generated summary of the saved Chemistry Wing learning evidence. No learner name, account identifier or network submission is included.</p><table><thead><tr><th>Mission</th><th>Completed</th><th>Mastery</th><th>Questions</th><th>Attempts</th><th>Prediction</th><th>Observation</th></tr></thead><tbody>"

    for mission_id in records.keys():
        var record: Dictionary = records[mission_id] if records[mission_id] is Dictionary else {}
        var evidence: Dictionary = record.get("evidence", {}) if record.get("evidence", {}) is Dictionary else {}
        var completed := bool(record.get("completed", false))
        var score := float(record.get("mastery_score", 0.0))
        var questions := int(evidence.get("questions_completed", 0))
        var attempts := int(evidence.get("attempts", 0))
        var updated_at := str(record.get("updated_at", ""))
        var prediction := str(evidence.get("prediction", ""))
        var observation := str(evidence.get("observation", ""))
        var responses: Variant = evidence.get("responses", [])
        var response_json := JSON.stringify(responses)
        csv += ",".join([
            _csv_cell(str(mission_id)),
            _csv_cell(str(completed)),
            _csv_cell("%.3f" % score),
            _csv_cell(updated_at),
            _csv_cell(str(questions)),
            _csv_cell(str(attempts)),
            _csv_cell(prediction),
            _csv_cell(observation),
            _csv_cell(response_json)
        ]) + "\n"
        html += "<tr><td>" + _html_escape(str(mission_id)) + "</td><td>" + ("Yes" if completed else "No") + "</td><td>" + ("%.0f%%" % (score * 100.0)) + "</td><td>" + str(questions) + "</td><td>" + str(attempts) + "</td><td>" + _html_escape(prediction) + "</td><td>" + _html_escape(observation) + "</td></tr>"

    if records.is_empty():
        html += "<tr><td colspan=\"7\">No saved completion records yet.</td></tr>"
    html += "</tbody></table><p><small>Generated " + _html_escape(Time.get_datetime_string_from_system(true)) + ". Evidence is stored locally on this device.</small></p></main></body></html>"

    var csv_file := FileAccess.open(csv_path, FileAccess.WRITE)
    if csv_file == null:
        return {"ok": false, "message": "CSV export failed: " + error_string(FileAccess.get_open_error())}
    csv_file.store_string(csv)
    csv_file.close()

    var html_file := FileAccess.open(html_path, FileAccess.WRITE)
    if html_file == null:
        return {"ok": false, "message": "HTML export failed: " + error_string(FileAccess.get_open_error())}
    html_file.store_string(html)
    html_file.close()

    return {
        "ok": FileAccess.file_exists(csv_path) and FileAccess.file_exists(html_path),
        "csv_path": ProjectSettings.globalize_path(csv_path),
        "html_path": ProjectSettings.globalize_path(html_path),
        "record_count": records.size()
    }


static func _csv_cell(value: String) -> String:
    return "\""+value.replace("\"", "\"\"")+"\""


static func _html_escape(value: String) -> String:
    return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;")
