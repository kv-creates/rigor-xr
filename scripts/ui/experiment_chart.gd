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
        var primary_heading := "CALCULATED / PRIMARY SERIES"
        if primary_type == "observed":
            primary_heading = "OBSERVED / SOURCE MEASUREMENTS"
        elif primary_type == "catalogue":
            primary_heading = "MEASURED CATALOGUE / SOURCE PARAMETERS"
        panel_series.append({"series": _primary, "heading": primary_heading, "colour": MODEL})
    if not _reference.is_empty() and not Array(_reference.get("points", [])).is_empty():
        panel_series.append({"series": [{"label": str(_reference.get("label", "SOURCE REFERENCE")), "points": _reference.get("points", []), "style": str(_reference.get("style", "line"))}], "heading": "SOURCE MEASUREMENTS / REFERENCE", "colour": REFERENCE})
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

    var min_x := INF
    var max_x := -INF
    var min_y := INF
    var max_y := -INF
    for point: Dictionary in points:
        var x_value := float(point.get("x", 0.0))
        var y_value := float(point.get("y", 0.0))
        var y_error := float(point.get("y_error", 0.0))
        min_x = minf(min_x, x_value)
        max_x = maxf(max_x, x_value)
        min_y = minf(min_y, y_value - y_error)
        max_y = maxf(max_y, y_value + y_error)
    if is_equal_approx(min_x, max_x):
        max_x = min_x + 1.0
    if is_equal_approx(min_y, max_y):
        max_y = min_y + 1.0

    var padding := Vector2(42.0, 28.0)
    var plot := Rect2(rect.position + padding, rect.size - Vector2(padding.x + 12.0, padding.y + 20.0))
    if plot.size.x <= 10.0 or plot.size.y <= 10.0:
        return

    var title_text := str(item.get("label", section_title))
    draw_string(ThemeDB.fallback_font, rect.position + Vector2(4.0, 13.0), section_title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, color)
    for tick in range(5):
        var fraction := float(tick) / 4.0
        var y := plot.position.y + plot.size.y * fraction
        draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID, 1.0)
    draw_line(plot.position, Vector2(plot.position.x, plot.end.y), AXIS, 1.0)
    draw_line(Vector2(plot.position.x, plot.end.y), plot.end, AXIS, 1.0)

    var style_name := str(item.get("style", "line"))
    var previous := Vector2.ZERO
    var first := true
    for point: Dictionary in points:
        var x_value := float(point.get("x", 0.0))
        var y_value := float(point.get("y", 0.0))
        var x := plot.position.x + (x_value - min_x) / (max_x - min_x) * plot.size.x
        var y := plot.end.y - (y_value - min_y) / (max_y - min_y) * plot.size.y
        var current := Vector2(x, y)
        if style_name != "scatter" and not first:
            draw_line(previous, current, color, 2.0, true)
        if style_name == "scatter":
            var marker_radius := clampf(float(point.get("size", 4.0)), 2.0, 8.0)
            draw_circle(current, marker_radius, color)
        var error_value := float(point.get("y_error", 0.0))
        if error_value > 0.0:
            var error_top := plot.end.y - (y_value + error_value - min_y) / (max_y - min_y) * plot.size.y
            var error_bottom := plot.end.y - (y_value - error_value - min_y) / (max_y - min_y) * plot.size.y
            draw_line(Vector2(x, error_top), Vector2(x, error_bottom), color, 1.2, true)
            draw_line(Vector2(x - 3.0, error_top), Vector2(x + 3.0, error_top), color, 1.2, true)
            draw_line(Vector2(x - 3.0, error_bottom), Vector2(x + 3.0, error_bottom), color, 1.2, true)
        previous = current
        first = false

    draw_string(ThemeDB.fallback_font, Vector2(plot.position.x, rect.end.y - 2.0), str(item.get("x_unit", "x")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, AXIS)
    draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 2.0, plot.position.y + 4.0), str(item.get("y_unit", "y")), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 8, AXIS)
    var bounds_text := String.num(min_x, 2) + "  →  " + String.num(max_x, 2)
    draw_string(ThemeDB.fallback_font, Vector2(plot.end.x - 120.0, rect.end.y - 2.0), bounds_text, HORIZONTAL_ALIGNMENT_RIGHT, 120.0, 8, AXIS)
