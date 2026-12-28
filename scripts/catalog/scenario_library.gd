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
                _scenario("Small-angle check", "5° launch · compare with the approximation", defaults.merged({"initial_angle_deg": 5.0}, true)),
                _scenario("Large-amplitude swing", "85° launch · expose the small-angle error", defaults.merged({"initial_angle_deg": 85.0}, true)),
                _scenario("Lunar laboratory", "Moon gravity · same pendulum, another field", defaults.merged({"gravity_m_s2": 1.62}, true)),
                _scenario("Long pendulum", "2 m string · test the length relationship", defaults.merged({"length_m": 2.0}, true))
            ]
        &"beam":
            scenarios = [
                _scenario("Steel reference", "2 m span · central 1 kN load", defaults.merged({"span_m": 2.0, "load_n": 1000.0, "youngs_modulus_gpa": 200.0}, true)),
                _scenario("Long-span challenge", "5 m span · maximum catalogued load", defaults.merged({"span_m": 5.0, "load_n": 5000.0}, true)),
                _scenario("Stiff section", "High flexural rigidity · compare deflection", defaults.merged({"youngs_modulus_gpa": 300.0, "second_moment_m4": 0.0002}, true)),
                _scenario("Flexible material", "Low modulus and section stiffness", defaults.merged({"youngs_modulus_gpa": 1.0, "second_moment_m4": 0.000001}, true))
            ]
        &"reaction_landscape":
            scenarios = [
                _scenario("Lower-temperature run", "1250 K · source-range lower condition", defaults.merged({"temperature_k": 1250.0}, true)),
                _scenario("Reference temperature", "1450 K · mid-range condition", defaults.merged({"temperature_k": 1450.0}, true)),
                _scenario("High-temperature run", "1650 K · source-range upper condition", defaults.merged({"temperature_k": 1650.0}, true))
            ]
        &"diffusion":
            scenarios = [
                _scenario("Viscous / slow", "50% glycerol reference scale · low D", defaults.merged({"diffusivity_m2_s": 5.3e-11, "domain_length_m": 0.001, "elapsed_s": 10.0}, true)),
                _scenario("Fast molecular spread", "Increase D and observe profile equilibration", defaults.merged({"diffusivity_m2_s": 1.0e-8, "domain_length_m": 0.0001, "elapsed_s": 120.0}, true)),
                _scenario("Short observation", "Same material · shorter observation window", defaults.merged({"elapsed_s": 0.5}, true))
            ]
        &"climate_co2":
            scenarios = [
                _scenario("Full instrumental record", "Compare the longest available observation span", defaults.merged({"baseline_year": 1959.0}, true)),
                _scenario("Modern era", "Compare from 1990 onward", defaults.merged({"baseline_year": 1990.0}, true)),
                _scenario("Recent decade", "Compare from 2015 onward", defaults.merged({"baseline_year": 2015.0}, true))
            ]
        &"earthquake_catalog":
            scenarios = [
                _scenario("Global M6+ archive", "All available years · magnitude 6+", defaults.merged({"start_year": 1900.0, "minimum_magnitude": 6.0}, true)),
                _scenario("Recent major events", "Since 2000 · magnitude 7+", defaults.merged({"start_year": 2000.0, "minimum_magnitude": 7.0}, true)),
                _scenario("Great earthquakes", "All available years · magnitude 8.5+", defaults.merged({"start_year": 1900.0, "minimum_magnitude": 8.5}, true))
            ]
        &"openflume_piv":
            for code in [9, 13, 17, 22, 27, 33, 40]:
                scenarios.append(_scenario("PIV source condition %02d" % code, "Load the original 58-point measured profile", defaults.merged({"gate_condition_code": float(code)}, true)))
        &"exoplanet_population":
            scenarios = [
                _scenario("All confirmed planets", "Full PSCompPars snapshot", defaults.merged({"discovery_method_code": 0.0}, true)),
                _scenario("Transit discoveries", "Transit-selected population", defaults.merged({"discovery_method_code": 1.0}, true)),
                _scenario("Radial velocity", "Radial-velocity discovery sample", defaults.merged({"discovery_method_code": 2.0}, true)),
                _scenario("Compact worlds", "Transit discoveries · radius ≤ 4 Earth radii", defaults.merged({"discovery_method_code": 1.0, "maximum_radius_earth": 4.0, "maximum_orbital_period_days": 100.0}, true))
            ]
        &"monsoon_city":
            scenarios = [
                _scenario("Baseline neighbourhood", "No added green infrastructure or detention; establish the reference water balance.", defaults.merged({"green_infrastructure_pct": 0.0, "detention_storage_m3": 0.0}, true)),
                _scenario("Sponge blocks", "Convert 30% of the site to green infrastructure and add moderate detention.", defaults.merged({"green_infrastructure_pct": 30.0, "detention_storage_m3": 450.0}, true)),
                _scenario("Intense cloudburst", "Push the same neighbourhood through a shorter, heavier storm.", defaults.merged({"rainfall_mm": 220.0, "storm_duration_h": 1.5}, true))
            ]
        &"battery_ocv":
            scenarios = [
                _scenario("APR / charge / 80%", "LiFePO4 · source cell BATT_001", defaults.merged({"battery_index": 1.0, "conditioning_code": 0.0, "soc_percent": 80.0}, true)),
                _scenario("APR / discharge / 50%", "LiFePO4 · measured discharge trace", defaults.merged({"battery_index": 1.0, "conditioning_code": 1.0, "soc_percent": 50.0}, true)),
                _scenario("BSE / charge / 100%", "LiFePO4 · source cell BATT_002", defaults.merged({"battery_index": 2.0, "conditioning_code": 0.0, "soc_percent": 100.0}, true)),
                _scenario("Samsung / discharge / 0%", "NMC · source cell BATT_003", defaults.merged({"battery_index": 3.0, "conditioning_code": 1.0, "soc_percent": 0.0}, true))
            ]
    return scenarios


static func _scenario(title: String, description: String, parameters: Dictionary) -> Dictionary:
    return {"title": title, "description": description, "parameters": parameters.duplicate(true)}
