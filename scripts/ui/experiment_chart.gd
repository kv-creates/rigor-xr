extends Control
class_name RigorExperimentChart

const PLOT_BG := Color("#0B1422")
const GRID := Color("#26364D")
const AXIS := Color("#8EA3BA")
const MODEL := Color("#66D9E8")
const REFERENCE := Color("#F1C47C")

var _primary: Array = []
var _reference: Dictionary = {}
var _additional: Array = []


func configure(primary: Array, reference: Dictionary = {}, additional: Array = []) -> void:
    _primary = primary.duplicate(true)
    _reference = reference.duplicate(true)
    _additional = additional.duplicate(true)
    queue_redraw()


func _draw() -> void:
    if ThemeDB.fallback_font == null:
        return
    draw_rect(Rect2(Vector2.ZERO, size), PLOT_BG, true)
    var panel_series: Array = []
    if not _primary.is_empty():
        var primary_type := str(_primary[0].get("evidence_type", "calculated"))
        var primary_heading := str(_primary[0].get("heading", "CALCULATED / PRIMARY SERIES"))
        if not _primary[0].has("heading") and primary_type == "observed":
            primary_heading = "OBSERVED / SOURCE MEASUREMENTS"
        elif not _primary[0].has("heading") and primary_type == "catalogue":
            primary_heading = "MEASURED CATALOGUE / SOURCE PARAMETERS"
        panel_series.append({"series": _primary, "heading": primary_heading, "colour": MODEL})
    if not _reference.is_empty() and not Array(_reference.get("points", [])).is_empty():
        var ref_type := str(_reference.get("evidence_type", "observed"))
        var ref_heading := str(_reference.get("heading", "SOURCE MEASUREMENTS / REFERENCE"))
        if not _reference.has("heading") and ref_type == "calculated":
            ref_heading = "CALCULATED / FIT-DERIVED REFERENCE"
        elif not _reference.has("heading") and ref_type == "catalogue":
            ref_heading = "MEASURED CATALOGUE / REFERENCE"
        panel_series.append({"series": [_reference], "heading": ref_heading, "colour": REFERENCE})
    for additional: Variant in _additional:
        if additional is Dictionary and not Array(additional.get("points", [])).is_empty():
            panel_series.append({"series": [additional], "heading": "SOURCE-DERIVED AGGREGATION / SEPARATE", "colour": Color("#9DADF2")})
    if panel_series.is_empty():
        return
    var panel_gap := 4.0
    var panel_height := (size.y - panel_gap * float(panel_series.size() - 1)) / float(panel_series.size())
    for index in range(panel_series.size()):
        var panel: Dictionary = panel_series[index]
        var rect := Rect2(10.0, float(index) * (panel_height + panel_gap) + 5.0, size.x - 20.0, panel_height - 3.0)
        _draw_series_panel(rect, panel.series, str(panel.heading), panel.colour)


func _draw_series_panel(rect: Rect2, series: Array, section_title: String, color: Color) -> void:
    if series.is_empty():
        return
    var item: Dictionary = series[0]
    var points: Array = item.get("points", [])
    if points.size() < 2:
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(8.0, 26.0), "No valid source observations available.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, AXIS)
        return

    var style_name := str(item.get("style", "line"))
    var min_x := INF
    var max_x := -INF
    var min_y := 0.0 if style_name == "bar" else INF
    var max_y := -INF
    var valid_count := 0
    for point: Dictionary in points:
        var x_value := float(point.get("x", 0.0))
        var y_value := float(point.get("y", 0.0))
        var y_error := float(point.get("y_error", 0.0))
        if not is_finite(x_value) or not is_finite(y_value):
            continue
        if not is_finite(y_error) or y_error < 0.0:
            y_error = 0.0
        min_x = minf(min_x, x_value)
        max_x = maxf(max_x, x_value)
        min_y = minf(min_y, y_value - y_error)
        max_y = maxf(max_y, y_value + y_error)
        valid_count += 1
    if valid_count < 2:
        draw_string(ThemeDB.fallback_font, rect.position + Vector2(8.0, 26.0), "No valid finite source observations available.", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, AXIS)
        return
    if style_name == "bar":
        min_x = -0.5
        max_x = float(points.size()) - 0.5
    elif is_equal_approx(min_x, max_x):
        max_x = min_x + 1.0
    if style_name == "bar" and item.has("y_max"):
        max_y = maxf(float(item["y_max"]), max_y)
    if is_equal_approx(min_y, max_y):
        max_y = min_y + 1.0

    var padding := Vector2(58.0, 35.0)
    var plot := Rect2(rect.position + padding, rect.size - Vector2(padding.x + 12.0, padding.y + 30.0))
    if plot.size.x <= 10.0 or plot.size.y <= 10.0:
        return

    draw_string(ThemeDB.fallback_font, rect.position + Vector2(4.0, 13.0), section_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, color)
    draw_string(ThemeDB.fallback_font, rect.position + Vector2(4.0, 27.0), str(item.get("y_unit", "y")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, AXIS)
    for tick in range(5):
        var fraction := float(tick) / 4.0
        var y := plot.position.y + plot.size.y * fraction
        draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID, 1.0)
        var tick_value := max_y - (max_y - min_y) * fraction
        draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, y + 4.0), _axis_number(tick_value), HORIZONTAL_ALIGNMENT_RIGHT, 52.0, 10, AXIS)
    draw_line(plot.position, Vector2(plot.position.x, plot.end.y), AXIS, 1.0)
    draw_line(Vector2(plot.position.x, plot.end.y), plot.end, AXIS, 1.0)

    var previous := Vector2.ZERO
    var first := true
    var slot_width := plot.size.x / float(points.size())
    var zero_y := plot.end.y - (0.0 - min_y) / (max_y - min_y) * plot.size.y
    for point_index in range(points.size()):
        var point: Dictionary = points[point_index]
        var x_value := float(point.get("x", 0.0))
        var y_value := float(point.get("y", 0.0))
        if not is_finite(x_value) or not is_finite(y_value):
            continue
        var x := plot.position.x + (x_value - min_x) / (max_x - min_x) * plot.size.x
        var y := plot.end.y - (y_value - min_y) / (max_y - min_y) * plot.size.y
        var current := Vector2(x, y)
        if style_name == "bar":
            var bar_width := minf(34.0, slot_width * 0.54)
            var bar_height := maxf(0.0, zero_y - y)
            draw_rect(Rect2(Vector2(x - bar_width * 0.5, y), Vector2(bar_width, bar_height)), color, true)
            draw_string(ThemeDB.fallback_font, Vector2(x - slot_width * 0.5, maxf(plot.position.y + 11.0, y - 5.0)), _axis_number(y_value), HORIZONTAL_ALIGNMENT_CENTER, slot_width, 9, color)
            draw_string(ThemeDB.fallback_font, Vector2(x - slot_width * 0.5, plot.end.y + 13.0), str(point.get("label", str(point_index + 1))), HORIZONTAL_ALIGNMENT_CENTER, slot_width, 8, AXIS)
        else:
            if style_name != "scatter" and not first:
                draw_line(previous, current, color, 2.0, true)
            if style_name == "scatter":
                var marker_radius := 1.8 if points.size() > 1000 else clampf(float(point.get("size", 4.0)), 2.0, 5.0)
                draw_circle(current, marker_radius, color)
            var error_value := float(point.get("y_error", 0.0))
            if is_finite(error_value) and error_value > 0.0:
                var error_top := plot.end.y - (y_value + error_value - min_y) / (max_y - min_y) * plot.size.y
                var error_bottom := plot.end.y - (y_value - error_value - min_y) / (max_y - min_y) * plot.size.y
                draw_line(Vector2(x, error_top), Vector2(x, error_bottom), color, 1.2, true)
                draw_line(Vector2(x - 3.0, error_top), Vector2(x + 3.0, error_top), color, 1.2, true)
                draw_line(Vector2(x - 3.0, error_bottom), Vector2(x + 3.0, error_bottom), color, 1.2, true)
        previous = current
        first = false

    if style_name == "bar":
        draw_string(ThemeDB.fallback_font, Vector2(plot.position.x, rect.end.y - 2.0), str(item.get("x_unit", "CATEGORY")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, AXIS)
    else:
        draw_string(ThemeDB.fallback_font, Vector2(plot.position.x, rect.end.y - 2.0), str(item.get("x_unit", "x")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, AXIS)
        var bounds_text := _axis_number(min_x) + "  →  " + _axis_number(max_x)
        draw_string(ThemeDB.fallback_font, Vector2(plot.end.x - 220.0, plot.end.y + 12.0), bounds_text, HORIZONTAL_ALIGNMENT_RIGHT, 220.0, 10, AXIS)


func _axis_number(value: float) -> String:
    if absf(value) >= 100000.0 or (absf(value) > 0.0 and absf(value) < 0.001):
        return String.num_scientific(value)
    return String.num(value, 2)
