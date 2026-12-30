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
    return mission_id != &"" and not title.strip_edges().is_empty() and not discipline.strip_edges().is_empty() and not description.strip_edges().is_empty() and not learning_outcome.strip_edges().is_empty()
