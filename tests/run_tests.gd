extends SceneTree

const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const ChemistryMissionScript = preload("res://scripts/game/chemistry_mission.gd")

var _failure_count := 0


func _init() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_arrhenius_model()
    _test_chemistry_mission_definition()
    await _test_direct_chemistry_boot()

    if _failure_count > 0:
        push_error("RIGOR XR Chemistry tests failed: " + str(_failure_count) + " check(s).")
        quit(1)
        return
    print("RIGOR XR Chemistry tests: PASS (Arrhenius fit, NIST reference table, range guard, direct lab boot, furnished room and shared signal contract).")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failure_count += 1
        push_error(message)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
    _check(absf(actual - expected) <= tolerance, message + " | actual=" + str(actual) + " expected=" + str(expected))


func _test_arrhenius_model() -> void:
    var adapter := ScienceAdapterScript.new()
    var parameters := {"temperature_k": 1450.0}
    var result: Dictionary = adapter.run_experiment(&"reaction_landscape", parameters)
    _check(str(result.get("status", "")) == "ok", "The default 1450 K Chemistry run must be accepted.")

    var expected := ScienceAdapterScript.calculate_rate_constant(1450.0)
    var metrics: Dictionary = result.get("metrics", {})
    _near(float(metrics.get("rate_constant_s_1", -1.0)), expected, maxf(expected * 1e-10, 1e-10), "The Arrhenius result must match the published A, Ea and R constants.")
    _check(float(metrics.get("activation_energy_kJ_mol", 0.0)) > 309.0, "The reported activation energy must be 309.049 kJ/mol.")
    _check(float(metrics.get("reaction_order", 0.0)) == 1.0, "Acetaldehyde decomposition is represented as first-order.")
    _check(result.get("reference_series", {}).get("points", []).size() > 0, "The bundled NIST table must load as reference markers.")

    var low_rate := ScienceAdapterScript.calculate_rate_constant(1250.0)
    var mid_rate := ScienceAdapterScript.calculate_rate_constant(1450.0)
    var high_rate := ScienceAdapterScript.calculate_rate_constant(1650.0)
    _check(low_rate < mid_rate and mid_rate < high_rate, "The fitted rate constant must increase monotonically with temperature.")

    var outside_low: Dictionary = adapter.run_experiment(&"reaction_landscape", {"temperature_k": 1249.9})
    var outside_high: Dictionary = adapter.run_experiment(&"reaction_landscape", {"temperature_k": 1700.0})
    _check(str(outside_low.get("status", "")) == "error", "Temperatures below the measured fit interval must be rejected.")
    _check(str(outside_high.get("status", "")) == "error", "The unseen 1700 K transfer case must not be reported as a validated fit result.")

    var unknown: Dictionary = adapter.run_experiment(&"pendulum", {"temperature_k": 1450.0})
    _check(str(unknown.get("status", "")) == "error", "Other world models must not be exposed by the Chemistry-only build.")


func _test_chemistry_mission_definition() -> void:
    var mission = ChemistryMissionScript.build()
    _check(mission != null and mission.is_valid(), "The Chemistry Wing mission definition must validate.")
    if mission == null:
        return
    _check(mission.mission_id == &"reaction_landscape", "The single shipped mission ID must remain stable for saved evidence.")
    _check(mission.parameters.size() == 1 and mission.parameters[0].get("id", "") == "temperature_k", "The Chemistry mission must expose only the reaction-temperature control.")
    _check(float(mission.parameters[0].get("min", 0.0)) == 1250.0 and float(mission.parameters[0].get("max", 0.0)) == 1650.0, "The player control must stay inside the validated fit range.")


func _test_direct_chemistry_boot() -> void:
    var packed_scene := load("res://scenes/main.tscn") as PackedScene
    _check(packed_scene != null, "The chemistry-only main scene must load.")
    if packed_scene == null:
        return

    var game := packed_scene.instantiate()
    root.add_child(game)
    await process_frame
    await process_frame
    await process_frame

    var player := game.get_node_or_null("Player") as CharacterBody3D
    var lab := game.get_node_or_null("Lab") as Node3D
    _check(player != null, "The main scene must create the first-person player immediately.")
    _check(lab != null, "The main scene must open the Chemistry lab immediately.")
    _check(game.get_node_or_null("SenseLayer") != null and game.get_node_or_null("Audio") != null, "Sense Layer and Audio integration mounts must exist at stable paths.")
    var sense_runtime := game.get_node_or_null("SenseLayer/ChemistrySenseRuntime")
    _check(sense_runtime != null and sense_runtime.get_node_or_null("StirringResistance") != null, "Nemotron Sense Layer must be mounted in the live Chemistry scene.")
    var audio_manager := root.get_node_or_null("AudioManager")
    var music_manager := root.get_node_or_null("MusicManager")
    var sense_manager := root.get_node_or_null("SenseManager")
    _check(audio_manager != null and music_manager != null and sense_manager != null, "AudioManager, MusicManager and SenseManager autoloads must be registered.")
    if sense_manager != null:
        _check(sense_manager.has_method("set_captions_enabled") and sense_manager.has_method("trigger_waft"), "SenseManager must expose caption and waft interactions.")
    if audio_manager != null:
        _check(audio_manager.has_method("set_music_volume") and audio_manager.has_method("set_sfx_volume") and audio_manager.has_method("set_ambience_volume"), "AudioManager must expose all user volume controls.")
    _check(game.find_child("MissionDirectory", true, false) == null, "The chemistry-only launch must not create the legacy dashboard.")
    _check(game.find_child("RIGORResearchCampus", true, false) == null, "The chemistry-only launch must not create the legacy campus.")

    if player != null:
        var camera := player.get_node_or_null("FirstPersonCamera") as Camera3D
        _check(camera != null and camera.current, "The desktop first-person camera must be active on launch.")

    if lab != null:
        var mission = lab.get("_mission")
        _check(mission != null and mission.mission_id == &"reaction_landscape", "The only active mission must be Chemistry Wing.")
        var stage := lab.get_node_or_null("SpatialLearningStage")
        var room := stage.get_node_or_null("AfterhoursFurnishedChemistryRoom") if stage != null else null
        _check(room is Node3D, "The furnished Chemistry GLB must be loaded into the active lab.")
        var apparatus := lab.get_node_or_null("ExperimentApparatus")
        _check(apparatus != null and apparatus.get_node_or_null("ShockTubeReactionVessel") is MeshInstance3D, "The sealed shock tube must be present.")
        _check(apparatus != null and apparatus.get_node_or_null("ReactionPredictionPad") is Node3D, "The three-way physical prediction pad must be present.")
        _check(apparatus != null and apparatus.get_node_or_null("ChemistryPrepBeaker") is RigidBody3D, "The separate sample-handling beaker must be present.")
        var beaker := apparatus.get_node_or_null("ChemistryPrepBeaker") as RigidBody3D if apparatus != null else null
        var sample := beaker.find_child("ChemistrySenseSample", true, false) if beaker != null else null
        _check(sample != null and bool(sample.get("dangerous_to_sniff")), "The Sense Layer training sample must be attached to the actual beaker and retain its waft-only safety state.")
        _check(apparatus != null and apparatus.get_node_or_null("PatchRobotInteraction") is Area3D, "PATCH must expose its interaction target.")
        _check(stage != null and stage.get_node_or_null("ChemistryPowerRelay") is Node3D, "The mastery relay must exist in the Chemistry room.")
        var prediction_pad := apparatus.get_node_or_null("ReactionPredictionPad") as Node3D if apparatus != null else null
        var switch_count := 0
        if prediction_pad != null:
            for child in prediction_pad.get_children():
                if child is Area3D and (child as Area3D).is_in_group("rigor_interactable"):
                    switch_count += 1
        _check(switch_count == 3, "The prediction pad must expose RISE, FALL and SAME as three physical interactions.")

    var signal_bus := root.get_node_or_null("GameSignals")
    _check(signal_bus != null, "The shared GameSignals autoload must be registered.")
    if signal_bus != null:
        for signal_name in [
            "lab_entered",
            "prediction_committed",
            "experiment_run_started",
            "experiment_run_completed",
            "explanation_step_completed",
            "transfer_case_completed",
            "misconception_hint_requested",
            "misconception_hint_provided",
            "sense_cue_requested",
            "sense_cue_completed",
            "audio_cue_requested",
            "haptic_cue_requested",
            "visual_cue_requested",
            "caption_requested",
            "technique_observed",
            "mastery_completed",
            "power_restored",
            "lab_exit_requested"
        ]:
            _check(signal_bus.has_signal(signal_name), "Shared signal stub is missing: " + signal_name)

    game.queue_free()
    await process_frame
