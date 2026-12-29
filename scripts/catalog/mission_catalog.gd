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

    missions.append(_create_mission(&"reaction_landscape", "Restore the Chemistry Wing", "CHEMISTRY",
        "Inspect the sealed acetaldehyde shock tube. Predict what a higher temperature will do to its fitted rate constant, commit your answer on the physical RISE / FALL / SAME pad, then run the NIST-bounded Arrhenius model. Complete the explanation and 1700 K transfer check to restore the wing. A separate beaker is provided for sample-handling practice; it is not the source reaction vessel.",
        "Use the Arrhenius relationship to explain why the fitted rate constant rises with temperature, and identify when a proposed temperature lies outside the validated 1250–1650 K fit range.",
        [
            {"id":"temperature_k","label":"Reaction temperature","unit":"K","min":1250.0,"max":1650.0,"step":50.0,"default":1450.0}
        ], "REACTION KINETICS CHALLENGE", "Educational Arrhenius fit to a sourced kinetics table; the chamber is a schematic visualisation, not a live chemical experiment.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"climate_co2", "Read the rising CO₂ record", "CLIMATE SCIENCE",
        "Explore real NOAA monthly atmospheric carbon-dioxide measurements. Pick a baseline year, run the comparison and inspect how the station and global records differ.",
        "Compare measured carbon-dioxide concentrations across time without mistaking an observation record for a future climate forecast.",
        [
            {"id":"baseline_year","label":"Baseline year","unit":"year","min":1958.0,"max":2024.0,"step":1.0,"default":2000.0}
        ], "OBSERVATION CHALLENGE", "NOAA Global Monitoring Laboratory / Mauna Loa and global marine-surface monthly mean CO₂ measurements.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"earthquake_catalog", "Explore the earthquake record", "GEOSCIENCE",
        "Filter a real USGS-ComCat-derived catalogue by starting year and minimum magnitude. Explore event locations and annual counts on the physical globe.",
        "Read historical earthquake catalogue patterns and understand why an observed catalogue is not an earthquake prediction.",
        [
            {"id":"start_year","label":"Start year","unit":"year","min":1900.0,"max":2026.0,"step":1.0,"default":2000.0},
            {"id":"minimum_magnitude","label":"Minimum magnitude","unit":"M","min":6.0,"max":9.0,"step":0.1,"default":6.5}
        ], "CATALOGUE EXPLORATION", "USGS-ComCat-derived worldwide preferred-magnitude M6+ event snapshot dated 2026-10-29 / CC BY 4.0 attribution.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"openflume_piv", "Inspect measured water flow", "FLUID MECHANICS",
        "Choose one of the measured OpenFlume gate conditions. Run the model to inspect the source PIV velocity profile, sample variation and uncertainty.",
        "Interpret a measured fluid velocity profile and distinguish source-reported standard deviation from a confidence interval.",
        [
            {"id":"gate_condition_code","label":"Measured gate condition","unit":"source code","min":9.0,"max":40.0,"step":1.0,"default":22.0,"options":[9,13,17,22,27,33,40]}
        ], "MEASURED PIV CHALLENGE", "Brown University Harris Lab OpenFlume repository / Experimental Validation / PIV speed sweep / CC BY-SA 4.0.", "8 MIN CHALLENGE"))

    missions.append(_create_mission(&"exoplanet_population", "Explore the exoplanet archive", "ASTRONOMY",
        "Filter confirmed planets in a fixed NASA Exoplanet Archive snapshot by discovery year, method, size and orbital period. Explore real catalogue records in the 3D atlas.",
        "Discover how selection filters shape a planet population and why a catalogue snapshot is not an unbiased census of planetary systems.",
        [
            {"id":"minimum_discovery_year","label":"Minimum discovery year","unit":"year","min":1992.0,"max":2026.0,"step":1.0,"default":2010.0},
            {"id":"discovery_method_code","label":"Discovery method","unit":"code","min":0.0,"max":7.0,"step":1.0,"default":0.0,"options":[0,1,2,3,4,5,6,7]},
            {"id":"maximum_radius_earth","label":"Maximum planet radius","unit":"Earth radii","min":0.2,"max":50.0,"step":0.1,"default":10.0},
            {"id":"maximum_orbital_period_days","label":"Maximum orbital period","unit":"days","min":1.0,"max":36500.0,"step":1.0,"default":3650.0}
        ], "ARCHIVE EXPLORATION", "NASA Exoplanet Archive / Planetary Systems Composite Parameters / snapshot 2026-11-03.", "10 MIN CHALLENGE"))

    missions.append(_create_mission(&"battery_ocv", "Investigate battery recovery", "ELECTROCHEMISTRY",
        "Choose a measured cell, conditioning direction and state-of-charge record. Compare real open-circuit-voltage relaxation traces over 24 hours.",
        "Interpret measured battery relaxation data and understand what OCV records can and cannot tell you about cell state.",
        [
            {"id":"battery_index","label":"Measured cell","unit":"cell","min":1.0,"max":8.0,"step":1.0,"default":1.0,"options":[1,2,3,4,5,6,7,8]},
            {"id":"conditioning_code","label":"Conditioning","unit":"code","min":0.0,"max":1.0,"step":1.0,"default":0.0,"options":[0,1]},
            {"id":"soc_percent","label":"State of charge","unit":"%","min":0.0,"max":100.0,"step":1.0,"default":50.0,"options":[0,20,40,50,60,80,100]}
        ], "ELECTROCHEMISTRY CHALLENGE", "Voicila et al. / IEEE DataPort DOI 10.21227/651q-8v82 / CC BY 4.0.", "10 MIN CHALLENGE"))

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
