extends SceneTree

## Negative scenarios use the same physical interaction targets as the live bench.
## The success route waits for the simulated phase-settling and drainage intervals.

const MAIN_SCENE := "res://scenes/main.tscn"

var _failures := 0
var _mission: Node
var _apparatus: Node


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    var packed := load(MAIN_SCENE) as PackedScene
    _check(packed != null, "Main scene loads for Station B playthrough")
    if packed == null:
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(6):
        await process_frame
    var lab := game.get_node_or_null("Lab")
    _mission = lab.get_node_or_null("SeparationMission") if lab != null else null
    _apparatus = lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    _check(_mission != null and _apparatus != null, "Independent separation mission and station props are mounted")
    var hud := lab.get("_hud") as Control if lab != null else null
    var guide_step := hud.get("_tutorial_step") as Label if hud != null else null
    _check(guide_step != null, "Station B Field Guide exposes its current numbered step")
    if _mission == null or _apparatus == null:
        quit(1)
        return

    _reset()
    _use("SeparationPredictionWaterTop")
    _expect("density_order_wrong")

    _reset()
    _use("SeparationFunnelGrip")
    _expect("invert_unstoppered")

    _reset()
    _use("SeparationVentSafe")
    _expect("vent_before_inversion")

    _reset()
    _use("SeparationStopper")
    _use("SeparationPredictionOilTop")
    _use("SeparationFunnelGrip")
    _use("SeparationVentUnsafe")
    _expect("unsafe_vent_direction")

    _reset()
    _use("SeparationStopper")
    _use("SeparationPredictionOilTop")
    _use("SeparationFunnelGrip")
    _use("SeparationFunnelGrip")
    _expect("return_before_vent")

    _reset()
    _use("SeparationStopper")
    _use("SeparationSettle")
    _expect("settle_before_vent")

    _reset()
    _use("SeparationStopper")
    _use("SeparationPredictionOilTop")
    _use("SeparationFunnelGrip")
    _use("SeparationRemoveStopper")
    _expect("remove_stopper_inverted")

    _reset()
    await _prepare_upright_vented()
    _use("SeparationRemoveStopper")
    _expect("remove_stopper_before_settled")

    _reset()
    _use("SeparationAqueousReceiver")
    _expect("receiver_not_ready")

    _reset()
    await _prepare_upright_vented()
    _use("SeparationStopcockHandle")
    _expect("drain_before_settling")

    _reset()
    await _prepare_settled(false, false)
    _use("SeparationStopcockHandle")
    _expect("drain_with_stopper")

    _reset()
    await _prepare_settled(true, false)
    _use("SeparationStopcockHandle")
    _expect("receiver_missing")

    _reset()
    await _prepare_ready_to_drain()
    _use("SeparationStopcockHandle")
    _use("SeparationStopcockHandle")
    _expect("drain_closed_early")

    _reset()
    await _prepare_ready_to_drain()
    _use("SeparationStopcockHandle")
    _use("SeparationFunnelGrip")
    _expect("invert_with_valve_open")

    _reset()
    await _prepare_ready_to_drain()
    _use("SeparationStopcockHandle")
    await create_timer(2.2).timeout
    _expect("interface_overrun")
    _check(str(lab.get("_tutorial_target_path")) == "SeparatingFunnelStation/SeparationRestart", "Guide directs player to SeparationRestart after interface overrun")
    _use("SeparationTransferOil")
    _expect("upper_phase_contaminated")
    _use("SeparationRestart")
    var recovery: Dictionary = _mission.call("get_state_snapshot")
    _check(not bool(recovery.get("interface_overrun")) and not bool(recovery.get("aqueous_receiver_contaminated")), "Restart cleanly recovers from interface overrun")

    _reset()
    _use("SeparationTransferOil")
    _expect("upper_before_lower")

    _reset()
    _mission.call("activate_tutorial")
    _check(guide_step != null and guide_step.text.contains("STEP 01"), "Station B begins at Field Guide step 1")
    var initial: Dictionary = _mission.call("get_state_snapshot")
    _check(is_equal_approx(float(initial.get("water_mass_g", 0.0)), 54.89), "Station state records the denser aqueous sample mass")
    _use("SeparationPredictionOilTop")
    _use("SeparationStopper")
    _use("SeparationFunnelGrip")
    _use("SeparationVentSafe")
    _use("SeparationFunnelGrip")
    _use("SeparationSettle")
    await create_timer(1.7).timeout
    var state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(state.get("settled")), "Water and oil settle into a visible two-layer system")
    _check(guide_step != null and guide_step.text.contains("STEP 07"), "Step 7 is specifically the stopper-removal action")
    _use("SeparationRemoveStopper")
    _check(guide_step != null and guide_step.text.contains("STEP 08"), "Step 8 is the separate receiver-positioning action")
    var parked_stopper := _apparatus.get_node_or_null("SeparatingFunnelStation/RemovedStopperRest") as Node3D
    _check(is_instance_valid(parked_stopper) and parked_stopper.visible, "Removed stopper remains visibly parked beside the apparatus")
    _use("SeparationAqueousReceiver")
    _check(guide_step != null and guide_step.text.contains("STEP 09"), "Step 9 is the lower-phase drainage action")
    _use("SeparationStopcockHandle")
    await create_timer(1.55).timeout
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("interface_at_tap")) and not bool(state.get("interface_overrun")), "The aqueous/oil interface reaches the tap without overrunning")
    _use("SeparationStopcockHandle")
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("aqueous_collected")), "Lower aqueous phase is collected and the stopcock is closed")
    _check(guide_step != null and guide_step.text.contains("STEP 10"), "Step 10 is the upper-oil transfer action")
    _use("SeparationTransferOil")
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("oil_transferred")) and bool(state.get("completed")), "Upper oil phase is transferred to its separate receiver")
    _check((state.get("mistakes", []) as Array).is_empty(), "Correct separation route finishes without technique mistakes")

    if _failures > 0:
        push_error("Station B separation playthrough failed: " + str(_failures) + " assertion(s).")
        quit(1)
    else:
        print("RIGOR XR SEPARATING-FUNNEL PLAYTHROUGH: PASS (17 negative cases + correct separation)")
        quit(0)


func _prepare_upright_vented() -> void:
    _use("SeparationStopper")
    _use("SeparationPredictionOilTop")
    _use("SeparationFunnelGrip")
    _use("SeparationVentSafe")
    _use("SeparationFunnelGrip")


func _prepare_settled(remove_stopper: bool, with_receiver: bool) -> void:
    await _prepare_upright_vented()
    _use("SeparationSettle")
    await create_timer(1.7).timeout
    if remove_stopper:
        _use("SeparationRemoveStopper")
    if with_receiver:
        _use("SeparationAqueousReceiver")


func _prepare_ready_to_drain() -> void:
    await _prepare_settled(true, true)


func _reset() -> void:
    _mission.call("_reset_state")


func _use(node_path: String) -> void:
    var target := _apparatus.get_node_or_null("SeparatingFunnelStation/" + node_path)
    _check(target != null, "Station B world object exists: " + node_path)
    if target != null:
        _mission.call("interact_with", target)


func _expect(code: String) -> void:
    var state: Dictionary = _mission.call("get_state_snapshot")
    var found := false
    for entry in state.get("mistakes", []):
        if entry is Dictionary and str(entry.get("code", "")) == code:
            found = true
            break
    _check(found, "Station B records mistake: " + code)


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)
