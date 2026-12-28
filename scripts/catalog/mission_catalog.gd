extends RefCounted
class_name RigorMissionCatalog

const MissionDefinitionScript = preload("res://scripts/catalog/mission_definition.gd")


static func get_all() -> Array[RigorMissionDefinition]:
    var missions: Array[RigorMissionDefinition] = []
    missions.append(_create_mission(&"pendulum", "Beyond the small-angle rule", "PHYSICS",
        "A precision pendulum experiment. Compare the small-angle approximation with the exact finite-amplitude period, inspect the ideal trajectory, then interrogate a separate damped laboratory sensor trace.",
        "Explain the limits of the small-angle approximation and quantify how amplitude changes the period.",
        [
            {"id":"length_m","label":"Pendulum length","unit":"m","min":0.35,"max":2.0,"step":0.05,"default":1.0},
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

    missions.append(_create_mission(&"exoplanet_population", "The confirmed exoplanet population", "ASTRONOMY",
        "Explore 6,451 confirmed planets from the NASA Exoplanet Archive snapshot. Filter the real catalogue by discovery era and method, compare planet radius with orbital period, inspect discovery counts, and open a 3D atlas of representative archive records. The atlas uses log-scaled visual spacing and is not an orbital mechanics simulation.",
        "Interpret how discovery method, survey era and selection bias shape the planets found; distinguish an archive's composite parameters from a fully self-consistent published solution for any one planet.",
        [
            {"id":"minimum_discovery_year","label":"Earliest discovery year","unit":"year","min":1992.0,"max":2026.0,"step":1.0,"default":1992.0},
            {"id":"discovery_method_code","label":"Discovery method","unit":"catalogue filter","min":0.0,"max":7.0,"step":1.0,"default":0.0,"options":[{"value":0,"label":"All methods"},{"value":1,"label":"Transit"},{"value":2,"label":"Radial velocity"},{"value":3,"label":"Microlensing"},{"value":4,"label":"Direct imaging"},{"value":5,"label":"Transit timing variations"},{"value":6,"label":"Eclipse timing variations"},{"value":7,"label":"Other methods"}]},
            {"id":"maximum_radius_earth","label":"Maximum planet radius","unit":"Earth radii","min":0.2,"max":50.0,"step":0.1,"default":50.0},
            {"id":"maximum_orbital_period_days","label":"Maximum orbital period","unit":"days","min":1.0,"max":36500.0,"step":1.0,"default":36500.0}
        ], "6,451 NASA CONFIRMED PLANETS / FIXED SNAPSHOT 03 NOV 2026", "NASA Exoplanet Archive / PSCompPars / source query and snapshot recorded in the data README"))

    missions.append(_create_mission(&"battery_ocv", "Battery chemistry & 24-hour OCV relaxation", "ELECTROCHEMISTRY",
        "Interrogate 30 real open-circuit-voltage relaxation traces from eight rechargeable cells across six chemistries. Select the source cell, charge or discharge conditioning, and a measured state-of-charge level. Compare opposite conditioning where the same cell/SOC trace exists. The app refuses unavailable source combinations rather than filling gaps.",
        "Explain why terminal voltage relaxes after a cell is disconnected, compare charge/discharge hysteresis at the same SOC, and distinguish measured open-circuit voltage from state-of-charge or state-of-health estimates.",
        [
            {"id":"battery_index","label":"Battery cell / chemistry","unit":"source cell","min":1.0,"max":8.0,"step":1.0,"default":1.0,"options":[{"value":1,"label":"APR · LiFePO4 · BATT_001"},{"value":2,"label":"BSE · LiFePO4 · BATT_002"},{"value":3,"label":"Samsung SG · NMC · BATT_003"},{"value":4,"label":"LG · LiCoO₂ · BATT_004"},{"value":5,"label":"Shenzhen OEM · LiCoO₂ · BATT_005"},{"value":6,"label":"Liter Energy · LiPo · BATT_006"},{"value":7,"label":"ARTS Energy · NiCd · BATT_007"},{"value":8,"label":"Auchan · NiMH · BATT_008"}]},
            {"id":"conditioning_code","label":"Conditioning procedure","unit":"source protocol","min":0.0,"max":1.0,"step":1.0,"default":0.0,"options":[{"value":0,"label":"After charge conditioning"},{"value":1,"label":"After discharge conditioning"}]},
            {"id":"soc_percent","label":"Target state of charge","unit":"%","min":0.0,"max":100.0,"step":1.0,"default":80.0,"options":[{"value":0,"label":"0% SOC"},{"value":20,"label":"20% SOC"},{"value":40,"label":"40% SOC"},{"value":50,"label":"50% SOC"},{"value":60,"label":"60% SOC"},{"value":80,"label":"80% SOC"},{"value":100,"label":"100% SOC"}]}
        ], "30 REAL 24-HOUR OCV MEASUREMENTS / 8 CELLS / 6 CHEMISTRIES", "Voicila et al. / IEEE DataPort DOI 10.21227/651q-8v82 / CC BY 4.0"))

    missions.append(_create_mission(&"monsoon_city", "MONSOON CITY — Design for the storm", "ENVIRONMENTAL SCIENCE",
        "A one-hectare schematic neighbourhood faces an intense monsoon event. Test how surface cover, green infrastructure, infiltration, detention and drainage change the neighbourhood water balance. The city is an educational model, not a mapped real location or a flood forecast.",
        "Trace rainfall into runoff, infiltration, storage and drainage; compare a baseline with an intervention; explain trade-offs and the limits of a simplified catchment model.",
        [
            {"id":"rainfall_mm","label":"Storm rainfall","unit":"mm","min":30.0,"max":240.0,"step":5.0,"default":120.0},
            {"id":"storm_duration_h","label":"Storm duration","unit":"h","min":1.0,"max":6.0,"step":0.5,"default":3.0},
            {"id":"impervious_pct","label":"Hard surface cover","unit":"%","min":20.0,"max":90.0,"step":1.0,"default":72.0},
            {"id":"green_infrastructure_pct","label":"Green infrastructure area","unit":"% of site","min":0.0,"max":50.0,"step":1.0,"default":18.0},
            {"id":"soil_infiltration_mm_h","label":"Soil infiltration capacity","unit":"mm/h","min":2.0,"max":60.0,"step":1.0,"default":18.0},
            {"id":"detention_storage_m3","label":"Detention storage","unit":"m³","min":0.0,"max":900.0,"step":10.0,"default":250.0},
            {"id":"drainage_capacity_m3_h","label":"Drainage capacity","unit":"m³/h","min":100.0,"max":1600.0,"step":25.0,"default":200.0}
        ], "SCHEMATIC CATCHMENT / EXPLICIT WATER-BALANCE MODEL", "RIGOR educational catchment model v1.0 / no external site observations"))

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
