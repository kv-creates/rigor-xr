extends RefCounted
class_name RigorMissionCatalog

const ChemistryMissionScript = preload("res://scripts/game/chemistry_mission.gd")


static func get_all() -> Array[RigorMissionDefinition]:
    var chemistry := ChemistryMissionScript.build()
    var missions: Array[RigorMissionDefinition] = []
    if chemistry != null:
        missions.append(chemistry)
    return missions


static func get_by_id(mission_id: StringName) -> RigorMissionDefinition:
    if mission_id != &"reaction_landscape":
        return null
    return ChemistryMissionScript.build()
