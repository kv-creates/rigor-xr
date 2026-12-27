extends Resource
class_name RigorMissionDefinition

@export var mission_id: StringName
@export var title: String
@export var discipline: String
@export_multiline var description: String
@export_multiline var learning_outcome: String
@export_multiline var evidence_note: String
@export var source_label: String
@export var level: String = "CORE TRACK"
@export var parameters: Array[Dictionary] = []


func is_valid() -> bool:
    if mission_id == &"" or title.strip_edges().is_empty():
        return false
    if discipline.strip_edges().is_empty() or parameters.is_empty():
        return false
    var seen_ids: Dictionary = {}
    for parameter: Dictionary in parameters:
        var parameter_id := StringName(str(parameter.get("id", "")))
        if parameter_id == &"" or seen_ids.has(parameter_id):
            return false
        seen_ids[parameter_id] = true
        var minimum := float(parameter.get("min", 0.0))
        var maximum := float(parameter.get("max", 0.0))
        var default_value := float(parameter.get("default", minimum))
        var step := float(parameter.get("step", 0.0))
        if maximum <= minimum or step <= 0.0:
            return false
        if default_value < minimum or default_value > maximum:
            return false
        if parameter.has("options"):
            var options: Array = parameter.options
            if options.is_empty():
                return false
            var default_is_available := false
            for option: Variant in options:
                var option_value: Variant = option.get("value", null) if option is Dictionary else option
                if (option_value is int or option_value is float) and is_equal_approx(float(option_value), default_value):
                    default_is_available = true
                    break
            if not default_is_available:
                return false
    return true
