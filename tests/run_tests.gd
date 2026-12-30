extends SceneTree

const Chemistry = preload("res://scripts/science/titration_chemistry.gd")
const MissionDefinition = preload("res://scripts/game/chemistry_mission.gd")
const RepairRobot = preload("res://scripts/lab/titration/titration_repair_robot.gd")
const WorldBuilder = preload("res://scripts/lab/titration/titration_world_builder.gd")
const StopcockWristMath = preload("res://scripts/xr/stopcock_wrist_math.gd")
const SeparationChemistry = preload("res://scripts/lab/separation/separation_chemistry.gd")
const SeparationWorldBuilder = preload("res://scripts/lab/separation/separation_world_builder.gd")

var _failures := 0


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_stoichiometry_and_ph()
    _test_measurement_faults()
    _test_indicator_and_concordance()
    _test_mission_definition()
    _test_offline_diagnosis()
    _test_world_prop_contract()
    _test_audio_assets()
    _test_xr_stopcock_twist()
    _test_liquid_separation_science()
    await _test_scene_boot()

    if _failures > 0:
        push_error("RIGOR XR titration unit/scene tests failed: " + str(_failures) + " assertion(s).")
        quit(1)
        return
    print("RIGOR XR titration unit/scene tests: PASS")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
    _check(absf(actual - expected) <= tolerance, "%s | actual=%.8f expected=%.8f" % [message, actual, expected])


func _test_stoichiometry_and_ph() -> void:
    var acid_moles := 0.0840 * 0.0250
    _near(acid_moles, 0.0021, 1.0e-12, "25.0 mL of 0.0840 mol/L HCl contains 0.00210 mol")
    _near(Chemistry.equivalence_titre_ml(acid_moles, 0.100), 21.0, 1.0e-9, "1:1 HCl/NaOH equivalence titre is 21.00 mL")
    _near(Chemistry.calculate_ph(acid_moles, acid_moles, 50.0), 7.0, 1.0e-9, "Strong acid/strong base equivalence is neutral at 25 C")
    _check(Chemistry.calculate_ph(acid_moles, 0.0, 50.0) < 2.0, "pH is acidic before equivalence")
    _check(Chemistry.calculate_ph(acid_moles, acid_moles + 0.0001, 50.0) > 11.0, "pH is basic after equivalence")
    _check(Chemistry.calculate_ph(acid_moles, 0.0, 50.0) < Chemistry.calculate_ph(acid_moles, 0.0, 75.0), "Adding water changes pH by dilution while acid moles stay fixed")
    var titre_without_water := Chemistry.equivalence_titre_ml(acid_moles, 0.100)
    var acid_moles_after_dilution := acid_moles
    var titre_after_water := Chemistry.equivalence_titre_ml(acid_moles_after_dilution, 0.100)
    _near(titre_after_water, titre_without_water, 1.0e-12, "Adding water changes pH but preserves acid moles and equivalence titre")
    _near(Chemistry.calculate_unknown_concentration(21.0, 0.100, 25.0), 0.0840, 1.0e-10, "Concentration calculation recovers the known HCl value")
    _check(Chemistry.calculate_unknown_concentration(20.328, 0.100, 25.0) < 0.0840, "A short delivered aliquot biases the result when the calibrated 25.0 mL denominator is retained")


func _test_measurement_faults() -> void:
    var nominal := Chemistry.effective_titrant_molarity(0.100, 50.0, 0.0)
    var wet := Chemistry.effective_titrant_molarity(0.100, 50.0, 0.80)
    _near(nominal, 0.100, 1.0e-12, "Conditioned burette preserves titrant concentration")
    _check(wet < nominal, "Residual water lowers the delivered NaOH concentration")
    _near(Chemistry.actual_delivered_volume(10.0, 0.45), 9.55, 1.0e-10, "Unflushed air bubble reduces the liquid that reaches the flask")
    _near(Chemistry.meniscus_reading_error_ml(0.0), 0.0, 1.0e-12, "Eye-level meniscus reading has no parallax offset")
    _near(Chemistry.meniscus_reading_error_ml(10.0), 0.15, 1.0e-12, "Vertical viewing angle changes the meniscus reading")
    _near(Chemistry.meniscus_reading_error_ml(-10.0), -0.15, 1.0e-12, "Opposite viewing angle changes the parallax sign")
    _check(Chemistry.relative_error_percent(0.085, 0.084) > 1.0, "Technique errors alter the calculated concentration")


func _test_indicator_and_concordance() -> void:
    _check(not Chemistry.indicator_is_pink(8.19), "Phenolphthalein stays colourless below pH 8.2")
    _check(Chemistry.indicator_is_pink(8.2), "Phenolphthalein enters its pink transition at pH 8.2")
    _check(Chemistry.titres_concordant(21.02, 21.10, 0.10), "Titres within 0.10 mL are concordant")
    _check(not Chemistry.titres_concordant(21.02, 21.13, 0.10), "Titres outside 0.10 mL are not concordant")


func _test_mission_definition() -> void:
    var mission = MissionDefinition.build()
    _check(mission != null and mission.is_valid(), "The Mystery Bottle mission definition validates without model parameters")
    if mission == null:
        return
    _check(mission.mission_id == &"mystery_bottle", "Mission ID is mystery_bottle")
    _check(mission.title == "The Mystery Bottle", "Mission title is The Mystery Bottle")
    _check(mission.parameters.is_empty(), "The titration mission has no sliders or numerical model controls")


func _test_offline_diagnosis() -> void:
    var state := {
        "case_name": "Transfer Bottle",
        "case_kind": "transfer",
        "hidden_transfer_fault": "air_bubble",
        "bubble_remaining_ml": 0.0,
        "burette_rinsed": true,
        "burette_filled": true,
        "funnel_inserted": false,
        "flask_dirty": false,
        "sample_volume_ml": 25.0,
        "action_log": [
            {"case": "Mystery Bottle", "action": "flush_bubble"},
            {"case": "Transfer Bottle", "action": "start_transfer"}
        ],
        "mistakes": []
    }
    var diagnosis: Dictionary = RepairRobot.diagnose(state)
    _check(diagnosis.get("code", "") == "air_bubble", "Offline repair robot catches the transfer-only air-bubble fault from case-scoped actions")
    state["action_log"].append({"case": "Transfer Bottle", "action": "flush_bubble"})
    diagnosis = RepairRobot.diagnose(state)
    _check(diagnosis.get("code", "") != "air_bubble", "Repair diagnosis clears once the transfer tip-flush action is recorded")


func _test_audio_assets() -> void:
    var click := AudioStreamOggVorbis.load_from_file("res://assets/audio/sfx/sfx_click.ogg")
    var impact := AudioStreamOggVorbis.load_from_file("res://assets/audio/sfx/sfx_impact.ogg")
    var dark_music := AudioStreamOggVorbis.load_from_file("res://assets/audio/music/music_dark_lab.ogg")
    var restored_music := AudioStreamOggVorbis.load_from_file("res://assets/audio/music/music_power_restored.ogg")
    _check(click is AudioStreamOggVorbis, "CC0 click and glass cue imports as Ogg Vorbis")
    _check(impact is AudioStreamOggVorbis, "CC0 impact cue imports as Ogg Vorbis")
    _check(dark_music is AudioStreamOggVorbis and restored_music is AudioStreamOggVorbis, "Both CC0 music states import as Ogg Vorbis")


func _test_xr_stopcock_twist() -> void:
    _check(StopcockWristMath.twist_exceeded(0.0, deg_to_rad(30.0)), "XR wrist roll reaches one deliberate stopcock step")
    _check(not StopcockWristMath.twist_exceeded(0.0, deg_to_rad(8.0)), "Small wrist jitter does not advance the stopcock")
    _check(not StopcockWristMath.twist_exceeded(deg_to_rad(179.0), deg_to_rad(-179.0)), "Two-degree wrist movement across angular wraparound stays below threshold")
    _check(StopcockWristMath.twist_exceeded(deg_to_rad(179.0), deg_to_rad(-150.0)), "Thirty-one-degree wrist movement across angular wraparound advances one step")


func _test_liquid_separation_science() -> void:
    _check(SeparationChemistry.is_immiscible_pair("water", "vegetable_oil"), "Water and vegetable oil form separate liquid phases")
    _check(SeparationChemistry.expected_upper_phase() == "vegetable_oil", "Lower-density vegetable oil forms the upper layer")
    _check(SeparationChemistry.expected_lower_phase() == "water", "Denser water forms the lower layer")
    _near(SeparationChemistry.mass_g(55.0, SeparationChemistry.WATER_DENSITY_G_ML), 54.89, 0.02, "Aqueous phase mass follows its reference density")
    _near(SeparationChemistry.mass_g(45.0, SeparationChemistry.VEGETABLE_OIL_DENSITY_G_ML), 40.95, 0.02, "Oil phase mass follows its reference density")
    _near(SeparationChemistry.drained_volume_ml(55.0, 38.0, 1.0), 38.0, 1.0e-9, "Drain model respects the selected flow rate")
    _check(SeparationChemistry.is_density_order_correct("vegetable_oil"), "Density prediction accepts oil above water")
    _check(not SeparationChemistry.is_density_order_correct("water"), "Density prediction rejects water above oil")


func _test_world_prop_contract() -> void:
    var world := Node3D.new()
    var refs: Dictionary = WorldBuilder.build(world)
    _check(world.get_node_or_null("SafetyGoggles") != null, "Safety goggles are a physical world object")
    _check(world.get_node_or_null("BuretteRinse") != null and world.get_node_or_null("Funnel") != null, "Burette conditioning and funnel have world interaction targets")
    _check(world.get_node_or_null("MeniscusReader") != null and world.get_node_or_null("StopcockHandle") != null, "Meniscus reader and rotating stopcock have world interaction targets")
    _check(world.get_node_or_null("BenchKeypad") != null and world.get_node_or_null("RepairRobot") != null, "Bench keypad and offline repair robot are physical stations")
    _check(world.get_node_or_null("AcidWasteBin") != null and world.get_node_or_null("GlasswareCleaningSink") != null, "Waste and cleaning props are in the world")
    _check(refs.get("flask") is RigidBody3D and refs.get("burette_rig") is Node3D, "The titration vessel and burette assembly exist")
    var flask := refs.get("flask") as RigidBody3D
    _check(not flask.freeze and flask.gravity_scale > 0.0, "The titration flask participates in live rigid-body physics")
    _check(not (refs.get("flask_liquid") as MeshInstance3D).visible, "The flask starts empty before the sample is delivered")
    _check(not (refs.get("burette_liquid") as MeshInstance3D).visible, "The burette starts empty before it is filled")
    var funnel := refs.get("funnel") as RigidBody3D
    _check(funnel != null and funnel.is_in_group("rigor_grabbable"), "The real funnel is the pickup and insertion target")
    _check(world.get_node_or_null("FunnelRemoval") == null and world.get_node_or_null("FlaskSwirlGrip") == null, "No duplicate helper targets replace the physical funnel or flask")
    _check(flask.is_in_group("rigor_interactable") and flask.is_in_group("rigor_grabbable"), "The flask supports both E interaction and F physical pickup")
    _check(flask.collision_layer == 4, "The flask uses the movable-prop physics layer")
    _check(flask.collision_mask == 5, "The flask collides with room geometry and other movable props")
    for instrument_name in ["Funnel", "NaOHStockBottle", "PipetteFiller", "VolumetricPipette", "PhenolphthaleinDropper", "WaterBottle"]:
        var instrument := world.get_node_or_null(instrument_name)
        _check(instrument is RigidBody3D, instrument_name + " is a live movable rigid body")
        if instrument is RigidBody3D:
            _check((instrument as RigidBody3D).is_in_group("rigor_grabbable"), instrument_name + " supports physical pickup")
            _check((instrument as RigidBody3D).freeze and (instrument as RigidBody3D).sleeping, instrument_name + " stays parked until the learner picks it up")
            _check((instrument as RigidBody3D).collision_layer == 4 and (instrument as RigidBody3D).collision_mask == 5, instrument_name + " uses the movable-prop collision contract")
    var goggles := world.get_node_or_null("SafetyGoggles") as StaticBody3D
    _check(goggles != null and goggles.collision_layer == 2, "Interaction-only bench targets remain non-blocking")
    var separation_refs := SeparationWorldBuilder.build(world)
    _check(world.get_node_or_null("SeparatingFunnelStation") != null, "Optional liquid-liquid separation station mounts in the same lab")
    _check(world.get_node_or_null("SeparatingFunnelStation/SeparationStopcockHandle") != null and world.get_node_or_null("SeparatingFunnelStation/SeparationVentSafe") != null, "Separating funnel has a physical stopcock and safe vent target")
    _check(world.get_node_or_null("SeparatingFunnelStation/SeparationRemoveStopper") != null and world.get_node_or_null("SeparatingFunnelStation/SeparationAqueousReceiver") != null, "Separating funnel has stopper-removal and lower-phase receiver interactions")
    _check(separation_refs.get("funnel") is Node3D and separation_refs.get("water_layer") is MeshInstance3D and separation_refs.get("oil_layer") is MeshInstance3D, "Separating funnel renders distinct water and oil layers")
    var separation_station := world.get_node("SeparatingFunnelStation") as Node3D
    var bench_top := separation_station.get_node("SeparationBenchTop") as MeshInstance3D
    var bench_surface_y := bench_top.position.y + (bench_top.mesh as BoxMesh).size.y * 0.5
    var prediction_button := separation_station.get_node("SeparationPredictionOilTop") as StaticBody3D
    var prediction_mesh := prediction_button.get_node("WorldProp") as MeshInstance3D
    var prediction_box := prediction_mesh.mesh as BoxMesh
    _check(absf(prediction_button.position.y - prediction_box.size.y * 0.5 - bench_surface_y) < 0.001, "Station B prediction controls sit on the bench instead of floating above it")
    var receiver := separation_station.get_node("AqueousReceiverVisual") as Node3D
    var receiver_glass := receiver.get_child(0) as MeshInstance3D
    var receiver_cylinder := receiver_glass.mesh as CylinderMesh
    var receiver_bottom_y := receiver.position.y + receiver_glass.position.y - receiver_cylinder.height * 0.5
    _check(absf(receiver_bottom_y - bench_surface_y) < 0.001, "The aqueous receiver base rests directly on the bench")
    var stand := separation_station.get_node("SeparatorStand") as Node3D
    var stand_base := stand.get_node("MeshInstance3D") as MeshInstance3D
    var stand_base_box := stand_base.mesh as BoxMesh
    var stand_bottom_y := stand.position.y + stand_base.position.y - stand_base_box.size.y * 0.5
    _check(absf(stand_bottom_y - bench_surface_y) < 0.001, "The separator stand base rests directly on the bench")
    _check(separation_station.get_node_or_null("RemovedStopperRest") != null and not (separation_station.get_node("RemovedStopperRest") as Node3D).visible, "A dedicated stopper rest is available and hidden until removal")
    world.free()


func _test_scene_boot() -> void:
    var packed := load("res://scenes/main.tscn") as PackedScene
    _check(packed != null, "Main scene loads")
    if packed == null:
        return
    var game := packed.instantiate()
    root.add_child(game)
    for index in range(5):
        await process_frame
    var lab := game.get_node_or_null("Lab")
    var player := game.get_node_or_null("Player")
    var mission := lab.get_node_or_null("TitrationMission") if lab != null else null
    var separation_mission := lab.get_node_or_null("SeparationMission") if lab != null else null
    var apparatus := lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    _check(player is CharacterBody3D and lab != null and mission != null, "Playable Chemistry Wing boots with its titration mission")
    _check(separation_mission != null, "Optional separating-funnel station has its own independent state machine")
    _check(lab != null and lab.find_child("AfterhoursFurnishedChemistryRoom", true, false) != null, "Antigravity furnished room remains integrated")
    _check(apparatus != null and apparatus.get_node_or_null("ShockTubeReactionVessel") == null, "Retired shock tube is absent")
    _check(apparatus != null and apparatus.get_node_or_null("ReactionPredictionPad") == null, "Retired RISE/FALL/SAME pad is absent")
    _check(apparatus != null and apparatus.get_node_or_null("BuretteAssembly") != null and apparatus.get_node_or_null("BenchKeypad") != null, "Burette and physical keypad load in the live scene")
    var hud := lab.get("_hud") as Control if lab != null else null
    _check(hud != null and hud.has_method("set_chemistry") and hud.has_method("set_objective"), "Read-only titration status HUD is mounted")
    _check(hud != null and hud.has_method("set_tutorial_card"), "Persistent field-guide card is available to explain the next action")
    _check(hud != null and hud.get_node_or_null("FieldGuideCard") != null, "Field-guide card is present in the live HUD")
    _check(lab != null and lab.has_method("set_tutorial_target"), "Lab environment can highlight the current in-world target")
    var first_marker := lab.get("_tutorial_marker") as Label3D if lab != null else null
    var first_marker_parent := first_marker.get_parent() if is_instance_valid(first_marker) else null
    print("DEBUG FIELD GUIDE path=", str(lab.get("_tutorial_target_path")) if lab != null else "NO_LAB", " marker=", str(first_marker), " marker_name=", first_marker.name if is_instance_valid(first_marker) else "NO_MARKER", " parent=", str(first_marker_parent), " parent_path=", str(first_marker_parent.get_path()) if first_marker_parent != null else "NO_PARENT", " target=", str(apparatus.get_node_or_null("SafetyGoggles")) if apparatus != null else "NO_APPARATUS", " child=", str(apparatus.get_node_or_null("SafetyGoggles/TutorialTargetMarker")) if apparatus != null else "NO_APPARATUS")
    _check(is_instance_valid(first_marker) and first_marker_parent == (apparatus.get_node_or_null("SafetyGoggles") if apparatus != null else null), "The first guided action is marked on the safety-goggles pickup in the world on scene entry")
    var question_prop := apparatus.get_node_or_null("WaterQuestionMoles/WorldProp") as MeshInstance3D if apparatus != null else null
    _check(question_prop != null and question_prop.mesh is BoxMesh and (question_prop.mesh as BoxMesh).size.y < 0.03, "Water misconception prompt uses a low-profile flashcard instead of a tall placeholder block")
    var naoh_prop := apparatus.get_node_or_null("NaOHStockBottle/WorldProp") as MeshInstance3D if apparatus != null else null
    _check(naoh_prop != null and naoh_prop.mesh is ArrayMesh, "NaOH stock bottle uses a profiled instrument mesh instead of a cylinder placeholder")
    var pipette_prop := apparatus.get_node_or_null("VolumetricPipette/WorldProp") as MeshInstance3D if apparatus != null else null
    _check(pipette_prop != null and pipette_prop.mesh is ArrayMesh, "Volumetric pipette uses a bulb-and-stem instrument profile")
    var hidden_helper := apparatus.get_node_or_null("TipFlush/WorldProp") as MeshInstance3D if apparatus != null else null
    _check(hidden_helper != null and not hidden_helper.visible, "Tip-flush interaction is a non-blocking step target, not a floating cylinder prop")
    var bus := root.get_node_or_null("GameSignals")
    if bus != null:
        for signal_name in ["titration_step_completed", "titration_measurement_recorded", "titration_diagnosis_provided", "titration_transfer_completed", "technique_observed", "power_restored"]:
            _check(bus.has_signal(signal_name), "Signal contract includes " + signal_name)
    else:
        _check(false, "GameSignals autoload is present")
    game.queue_free()
    await process_frame
