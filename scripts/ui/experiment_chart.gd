extends Control
class_name RigorExperimentChart

const ThemeTokens = preload("res://scripts/ui/rigor_theme.gd")

var _primary: Array = []
var _reference: Dictionary = {}
var _additional: Array = []
var _empty_message: String = "Lock a prediction and run the experiment\nto plot calculated and source series."


func _ready() -> void:
	clip_contents = true


func configure(primary: Array, reference: Dictionary = {}, additional: Array = []) -> void:
	_primary = primary.duplicate(true)
	_reference = reference.duplicate(true)
	_additional = additional.duplicate(true)
	queue_redraw()


func _draw() -> void:
	if ThemeDB.fallback_font == null or size.x <= 0.0 or size.y <= 0.0:
		return

	var font := ThemeDB.fallback_font
	draw_style_box(ThemeTokens.make_box(ThemeTokens.SURFACE_WELL, ThemeTokens.BORDER_SUBTLE, 12, 1, 0, 0), Rect2(Vector2.ZERO, size))

	var panels: Array[Dictionary] = []
	for item: Variant in _primary:
		if item is Dictionary:
			panels.append(_panel_definition(item, _primary_heading(str(item.get("evidence_type", "calculated"))), ThemeTokens.CHART_PRIMARY))

	if not _reference.is_empty() and not Array(_reference.get("points", [])).is_empty():
		panels.append(_panel_definition(_reference, _reference_heading(str(_reference.get("evidence_type", "observed"))), ThemeTokens.CHART_REFERENCE))

	for item: Variant in _additional:
		if item is Dictionary and not Array(item.get("points", [])).is_empty():
			panels.append(_panel_definition(item, "◇ SOURCE-DERIVED AGGREGATION", ThemeTokens.CHART_ADDITIONAL))

	if panels.is_empty():
		_draw_empty_state(font)
		return

	var inset := 10.0
	var gap := 9.0
	var available_height := size.y - inset * 2.0 - gap * float(panels.size() - 1)
	if available_height <= 0.0:
		return
	var panel_height := available_height / float(panels.size())
	for index in range(panels.size()):
		var rect := Rect2(
			inset,
			inset + float(index) * (panel_height + gap),
			size.x - inset * 2.0,
			panel_height
		)
		_draw_series_panel(rect, panels[index].item, str(panels[index].heading), panels[index].colour)


func _panel_definition(item: Dictionary, heading: String, color: Color) -> Dictionary:
	return {"item": item, "heading": heading, "colour": color}


func _primary_heading(evidence_type: String) -> String:
	match evidence_type:
		"observed":
			return "● MEASURED  ·  PRIMARY SERIES"
		"catalogue":
			return "◆ CATALOGUE  ·  SOURCE RECORDS"
		_:
			return "● CALCULATED  ·  PRIMARY MODEL"


func _reference_heading(evidence_type: String) -> String:
	match evidence_type:
		"calculated":
			return "● FIT-DERIVED  ·  CALCULATED REFERENCE"
		"catalogue":
			return "● CATALOGUE  ·  SOURCE REFERENCE"
		_:
			return "● SOURCE REFERENCE  ·  MEASURED DATA"


func _draw_empty_state(font: Font) -> void:
	draw_string(font, Vector2(20.0, size.y * 0.5 - 18.0), "EVIDENCE PLOTS", HORIZONTAL_ALIGNMENT_CENTER, size.x - 40.0, 12, ThemeTokens.ACCENT_PRIMARY)
	var lines: Array = _empty_message.split("\n")
	for index in range(lines.size()):
		draw_string(font, Vector2(24.0, size.y * 0.5 + 7.0 + float(index) * 18.0), str(lines[index]), HORIZONTAL_ALIGNMENT_CENTER, size.x - 48.0, 12, ThemeTokens.TEXT_MUTED)


func _draw_series_panel(rect: Rect2, item: Dictionary, section_title: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var panel_box := ThemeTokens.make_box(ThemeTokens.CHART_PLOT_BG, ThemeTokens.BORDER_SUBTLE, 11, 1, 12, 7)
	draw_style_box(panel_box, rect)
	draw_line(rect.position + Vector2(12.0, 1.0), Vector2(rect.end.x - 12.0, rect.position.y + 1.0), Color(color.r, color.g, color.b, 0.68), 2.0)

	var points: Array = item.get("points", [])
	if points.size() < 2:
		draw_string(font, rect.position + Vector2(14.0, 38.0), "Not enough valid observations to plot.", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 11, ThemeTokens.CHART_AXIS)
		return

	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	var valid_count := 0
	var has_errors := false
	for point: Variant in points:
		if not point is Dictionary:
			continue
		var x_value := float(point.get("x", NAN))
		var y_value := float(point.get("y", NAN))
		var y_error := float(point.get("y_error", 0.0))
		if not is_finite(x_value) or not is_finite(y_value):
			continue
		if not is_finite(y_error) or y_error < 0.0:
			y_error = 0.0
		elif y_error > 0.0:
			has_errors = true
		min_x = minf(min_x, x_value)
		max_x = maxf(max_x, x_value)
		min_y = minf(min_y, y_value - y_error)
		max_y = maxf(max_y, y_value + y_error)
		valid_count += 1

	if valid_count < 2:
		draw_string(font, rect.position + Vector2(14.0, 38.0), "Not enough finite observations to plot.", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 28.0, 11, ThemeTokens.CHART_AXIS)
		return
	if is_equal_approx(min_x, max_x):
		max_x = min_x + 1.0
	if is_equal_approx(min_y, max_y):
		max_y = min_y + maxf(absf(min_y) * 0.02, 1e-6)

	var data_min_x := min_x
	var data_max_x := max_x
	var data_span_x := max_x - min_x
	var data_span_y := max_y - min_y
	var x_pad := data_span_x * 0.015
	var y_pad := data_span_y * 0.065
	min_x -= x_pad
	max_x += x_pad
	min_y -= y_pad
	max_y += y_pad
	var plot_span_y := max_y - min_y

	var tick_step := _nice_step(min_y, max_y, 5)
	var ticks := _nice_ticks(min_y, max_y, tick_step)
	var font_size := 10.0
	var tick_width := 0.0
	for tick: float in ticks:
		tick_width = maxf(tick_width, font.get_string_size(_tick_label(tick, tick_step), HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(font_size)).x)

	var plot_left := maxf(48.0, tick_width + 20.0)
	var plot_right := 14.0
	var plot_bottom := 31.0
	var series_label := str(item.get("label", ""))
	var series_label_lines := _wrap_text(series_label, font, rect.size.x - 24.0, 10)
	var label_slots := maxi(1, series_label_lines.size())
	var unit_baseline := 39.0 + float(label_slots) * 12.0 + 3.0
	var plot_top := unit_baseline + 10.0
	var plot := Rect2(
		rect.position + Vector2(plot_left, plot_top),
		rect.size - Vector2(plot_left + plot_right, plot_top + plot_bottom)
	)
	if plot.size.x <= 24.0 or plot.size.y <= 18.0:
		return

	var heading_width := maxf(40.0, rect.size.x - 122.0)
	draw_string(font, rect.position + Vector2(12.0, 20.0), section_title, HORIZONTAL_ALIGNMENT_LEFT, heading_width, 12, color)
	var count_text := str(valid_count) + " pts" + ("  ·  ±SD" if has_errors else "")
	var count_box := ThemeTokens.make_box(ThemeTokens.SURFACE_ELEVATED, ThemeTokens.BORDER_SUBTLE, 10, 1, 8, 3)
	var count_width := font.get_string_size(count_text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x + 18.0
	draw_style_box(count_box, Rect2(rect.end.x - count_width - 10.0, rect.position.y + 6.0, count_width, 22.0))
	draw_string(font, Vector2(rect.end.x - count_width - 1.0, rect.position.y + 22.0), count_text, HORIZONTAL_ALIGNMENT_CENTER, count_width, 10, ThemeTokens.TEXT_SECONDARY)

	for index in range(series_label_lines.size()):
		draw_string(font, rect.position + Vector2(12.0, 39.0 + float(index) * 12.0), series_label_lines[index], HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 10, ThemeTokens.TEXT_MUTED)
	var y_unit := str(item.get("y_unit", "y"))
	draw_string(font, rect.position + Vector2(12.0, unit_baseline), y_unit, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 24.0, 10, ThemeTokens.CHART_AXIS)

	for tick: float in ticks:
		var fraction := (max_y - tick) / plot_span_y
		var y := plot.position.y + plot.size.y * fraction
		if y < plot.position.y - 0.1 or y > plot.end.y + 0.1:
			continue
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), ThemeTokens.CHART_GRID, 1.0)
		draw_string(font, Vector2(plot.position.x - 8.0, y + 3.0), _tick_label(tick, tick_step), HORIZONTAL_ALIGNMENT_RIGHT, plot_left - 12.0, font_size, ThemeTokens.CHART_AXIS)

	draw_line(plot.position, Vector2(plot.position.x, plot.end.y), ThemeTokens.CHART_AXIS, 1.0)
	draw_line(Vector2(plot.position.x, plot.end.y), plot.end, ThemeTokens.CHART_AXIS, 1.0)

	var style_name := str(item.get("style", "line"))
	var previous := Vector2.ZERO
	var has_previous := false
	for point: Variant in points:
		if not point is Dictionary:
			has_previous = false
			continue
		var x_value := float(point.get("x", NAN))
		var y_value := float(point.get("y", NAN))
		if not is_finite(x_value) or not is_finite(y_value):
			has_previous = false
			continue
		var x := plot.position.x + (x_value - min_x) / (max_x - min_x) * plot.size.x
		var y := plot.end.y - (y_value - min_y) / plot_span_y * plot.size.y
		var current := Vector2(clampf(x, plot.position.x, plot.end.x), clampf(y, plot.position.y, plot.end.y))
		if style_name != "scatter" and has_previous:
			draw_line(previous, current, color, 2.0, true)
		if style_name == "scatter":
			var marker_radius := 1.6 if points.size() > 1000 else clampf(float(point.get("size", 4.0)), 2.4, 5.5)
			draw_circle(current, marker_radius, color)
		var error_value := float(point.get("y_error", 0.0))
		if is_finite(error_value) and error_value > 0.0:
			var error_top := clampf(plot.end.y - (y_value + error_value - min_y) / plot_span_y * plot.size.y, plot.position.y, plot.end.y)
			var error_bottom := clampf(plot.end.y - (y_value - error_value - min_y) / plot_span_y * plot.size.y, plot.position.y, plot.end.y)
			draw_line(Vector2(current.x, error_top), Vector2(current.x, error_bottom), color, 1.2, true)
			draw_line(Vector2(current.x - 3.0, error_top), Vector2(current.x + 3.0, error_top), color, 1.2, true)
			draw_line(Vector2(current.x - 3.0, error_bottom), Vector2(current.x + 3.0, error_bottom), color, 1.2, true)
		previous = current
		has_previous = true

	var x_unit := str(item.get("x_unit", "x"))
	var axis_span := data_max_x - data_min_x
	var range_text := _axis_number(data_min_x, axis_span) + "  →  " + _axis_number(data_max_x, axis_span)
	draw_string(font, Vector2(plot.position.x, plot.end.y + 15.0), x_unit, HORIZONTAL_ALIGNMENT_LEFT, plot.size.x * 0.42, 10, ThemeTokens.CHART_AXIS)
	draw_string(font, Vector2(plot.end.x - 194.0, plot.end.y + 15.0), range_text, HORIZONTAL_ALIGNMENT_RIGHT, minf(194.0, plot.size.x * 0.58), 10, ThemeTokens.CHART_AXIS)


func _wrap_text(text_value: String, font: Font, max_width: float, font_size: int) -> Array[String]:
	var lines: Array[String] = []
	if text_value.is_empty() or max_width <= 0.0:
		return lines
	var current_line := ""
	for word: String in text_value.split(" ", false):
		var candidate := word if current_line.is_empty() else current_line + " " + word
		var candidate_width := font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
		if not current_line.is_empty() and candidate_width > max_width:
			lines.append(current_line)
			current_line = word
		else:
			current_line = candidate
	if not current_line.is_empty():
		lines.append(current_line)
	return lines


func _nice_step(min_value: float, max_value: float, desired_ticks: int) -> float:
	var raw_step := (max_value - min_value) / float(maxi(1, desired_ticks - 1))
	if not is_finite(raw_step) or raw_step <= 0.0:
		return 1.0
	var magnitude := pow(10.0, floor(log(raw_step) / log(10.0)))
	var scaled := raw_step / magnitude
	var nice_options: Array[float] = [1.0, 2.0, 2.5, 5.0, 10.0]
	var nice_scaled := nice_options[0]
	var closest_distance := absf(scaled - nice_scaled)
	for option: float in nice_options:
		var distance := absf(scaled - option)
		if distance < closest_distance:
			nice_scaled = option
			closest_distance = distance
	return nice_scaled * magnitude


func _nice_ticks(min_value: float, max_value: float, step: float) -> Array[float]:
	var ticks: Array[float] = []
	if step <= 0.0 or not is_finite(step):
		return ticks
	var first_index := int(ceil(min_value / step - 1e-9))
	var last_index := int(floor(max_value / step + 1e-9))
	for index in range(first_index, last_index + 1):
		if ticks.size() >= 8:
			break
		ticks.append(float(index) * step)
	return ticks


func _tick_label(value: float, step: float) -> String:
	if absf(value) < maxf(1e-12, absf(step) * 1e-9):
		return "0"
	var magnitude := absf(value)
	if magnitude >= 100000.0 or (magnitude > 0.0 and magnitude < 0.0001):
		return _compact_scientific(value)
	var decimals := _decimal_places_for_step(step)
	return String.num(value, decimals)


func _axis_number(value: float, span: float = 0.0) -> String:
	if absf(value) < maxf(1e-12, span * 1e-9):
		return "0"
	var magnitude := absf(value)
	if magnitude >= 100000.0 or (magnitude > 0.0 and magnitude < 0.0001):
		return _compact_scientific(value)
	var decimals := 2
	if span > 0.0:
		decimals = _decimal_places_for_step(span)
	return String.num(value, decimals)


func _decimal_places_for_step(step: float) -> int:
	if step <= 0.0 or not is_finite(step):
		return 0
	var log10_step := log(step) / log(10.0)
	var decimal_places := int(clampf(ceil(-log10_step), 0.0, 7.0))
	var magnitude := pow(10.0, floor(log10_step))
	var normalized := step / magnitude
	if absf(normalized - round(normalized)) > 1e-6:
		decimal_places += 1
	return mini(decimal_places, 8)


func _compact_scientific(value: float) -> String:
	if value == 0.0:
		return "0"
	var sign := "-" if value < 0.0 else ""
	var magnitude := absf(value)
	var exponent := int(floor(log(magnitude) / log(10.0)))
	var mantissa := magnitude / pow(10.0, float(exponent))
	if mantissa >= 9.995:
		mantissa /= 10.0
		exponent += 1
	return sign + String.num(mantissa, 2) + "e" + str(exponent)
