extends Control
class_name RigorExperimentChart

const PLOT_BG := Color("#0B1422")
const GRID := Color("#26364D")
const AXIS := Color("#8EA3BA")
const MODEL := Color("#66D9E8")
const REFERENCE := Color("#F1C47C")

var _primary: Array = []
var _reference: Dictionary = {}
var _primary_title := "Model output"
var _primary_x_label := "x"
var _primary_y_label := "y"


func configure(primary: Array, reference: Dictionary = {}) -> void:
    _primary = primary.duplicate(true)
    _reference = reference.duplicate(true)
    if not _primary.is_empty():
        _primary_title = str(_primary[0].get("label", "Model output"))
        _primary_x_label = str(_primary[0].get("x_unit", "x"))
        _primary_y_label = str(_primary[0].get("y_unit", "y"))
    queue_redraw()


func _draw() -> void:
    if ThemeDB.fallback_font == null:
        return
    draw_rect(Rect2(Vector2.ZERO, size), PLOT_BG, true)
    var panel_height := size.y
    if not _reference.is_empty():
        panel_height = size.y * 0.54
    _draw_series_panel(
        Rect2(10.0, 10.0, size.x - 20.0, panel_height - 16.0),
        _primary,
        _primary_title,
        MODEL,
        _primary_x_label,
        _primary_y_label
    )
    if not _reference.is_empty():
        var reference_series: Array = [{"label": str(_reference.get("label", "Source reference")), "points": _reference.get("points", [])}]
        _draw_series_panel(
            Rect2(10.0, panel_height + 2.0, size.x - 20.0, size.y - panel_height - 10.0),
            reference_series,
            str(_reference.get("label", "Source reference")),
            REFERENCE,
            str(_reference.get("x_unit", "x")),
            str(_reference.get("y_unit", "y"))
        )


func _draw_series_panel(rect: Rect2, series: Array, heading: String, color: Color, x_label: String, y_label: String) -> void:
    if series.is_empty():
        return
    var points: Array = series[0].get("points", [])
    if points.size() < 2:
        return
    var min_x := INF
    var max_x := -INF
    var min_y := INF
    var max_y := -INF
    for point: Dictionary in points:
        min_x = minf(min_x, float(point.get("x", 0.0)))
        max_x = maxf(max_x, float(point.get("x", 0.0)))
        min_y = minf(min_y, float(point.get("y", 0.0)))
        max_y = maxf(max_y, float(point.get("y", 0.0)))
    if is_equal_approx(min_x, max_x):
        max_x = min_x + 1.0
    if is_equal_approx(min_y, max_y):
        max_y = min_y + 1.0
    var padding := Vector2(38.0, 24.0)
    var plot := Rect2(rect.position + padding, rect.size - Vector2(padding.x + 10.0, padding.y + 16.0))
    draw_string(ThemeDB.fallback_font, rect.position + Vector2(4.0, 13.0), heading, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10, color)
    for tick in range(5):
        var fraction := float(tick) / 4.0
        var y := plot.position.y + plot.size.y * fraction
        draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), GRID, 1.0)
    draw_line(plot.position, Vector2(plot.position.x, plot.end.y), AXIS, 1.0)
    draw_line(Vector2(plot.position.x, plot.end.y), plot.end, AXIS, 1.0)
    var previous := Vector2.ZERO
    var first := true
    for point: Dictionary in points:
        var px := plot.position.x + (float(point.get("x", 0.0)) - min_x) / (max_x - min_x) * plot.size.x
        var py := plot.end.y - (float(point.get("y", 0.0)) - min_y) / (max_y - min_y) * plot.size.y
        var current := Vector2(px, py)
        if not first:
            draw_line(previous, current, color, 2.0, true)
        previous = current
        first = false
    draw_string(ThemeDB.fallback_font, Vector2(plot.position.x, rect.end.y - 2.0), x_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, AXIS)
    draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 2.0, plot.position.y + 4.0), y_label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, AXIS)
