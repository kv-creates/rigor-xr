extends RefCounted
class_name RigorMissionCatalog

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")


static func get_all() -> Array[RigorMissionDefinition]:
    var missions: Array[RigorMissionDefinition] = []

    missions.append(_create_mission(
        &"pendulum",
        "Where the approximation bends",
        "PHYSICS",
        "A pendulum is simple until the swing gets wide. Compare the small-angle prediction with finite-amplitude motion and inspect when the approximation stops being useful.",
        "Explain why the small-angle approximation has a limited domain and identify how initial angle changes the period.",
        [
            {"id": "length_m", "label": "Pendulum length", "unit": "m", "min": 0.2, "max": 2.0, "step": 0.05, "default": 1.0},
            {"id": "initial_angle_deg", "label": "Initial angle", "unit": "°", "min": 5.0, "max": 85.0, "step": 1.0, "default": 35.0},
            {"id": "gravity_m_s2", "label": "Gravitational field", "unit": "m/s²", "min": 1.0, "max": 20.0, "step": 0.01, "default": 9.81}
        ]
    ))
    missions.append(_create_mission(
        &"beam",
        "Stiffness under load",
        "ENGINEERING",
        "Explore how span, stiffness, and a central point load shape the deflection of a simply supported beam. The model exposes the second moment of area so section geometry is not hidden.",
        "Relate beam span, section stiffness, Young's modulus, and a central point load to elastic deflection under the stated Euler–Bernoulli assumptions.",
        [
            {"id": "span_m", "label": "Beam span", "unit": "m", "min": 0.5, "max": 5.0, "step": 0.05, "default": 2.0},
            {"id": "load_n", "label": "Central load", "unit": "N", "min": 50.0, "max": 5000.0, "step": 10.0, "default": 1000.0},
            {"id": "youngs_modulus_gpa", "label": "Young's modulus", "unit": "GPa", "min": 1.0, "max": 300.0, "step": 1.0, "default": 200.0},
            {"id": "second_moment_m4", "label": "Second moment of area", "unit": "m⁴", "min": 0.000001, "max": 0.0002, "step": 0.000001, "default": 0.0000667}
        ]
    ))
    missions.append(_create_mission(
        &"reaction_landscape",
        "The reaction landscape",
        "CHEMISTRY",
        "Read a reaction-coordinate energy profile. Move the reaction conditions and distinguish the activation barrier from the overall enthalpy change.",
        "Interpret activation energy and reaction enthalpy without confusing a conceptual energy profile with a quantum-chemistry calculation.",
        [
            {"id": "activation_energy_kj_mol", "label": "Activation barrier", "unit": "kJ/mol", "min": 10.0, "max": 180.0, "step": 1.0, "default": 75.0},
            {"id": "reaction_enthalpy_kj_mol", "label": "Reaction enthalpy", "unit": "kJ/mol", "min": -120.0, "max": 120.0, "step": 1.0, "default": -20.0},
            {"id": "reaction_progress", "label": "Reaction progress", "unit": "%", "min": 0.0, "max": 100.0, "step": 1.0, "default": 50.0}
        ]
    ))
    missions.append(_create_mission(
        &"diffusion",
        "The moving gradient",
        "BIOLOGY",
        "Follow a bounded concentration gradient as diffusion proceeds. The quantitative model remains separate from illustrative particles and visual effects.",
        "Describe how diffusivity, domain length, and elapsed time change a one-dimensional or compartment-based concentration profile.",
        [
            {"id": "diffusivity_m2_s", "label": "Diffusivity", "unit": "m²/s", "min": 0.000000000001, "max": 0.00000001, "step": 0.000000000001, "default": 0.0000000001},
            {"id": "domain_length_m", "label": "Domain length", "unit": "m", "min": 0.000001, "max": 0.001, "step": 0.000001, "default": 0.0002},
            {"id": "initial_concentration", "label": "Initial concentration", "unit": "relative", "min": 0.1, "max": 2.0, "step": 0.05, "default": 1.0},
            {"id": "elapsed_s", "label": "Elapsed time", "unit": "s", "min": 0.1, "max": 120.0, "step": 0.1, "default": 10.0}
        ]
    ))

    return missions


static func get_by_id(mission_id: StringName) -> RigorMissionDefinition:
    for mission: RigorMissionDefinition in get_all():
        if mission.mission_id == mission_id:
            return mission
    return null


static func _create_mission(
    mission_id: StringName,
    title: String,
    discipline: String,
    description: String,
    learning_outcome: String,
    parameters: Array[Dictionary]
) -> RigorMissionDefinition:
    var mission := MissionDefinitionScript.new() as RigorMissionDefinition
    mission.mission_id = mission_id
    mission.title = title
    mission.discipline = discipline
    mission.description = description
    mission.learning_outcome = learning_outcome
    mission.parameters = parameters
    return mission
