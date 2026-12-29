extends RefCounted
class_name RigorMissionCatalog

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")


static func get_all() -> Array[RigorMissionDefinition]:
    # The public experience is deliberately a small, curated set of worlds.
    # The deeper scientific/data engines remain internal and are not presented
    # to learners as a catalogue of specialist research topics.
    var missions: Array[RigorMissionDefinition] = []
    missions.append(_create_mission(&"monsoon_city", "Design a city for heavy rain", "ENVIRONMENT",
        "A powerful monsoon storm is on its way. Explore a 3D neighbourhood, change the streets and green spaces, and see what happens when the rain arrives.",
        "Choose changes that help more rain soak into the ground or stay safely stored instead of flooding the streets.",
        [
            {"id":"rainfall_mm","label":"How much rain?","unit":"mm","min":30.0,"max":240.0,"step":5.0,"default":120.0},
            {"id":"storm_duration_h","label":"Storm length","unit":"hours","min":1.0,"max":6.0,"step":0.5,"default":3.0},
            {"id":"impervious_pct","label":"Hard surfaces","unit":"%","min":20.0,"max":90.0,"step":1.0,"default":72.0},
            {"id":"green_infrastructure_pct","label":"Green spaces","unit":"% of site","min":0.0,"max":50.0,"step":1.0,"default":18.0},
            {"id":"soil_infiltration_mm_h","label":"How quickly soil absorbs rain","unit":"mm/h","min":2.0,"max":60.0,"step":1.0,"default":18.0},
            {"id":"detention_storage_m3","label":"Water storage","unit":"m³","min":0.0,"max":900.0,"step":10.0,"default":250.0},
            {"id":"drainage_capacity_m3_h","label":"Drain capacity","unit":"m³/h","min":100.0,"max":1600.0,"step":25.0,"default":200.0}
        ], "CITY DESIGN CHALLENGE", "Educational one-hectare catchment model; assumptions are disclosed in the educator view.", "10 MIN CHALLENGE"))

    missions.append(_create_mission(&"beam", "Build a bridge that holds", "ENGINEERING",
        "A bridge must carry a heavy load without bending too far. Change its length, material and load, then watch the structure respond in front of you.",
        "Discover why a longer bridge, a heavier load or a stiffer material changes how much a bridge bends.",
        [
            {"id":"span_m","label":"Bridge length","unit":"m","min":0.5,"max":5.0,"step":0.05,"default":2.0},
            {"id":"load_n","label":"Weight on the bridge","unit":"N","min":50.0,"max":5000.0,"step":10.0,"default":1000.0},
            {"id":"youngs_modulus_gpa","label":"Material stiffness","unit":"GPa","min":1.0,"max":300.0,"step":1.0,"default":200.0},
            {"id":"second_moment_m4","label":"Beam thickness / shape","unit":"m⁴","min":0.000001,"max":0.0002,"step":0.000001,"default":0.0000667}
        ], "BRIDGE DESIGN CHALLENGE", "Ideal elastic beam model; not a real structural safety assessment.", "10 MIN CHALLENGE"))

    missions.append(_create_mission(&"pendulum", "Master the moving swing", "PHYSICS",
        "Set a swing moving, change its rope length and starting position, and watch each movement unfold. Try to work out what makes a swing take more time.",
        "Connect the length of a swing and the size of its starting movement to the time it takes to complete one cycle.",
        [
            {"id":"length_m","label":"Rope length","unit":"m","min":0.35,"max":2.0,"step":0.05,"default":1.0},
            {"id":"initial_angle_deg","label":"Starting angle","unit":"°","min":5.0,"max":85.0,"step":1.0,"default":35.0},
            {"id":"gravity_m_s2","label":"Gravity","unit":"m/s²","min":1.0,"max":20.0,"step":0.01,"default":9.81}
        ], "MOTION CHALLENGE", "Ideal finite-amplitude pendulum model; friction and rope elasticity are not represented.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"diffusion", "Watch tiny particles spread", "LIFE SCIENCE",
        "Imagine a crowded group of tiny particles in one part of a space. Change how quickly they move and how long you wait. Watch the crowded area spread out in 3D.",
        "Explain why particles spread from crowded areas into less crowded areas, and how time and movement speed change the result.",
        [
            {"id":"diffusivity_m2_s","label":"How quickly particles move","unit":"m²/s","min":0.000000000001,"max":0.00000001,"step":0.000000000001,"default":0.000000000017},
            {"id":"domain_length_m","label":"Size of the space","unit":"m","min":0.000001,"max":0.001,"step":0.000001,"default":0.0002},
            {"id":"initial_concentration","label":"Starting amount","unit":"relative","min":0.1,"max":2.0,"step":0.05,"default":1.0},
            {"id":"elapsed_s","label":"Time passing","unit":"s","min":0.1,"max":120.0,"step":0.1,"default":10.0}
        ], "PARTICLE MOVEMENT CHALLENGE", "Educational diffusion model; the 3D field is calculated, not a live microscopic recording.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"reaction_landscape", "Tune a chemical reaction", "CHEMISTRY",
        "Work inside a reaction-analysis bay. Raise or lower the chamber temperature, run the reaction model and watch the reaction-rate indicator respond.",
        "Explore how temperature changes the rate constant in an Arrhenius-style reaction model.",
        [
            {"id":"temperature_k","label":"Reaction temperature","unit":"K","min":1250.0,"max":1650.0,"step":50.0,"default":1450.0}
        ], "REACTION KINETICS CHALLENGE", "Educational Arrhenius fit to a sourced kinetics table; the chamber is a schematic visualisation, not a live chemical experiment.", "8 MIN CHALLENGE"))

    return missions


static func get_by_id(mission_id: StringName) -> RigorMissionDefinition:
    for mission: RigorMissionDefinition in get_all():
        if mission.mission_id == mission_id:
            return mission
    return null


static func _create_mission(mission_id: StringName, title: String, discipline: String, description: String, learning_outcome: String, parameters: Array[Dictionary], experience_type: String, source_label: String, level: String) -> RigorMissionDefinition:
    var mission := MissionDefinitionScript.new() as RigorMissionDefinition
    mission.mission_id = mission_id
    mission.title = title
    mission.discipline = discipline
    mission.description = description
    mission.learning_outcome = learning_outcome
    mission.evidence_note = experience_type
    mission.source_label = source_label
    mission.level = level
    mission.parameters = parameters
    return mission
