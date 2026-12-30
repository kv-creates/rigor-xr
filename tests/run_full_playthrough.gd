extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"

var _failures := 0
var _technique_steps := 0
var _measurements := 0
var _power_events := 0
var _diagnoses := 0
var _transfer_events := 0


func _initialize() -> void:
    call_deferred("_run_full_playthrough")


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)


func _run_full_playthrough() -> void:
    root.size = Vector2i(1440, 900)
    var packed := load(MAIN_SCENE) as PackedScene
    _check(packed != null, "main scene resource loads")
    if packed == null:
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(6):
        await process_frame

    var lab := game.get_node_or_null("Lab")
    var player := game.get_node_or_null("Player")
    var menu := game.get_node_or_null("ChemistrySystemMenu")
    var mission := lab.get_node_or_null("TitrationMission") if lab != null else null
    var apparatus := lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    var hud := lab.get("_hud") as Control if lab != null else null
    _check(player != null and lab != null and mission != null and apparatus != null and menu != null and hud != null, "player, titration mission, world objects, status HUD and pause menu are wired")
    if player == null or lab == null or mission == null or apparatus == null:
        quit(1)
        return

    var bus := root.get_node_or_null("GameSignals")
    _check(bus != null, "shared GameSignals autoload is active")
    if bus != null:
        bus.technique_observed.connect(func(_step: StringName, _quality: StringName, _evidence: Dictionary) -> void: _technique_steps += 1)
        bus.titration_measurement_recorded.connect(func(_trial: int, _titre: float, _error: float) -> void: _measurements += 1)
        bus.power_restored.connect(func(_evidence: Dictionary) -> void: _power_events += 1)
        bus.titration_diagnosis_provided.connect(func(_code: StringName, _message: String) -> void: _diagnoses += 1)
        bus.titration_transfer_completed.connect(func(passed: bool, _evidence: Dictionary) -> void:
            if passed:
                _transfer_events += 1
        )

    var state := mission.call("get_state_snapshot") as Dictionary
    _check(state.get("case_name", "") == "Mystery Bottle" and is_equal_approx(float(state.get("stock_naoh_mol_l", 0.0)), 0.100), "Mission starts with standard 0.100 mol/L NaOH and the Mystery Bottle")
    _check(player.has_method("begin_first_person"), "Desktop player provides first-person controls")

    # Safety, burette preparation and the initial meniscus reading are object interactions.
    _use(mission, apparatus, "SafetyGoggles")
    _use(mission, apparatus, "LabGloves")
    _use(mission, apparatus, "BuretteRinse")
    var funnel := apparatus.get_node("Funnel") as RigidBody3D
    _use(mission, apparatus, "Funnel")
    _use(mission, apparatus, "Funnel")
    _check(bool((mission.call("get_state_snapshot") as Dictionary).get("funnel_inserted")), "A repeated click cannot reverse the funnel while its seating animation is active")
    _check(str(funnel.get_meta("rigor_station_action", "")) == "remove_funnel", "The same physical funnel changes to its remove action when seated")
    await create_timer(0.52).timeout
    _check(absf(funnel.global_position.y - 2.32) < 0.10, "Funnel visibly seats in the burette before filling (y=%.3f)" % funnel.global_position.y)
    _use(mission, apparatus, "NaOHStockBottle")
    _check((apparatus.get_node("BuretteAssembly/BuretteLiquid") as MeshInstance3D).visible, "Filling visibly creates a NaOH column in the burette")
    _use(mission, apparatus, "Funnel")
    await create_timer(0.52).timeout
    _check(str(funnel.get_meta("rigor_station_action", "")) == "insert_funnel", "The same physical funnel changes back to its place action after removal")
    _check(absf(funnel.global_position.y - 0.98) < 0.10, "Removed funnel returns to the bench (y=%.3f)" % funnel.global_position.y)
    _check(funnel.freeze and funnel.sleeping, "Removed funnel remains parked instead of re-entering physics and sliding or bouncing away")
    _check(funnel.linear_velocity.length() < 0.05 and funnel.angular_velocity.length() < 0.05, "Parked funnel has no residual linear or angular motion")
    _use(mission, apparatus, "TipFlush")
    _use(mission, apparatus, "MeniscusReader")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(bool(state.get("goggles")) and bool(state.get("gloves")), "Goggles and gloves are worn")
    _check(bool(state.get("burette_rinsed")) and bool(state.get("burette_filled")) and not bool(state.get("funnel_inserted")), "Burette is conditioned, filled and funnel removed")
    _check(float(state.get("bubble_remaining_ml", 1.0)) == 0.0, "Burette tip air bubble is flushed before the reading")
    _check(bool(state.get("start_reading_taken")), "Initial meniscus reading is recorded")

    # First 25.0 mL aliquot, indicator, dilution concept and endpoint.
    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _check((apparatus.get_node("TitrationFlask/FlaskLiquid") as MeshInstance3D).visible, "Delivering the aliquot visibly fills the physical flask")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "WaterBottle")
    _use(mission, apparatus, "WaterQuestionMoles")
    _use(mission, apparatus, "TitrationFlask")
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 21.05)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(float(state.get("sample_volume_ml", 0.0)) == 25.0, "Pipette filler delivers the calibrated 25.0 mL aliquot")
    _check(bool(state.get("indicator_pink")) and float(state.get("pH", 0.0)) >= 8.2, "pH is calculated from actual flask moles and volume; indicator is pink above pH 8.2")
    _near(float((state.get("case_titres_ml", []) as Array)[0]), 21.05, 0.08, "First observed titre includes only the measured burette delivery")
    _check(bool(state.get("water_question_correct")), "Player correctly explains that added water changes concentration but not HCl moles")
    _check(float(state.get("last_overshoot_ml", 1.0)) <= 0.10, "Dropwise endpoint stays within the simulated overshoot allowance")

    # A second concordant titre, with the flask rinsed before the next aliquot.
    _use(mission, apparatus, "PrepareNextTrial")
    _use(mission, apparatus, "FlaskRinseTap")
    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "MeniscusReader")
    _use(mission, apparatus, "WaterBottle")
    _use(mission, apparatus, "WaterQuestionMoles")
    _use(mission, apparatus, "TitrationFlask")
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 21.05)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")
    state = mission.call("get_state_snapshot") as Dictionary
    _check((state.get("case_titres_ml", []) as Array).size() == 2, "Two titres are recorded")
    _check(bool(mission.call("has_concordant_titres")), "Two successive titres agree within 0.10 mL")
    _enter_keypad(mission, apparatus, "0.0800")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(not bool(state.get("main_result_ok")) and _action_seen(state, "keypad_rejected"), "Incorrect physical keypad answer is rejected and recorded")
    _use(mission, apparatus, "BenchKeypad/Key_Clear")
    _enter_keypad(mission, apparatus, "0.0842")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(bool(state.get("main_result_ok")), "Bench keypad accepts the calculated Mystery Bottle concentration")
    _check(float(state.get("final_error_percent", 100.0)) <= 0.75, "Accepted concentration meets the technique error limit")
    _check(bool(lab.get("_chemistry_powered")), "Correct result restores the laboratory power relay")
    _check(_power_events == 1, "Exactly one power-restored event is emitted")

    # New unknown: robot must use case-scoped action evidence to diagnose its seeded hidden bubble.
    _use(mission, apparatus, "TransferBottle")
    _use(mission, apparatus, "RepairRobot")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(state.get("diagnosis", {}).get("code", "") == "air_bubble", "Offline repair robot identifies the transfer case air-bubble fault")
    _check(_diagnoses == 1, "Repair diagnosis signal is emitted once")
    _use(mission, apparatus, "TipFlush")
    _use(mission, apparatus, "MeniscusReader")
    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "TitrationFlask")
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 22.95)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")

    _use(mission, apparatus, "PrepareNextTrial")
    _use(mission, apparatus, "FlaskRinseTap")
    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "MeniscusReader")
    _use(mission, apparatus, "TitrationFlask")
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 22.95)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(bool(mission.call("has_concordant_titres")), "Transfer test also requires two concordant titres")
    _enter_keypad(mission, apparatus, "0.0918")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(bool(state.get("transfer_completed")), "New unknown transfer result is accepted after the hidden fault is diagnosed and corrected")
    _check(_transfer_events == 1, "Transfer completion event is emitted")

    _use(mission, apparatus, "GlasswareCleaningSink")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(_mistake_seen(state, "waste_unsorted"), "Cleaning is blocked and recorded when the three waste streams are still unsorted")
    _use(mission, apparatus, "AcidWasteBin")
    _use(mission, apparatus, "BaseWasteBin")
    _use(mission, apparatus, "NeutralWasteBin")
    _use(mission, apparatus, "GlasswareCleaningSink")
    _use(mission, apparatus, "TeacherClipboard")
    state = mission.call("get_state_snapshot") as Dictionary
    _check(bool(state.get("acid_waste_sorted")) and bool(state.get("base_waste_sorted")) and bool(state.get("neutral_waste_sorted")), "Acid, base and neutralised waste are sorted separately")
    _check(bool(state.get("glassware_cleaned")), "All glassware is cleaned after waste sorting")
    _check(bool(state.get("report_exported")), "Teacher report exports from the physical clipboard")
    _check(_measurements == 4, "Two titres are recorded for each unknown")
    _check(_technique_steps >= 18, "Technique completion evidence is emitted for real mission steps")
    var report_path := "user://mystery_bottle_teacher_report.csv"
    _check(FileAccess.file_exists(report_path), "Teacher technique report exists locally")

    if _failures > 0:
        push_error("Full Mystery Bottle playthrough failed with " + str(_failures) + " assertion(s).")
        quit(1)
    else:
        print("FULL MYSTERY BOTTLE PLAYTHROUGH: PASS")
        print("TITRATION_PLAYTHROUGH_SUMMARY ", JSON.stringify(state))
        quit(0)


func _use(mission: Node, apparatus: Node, node_path: String) -> void:
    var target := apparatus.get_node_or_null(node_path)
    _check(target != null, "World object exists: " + node_path)
    if target != null:
        mission.call("interact_with", target)


func _enter_keypad(mission: Node, apparatus: Node, value: String) -> void:
    var keypad := apparatus.get_node_or_null("BenchKeypad")
    _check(keypad != null, "Bench keypad exists for numeric answer")
    if keypad == null:
        return
    for character in value:
        var key_name := "Key_decimal" if character == "." else "Key_" + character
        var key := keypad.get_node_or_null(key_name)
        _check(key != null, "Physical keypad key exists: " + character)
        if key != null:
            mission.call("interact_with", key)
    var enter := keypad.get_node_or_null("Key_ENTER")
    _check(enter != null, "Physical keypad ENTER key exists")
    if enter != null:
        mission.call("interact_with", enter)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
    _check(absf(actual - expected) <= tolerance, "%s | actual=%.5f expected=%.5f" % [message, actual, expected])


func _action_seen(state: Dictionary, action: String) -> bool:
    for entry in state.get("action_log", []):
        if entry is Dictionary and str(entry.get("action", "")) == action:
            return true
    return false


func _mistake_seen(state: Dictionary, code: String) -> bool:
    for entry in state.get("mistakes", []):
        if entry is Dictionary and str(entry.get("code", "")) == code:
            return true
    return false
