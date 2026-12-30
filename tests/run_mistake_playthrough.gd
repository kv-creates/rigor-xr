extends SceneTree

## Each scenario starts from a clean mission state and must produce its named
## technique mistake through the same world-object interaction API used in play.

const MAIN_SCENE := "res://scenes/main.tscn"

var _failures := 0
var _mission: Node
var _apparatus: Node


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    var packed := load(MAIN_SCENE) as PackedScene
    _check(packed != null, "Main scene resource loads")
    if packed == null:
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(6):
        await process_frame
    var lab := game.get_node_or_null("Lab")
    _mission = lab.get_node_or_null("TitrationMission") if lab != null else null
    _apparatus = lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    _check(_mission != null and _apparatus != null, "Live mission and interactable apparatus are mounted")
    if _mission == null or _apparatus == null:
        quit(1)
        return

    _reset()
    await _use_funnel()
    await _use_funnel()
    _expect("funnel_sequence")

    _reset()
    var reset_funnel := _apparatus.get_node("Funnel") as RigidBody3D
    _check(str(reset_funnel.get_meta("rigor_station_action", "")) == "insert_funnel", "Retry restores the physical funnel's place action")
    _check(reset_funnel.position.distance_to(Vector3(-0.86, 0.98, 0.12)) < 0.001, "Retry restores the funnel to its bench position")
    _use("WaterQuestionVolume")
    _expect("water_misconception")

    _reset()
    _use("BuretteRinse")
    _use("NaOHStockBottle")
    _expect("funnel_missing")

    _reset()
    await _use_funnel()
    _use("NaOHStockBottle")
    _expect("burette_water")

    _reset()
    _use("TipFlush")
    _expect("flush_before_fill")

    _reset()
    _use("MeniscusReader")
    _expect("meniscus_before_fill")

    _reset()
    await _prepare_burette()
    _use("MeniscusReader")
    _use("MeniscusReader")
    _expect("end_reading_no_sample")

    _reset()
    await _prepare_sample(false, true)
    _mission.call("_deliver_titrant", 21.05)
    _use("MeniscusReader")
    _expect("indicator_missing")

    _reset()
    await _prepare_sample(true, true)
    _mission.call("_deliver_titrant", 20.0)
    _use("MeniscusReader")
    _expect("early_endpoint")

    _reset()
    await _prepare_sample(true, true)
    _mission.call("_deliver_titrant", 22.0)
    _use("MeniscusReader")
    _expect("overshoot")

    _reset()
    _use("VolumetricPipette")
    _expect("ppe_missing")

    _reset()
    _wear_ppe()
    _use("VolumetricPipette")
    _expect("pipette_volume")

    _reset()
    await _prepare_burette()
    _wear_ppe()
    _use("MeniscusReader")
    _use("PipetteFiller")
    _use("VolumetricPipette")
    _use("PhenolphthaleinDropper")
    _mission.call("_deliver_titrant", 21.05)
    _use("MeniscusReader")
    _use("PrepareNextTrial")
    _use("PipetteFiller")
    _use("VolumetricPipette")
    _expect("dirty_flask")

    _reset()
    _use("StopcockHandle")
    _expect("stopcock_empty")

    _reset()
    _wear_ppe()
    _use("BuretteRinse")
    await _use_funnel()
    _use("NaOHStockBottle")
    _use("TipFlush")
    _use("MeniscusReader")
    _use("PipetteFiller")
    _use("VolumetricPipette")
    _use("PhenolphthaleinDropper")
    _use("StopcockHandle")
    _expect("funnel_left")

    _reset()
    _use("PrepareNextTrial")
    _expect("repeat_before_titre")

    _reset()
    var waste_state: Dictionary = _mission.call("get_state_snapshot")
    waste_state["transfer_completed"] = true
    _mission.set("_state", waste_state)
    _use("GlasswareCleaningSink")
    _expect("waste_unsorted")

    if _failures > 0:
        push_error("Mistake playthrough failed with " + str(_failures) + " assertion(s).")
        quit(1)
    else:
        print("RIGOR XR ALL MISSION-MISTAKE PLAYTHROUGHS: PASS (17/17)")
        quit(0)


func _prepare_burette() -> void:
    _use("BuretteRinse")
    await _use_funnel()
    _use("NaOHStockBottle")
    await _use_funnel()
    _use("TipFlush")


func _prepare_sample(with_indicator: bool, with_filler: bool) -> void:
    await _prepare_burette()
    _wear_ppe()
    _use("MeniscusReader")
    if with_filler:
        _use("PipetteFiller")
    _use("VolumetricPipette")
    if with_indicator:
        _use("PhenolphthaleinDropper")


func _wear_ppe() -> void:
    _use("SafetyGoggles")
    _use("LabGloves")


func _reset() -> void:
    _mission.call("_reset_all_state")


func _use_funnel() -> void:
    _use("Funnel")
    # The insert/remove animation takes 0.42 s. Wait for the action target
    # to finish moving before trying the next funnel action in this test.
    await create_timer(0.45).timeout


func _use(node_name: String) -> void:
    var target := _apparatus.get_node_or_null(node_name)
    _check(target != null, "World object exists: " + node_name)
    if target != null:
        _mission.call("interact_with", target)


func _expect(code: String) -> void:
    var state: Dictionary = _mission.call("get_state_snapshot")
    var found := false
    for entry in state.get("mistakes", []):
        if entry is Dictionary and str(entry.get("code", "")) == code:
            found = true
            break
    _check(found, "Mistake is detected and recorded: " + code)


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)
