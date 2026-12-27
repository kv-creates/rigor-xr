extends RefCounted
class_name RigorMissionCatalog

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")


static func get_all() -> Array[RigorMissionDefinition]:
    var missions: Array[RigorMissionDefinition] = []
    missions.append(_create_mission(&"pendulum", "Beyond the small-angle rule", "PHYSICS",
        "A precision pendulum experiment. Compare the small-angle approximation with the exact finite-amplitude period, inspect the ideal trajectory, then interrogate a separate damped laboratory sensor trace.",
        "Explain the limits of the small-angle approximation and quantify how amplitude changes the period.",
        [
            {"id":"length_m","label":"Pendulum length","unit":"m","min":0.2,"max":2.0,"step":0.05,"default":1.0},
            {"id":"initial_angle_deg","label":"Initial angle","unit":"°","min":5.0,"max":85.0,"step":1.0,"default":35.0},
            {"id":"gravity_m_s2","label":"Gravitational field","unit":"m/s²","min":1.0,"max":20.0,"step":0.01,"default":9.81}
        ], "REAL SENSOR DATA + ANALYTICAL MODEL", "PASCO rotary-motion sensor / Enze Xu et al. Damped Pendulum Dataset / Apache-2.0"))

    missions.append(_create_mission(&"beam", "Stiffness, load & real vibration", "ENGINEERING",
        "Investigate a simply supported beam under a central point load. Compare the analytical elastic deflection with a separate measured cantilever vibration experiment; the two setups are not interchangeable.",
        "Connect span, stiffness, section geometry, and load to elastic deflection while distinguishing static bending from measured free vibration.",
        [
            {"id":"span_m","label":"Beam span","unit":"m","min":0.5,"max":5.0,"step":0.05,"default":2.0},
            {"id":"load_n","label":"Central load","unit":"N","min":50.0,"max":5000.0,"step":10.0,"default":1000.0},
            {"id":"youngs_modulus_gpa","label":"Young's modulus","unit":"GPa","min":1.0,"max":300.0,"step":1.0,"default":200.0},
            {"id":"second_moment_m4","label":"Second moment of area","unit":"m⁴","min":0.000001,"max":0.0002,"step":0.000001,"default":0.0000667}
        ], "ANALYTICAL MODEL + SEPARATE MEASURED REFERENCE", "Euler–Bernoulli theory / ARTS Laboratory cantilever vibration dataset / CC BY-SA 4.0"))

    missions.append(_create_mission(&"reaction_landscape", "Thermal decomposition kinetics", "CHEMISTRY",
        "Study the direct shock-tube measurement of gas-phase acetaldehyde decomposition. Adjust temperature, calculate the Arrhenius rate constant, and compare it with NIST table values derived from the published fit.",
        "Interpret first-order gas-phase reaction kinetics, activation energy, source-reported conditions, and the distinction between experimental fits and fit-derived table values.",
        [{"id":"temperature_k","label":"Reaction temperature","unit":"K","min":1250.0,"max":1650.0,"step":5.0,"default":1450.0}],
        "DIRECT SHOCK-TUBE EXPERIMENT + FIT-DERIVED TABLE", "NIST Chemical Kinetics Database / Bentz, Striebel & Olzmann (2008)"))

    missions.append(_create_mission(&"diffusion", "Diffusion across a gradient", "BIOPHYSICS",
        "Explore a one-dimensional Fickian concentration step and inspect published confocal measurements of Alexa 647 dye diffusion through water-glycerol mixtures. Measured coefficients remain separate from the calculated profile.",
        "Explain conservation under no-flux boundaries and relate molecular diffusion to solvent composition and measured uncertainty.",
        [
            {"id":"diffusivity_m2_s","label":"Diffusivity","unit":"m²/s","min":0.000000000001,"max":0.00000001,"step":0.000000000001,"default":0.000000000017},
            {"id":"domain_length_m","label":"Domain length","unit":"m","min":0.000001,"max":0.001,"step":0.000001,"default":0.0002},
            {"id":"initial_concentration","label":"Initial concentration","unit":"relative","min":0.1,"max":2.0,"step":0.05,"default":1.0},
            {"id":"elapsed_s","label":"Elapsed time","unit":"s","min":0.1,"max":120.0,"step":0.1,"default":10.0}
        ], "ANALYTICAL TRANSPORT MODEL + MEASURED COEFFICIENTS", "Bathe-Peters et al. (2020), Data in Brief 29, 105063 / CC BY-4.0"))

    missions.append(_create_mission(&"climate_co2", "The Keeling curve & global CO₂", "CLIMATE SCIENCE",
        "Interrogate the actual NOAA atmospheric carbon dioxide record. Compare monthly Mauna Loa observations with the global marine-surface average, select a baseline year, and separate seasonal variation from the NOAA-processed trend. This is observation analysis, not a climate forecast.",
        "Interpret the long-run rise and seasonal cycle in atmospheric CO₂, compare station and global records, and distinguish measured means from processed trends.",
        [{"id":"baseline_year","label":"Comparison baseline year","unit":"year","min":1958.0,"max":2024.0,"step":1.0,"default":1959.0}],
        "REAL MONTHLY OBSERVATIONS + NOAA-PROCESSED TREND", "NOAA Global Monitoring Laboratory / CC0 1.0"))

    missions.append(_create_mission(&"earthquake_catalog", "The global seismic record", "GEOSCIENCE",
        "Explore 14,477 real global magnitude-6+ catalogue events derived from USGS ComCat records. Filter by time and magnitude, map epicentres on a 3D globe, and examine annual counts and reported depths. This is catalogue analysis, not earthquake prediction.",
        "Understand event catalogues, magnitude types, historical network coverage, spatial distribution, and why observations cannot be used as deterministic earthquake forecasts.",
        [
            {"id":"start_year","label":"Start year","unit":"year","min":1900.0,"max":2026.0,"step":1.0,"default":1900.0},
            {"id":"minimum_magnitude","label":"Minimum magnitude","unit":"M","min":6.0,"max":9.0,"step":0.1,"default":6.0}
        ], "14,477 REAL GLOBAL EVENTS / SNAPSHOT 29 OCT 2026", "USGS ComCat-derived Live Atlas catalogue / CC BY-4.0"))

    missions.append(_create_mission(&"openflume_piv", "Flow profiles in an open-channel flume", "HYDRAULICS",
        "Inspect seven real particle-image-velocimetry (PIV) horizontal-velocity profiles from Brown University's OpenFlume laboratory. Select a measured source-condition code and examine observed velocity and reported standard deviation. Sample order is not a physical coordinate; no synthetic CFD field is invented.",
        "Interpret measured flow profiles and dispersion, inspect PIV uncertainty, and distinguish source-measured velocity from a numerically simulated fluid field.",
        [{"id":"gate_condition_code","label":"Source condition code","unit":"source ID","min":9.0,"max":40.0,"step":1.0,"default":22.0,"options":[9,13,17,22,27,33,40]}],
        "REAL PARTICLE-IMAGE-VELOCIMETRY / MEASURED VELOCITY + STD DEV", "Brown University Harris Lab OpenFlume / CC BY-SA 4.0"))
    return missions


static func get_by_id(mission_id: StringName) -> RigorMissionDefinition:
    for mission: RigorMissionDefinition in get_all():
        if mission.mission_id == mission_id:
            return mission
    return null


static func _create_mission(mission_id: StringName, title: String, discipline: String, description: String, learning_outcome: String, parameters: Array[Dictionary], evidence_note: String = "", source_label: String = "") -> RigorMissionDefinition:
    var mission := MissionDefinitionScript.new() as RigorMissionDefinition
    mission.mission_id = mission_id
    mission.title = title
    mission.discipline = discipline
    mission.description = description
    mission.learning_outcome = learning_outcome
    mission.evidence_note = evidence_note
    mission.source_label = source_label
    mission.parameters = parameters
    return mission
