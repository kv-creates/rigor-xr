extends RefCounted
class_name RigorTitrationReport
## Writes a local, portable teacher report with technique evidence and calculated error.

static func export_report(state: Dictionary) -> Dictionary:
    var csv_path := "user://mystery_bottle_teacher_report.csv"
    var html_path := "user://mystery_bottle_teacher_report.html"
    var actions: Array = state.get("action_log", [])
    var mistakes: Array = state.get("mistakes", [])
    var titres: Array = state.get("titres_ml", [])
    var csv := "trial,action,detail,view_angle_deg,reading_error_ml\n"
    var html := "<!doctype html><html><head><meta charset=\"utf-8\"><title>RIGOR · The Mystery Bottle</title><style>body{font:15px system-ui;background:#101b28;color:#eaf2f5;margin:36px}h1,h2{color:#9ee3d2}table{border-collapse:collapse;width:100%;margin:16px 0}td,th{border:1px solid #40576b;padding:8px;text-align:left}th{background:#1a3042}.muted{color:#a7bdc9}</style></head><body><h1>The Mystery Bottle · Teacher Report</h1><p class=\"muted\">Generated " + _html(Time.get_datetime_string_from_system(true)) + " · Stored locally on this device.</p>"
    html += "<h2>Technique record</h2><table><thead><tr><th>Trial</th><th>Action</th><th>Evidence / note</th><th>View angle</th><th>Reading error</th></tr></thead><tbody>"
    for entry in actions:
        if not (entry is Dictionary):
            continue
        var trial := int(entry.get("trial", 1))
        var action := str(entry.get("action", ""))
        var detail := str(entry.get("detail", ""))
        var angle := float(entry.get("view_angle_deg", 0.0))
        var error := float(entry.get("reading_error_ml", 0.0))
        csv += "%d,%s,%s,%.2f,%.3f\n" % [trial, _csv(action), _csv(detail), angle, error]
        html += "<tr><td>%d</td><td>%s</td><td>%s</td><td>%.2f°</td><td>%.3f mL</td></tr>" % [trial, _html(action), _html(detail), angle, error]
    html += "</tbody></table><h2>Recorded mistakes</h2><ul>"
    for mistake in mistakes:
        if mistake is Dictionary:
            html += "<li><strong>" + _html(str(mistake.get("title", "Technique"))) + "</strong> — " + _html(str(mistake.get("message", ""))) + "</li>"
    if mistakes.is_empty():
        html += "<li>No recorded procedural mistakes.</li>"
    html += "</ul><h2>Titres</h2><table><thead><tr><th>Trial</th><th>Observed titre</th></tr></thead><tbody>"
    for index in range(titres.size()):
        html += "<tr><td>%d</td><td>%.2f mL</td></tr>" % [index + 1, float(titres[index])]
    html += "</tbody></table>"
    html += "<h2>Result</h2><p>Entered concentration: <strong>" + _html(str(state.get("entered_concentration", "Not entered"))) + " mol/L</strong></p>"
    html += "<p>Calculated concentration: <strong>%.5f mol/L</strong></p>" % float(state.get("calculated_concentration", 0.0))
    html += "<p>Final relative error: <strong>%.3f%%</strong></p>" % float(state.get("final_error_percent", 0.0))
    html += "<p class=\"muted\">The report documents a simulated learning exercise. It is not a certificate of laboratory competency.</p></body></html>"

    var csv_file := FileAccess.open(csv_path, FileAccess.WRITE)
    if csv_file == null:
        return {"ok": false, "message": "Could not write CSV: " + error_string(FileAccess.get_open_error())}
    csv_file.store_string(csv)
    csv_file.close()

    var html_file := FileAccess.open(html_path, FileAccess.WRITE)
    if html_file == null:
        return {"ok": false, "message": "Could not write HTML: " + error_string(FileAccess.get_open_error())}
    html_file.store_string(html)
    html_file.close()
    return {
        "ok": FileAccess.file_exists(csv_path) and FileAccess.file_exists(html_path),
        "csv_path": ProjectSettings.globalize_path(csv_path),
        "html_path": ProjectSettings.globalize_path(html_path),
        "actions": actions.size(),
        "mistakes": mistakes.size(),
        "titres": titres.size()
    }


static func _csv(value: String) -> String:
    return "\"" + value.replace("\"", "\"\"") + "\""


static func _html(value: String) -> String:
    return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;")
