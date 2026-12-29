extends RefCounted
class_name RigorScenarioLibrary

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")


static func get_scenarios(mission_id: StringName) -> Array[Dictionary]:
    var base := MissionCatalogScript.get_by_id(mission_id)
    if base == null:
        return []
    var defaults: Dictionary = {}
    for parameter: Dictionary in base.parameters:
        defaults[str(parameter.id)] = float(parameter.get("default", 0.0))
    var scenarios: Array[Dictionary] = []
    match mission_id:
        &"pendulum":
            scenarios = [
                _scenario("Short rope", "Try a short swing and notice its rhythm.", defaults.merged({"length_m": 0.5, "initial_angle_deg": 20.0}, true)),
                _scenario("Long rope", "Keep the start angle similar, but make the rope longer.", defaults.merged({"length_m": 2.0, "initial_angle_deg": 20.0}, true)),
                _scenario("Big push", "Start the swing from a much higher position.", defaults.merged({"initial_angle_deg": 75.0}, true)),
                _scenario("Moon gravity", "Keep the swing the same, but change the pull of gravity.", defaults.merged({"gravity_m_s2": 1.62}, true))
            ]
        &"beam":
            scenarios = [
                _scenario("Everyday bridge", "A short bridge carrying a moderate load.", defaults.merged({"span_m": 2.0, "load_n": 1000.0}, true)),
                _scenario("Long crossing", "Stretch the bridge and increase the load.", defaults.merged({"span_m": 5.0, "load_n": 2500.0}, true)),
                _scenario("Stiffer material", "Use a stiffer material and a deeper beam.", defaults.merged({"youngs_modulus_gpa": 300.0, "second_moment_m4": 0.0002}, true)),
                _scenario("Flexible material", "Try a much more flexible material.", defaults.merged({"youngs_modulus_gpa": 1.0, "second_moment_m4": 0.000001}, true))
            ]
        &"diffusion":
            scenarios = [
                _scenario("Slow spread", "Particles move slowly through a large space.", defaults.merged({"diffusivity_m2_s": 5.3e-11, "domain_length_m": 0.001, "elapsed_s": 10.0}, true)),
                _scenario("Fast spread", "Give particles more time and a faster movement rate.", defaults.merged({"diffusivity_m2_s": 1.0e-8, "domain_length_m": 0.0001, "elapsed_s": 120.0}, true)),
                _scenario("A quick look", "Pause the experiment soon after it begins.", defaults.merged({"elapsed_s": 0.5}, true))
            ]
        &"reaction_landscape":
            scenarios = [
                _scenario("Cool chamber", "Lower the reaction temperature and compare the rate constant.", defaults.merged({"temperature_k": 1250.0}, true)),
                _scenario("Hot chamber", "Raise the reaction temperature and inspect the faster rate.", defaults.merged({"temperature_k": 1650.0}, true)),
                _scenario("Reference condition", "Return to the middle of the source-bounded range.", defaults.merged({"temperature_k": 1450.0}, true))
            ]
        &"monsoon_city":
            scenarios = [
                _scenario("Green neighbourhood", "Add gardens and water storage before the storm arrives.", defaults),
                _scenario("Concrete everywhere", "Remove the added green spaces and storage. Watch where the rain goes.", defaults.merged({"green_infrastructure_pct": 0.0, "detention_storage_m3": 0.0}, true)),
                _scenario("Cloudburst", "Try a short, intense storm over the same neighbourhood.", defaults.merged({"rainfall_mm": 220.0, "storm_duration_h": 1.5}, true))
            ]
    return scenarios


static func _scenario(title: String, description: String, parameters: Dictionary) -> Dictionary:
    return {"title": title, "description": description, "parameters": parameters.duplicate(true)}
