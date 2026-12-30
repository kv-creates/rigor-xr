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
    var after_reset: Dictionary = _mission.call("get_state_snapshot")
    _check(not bool(after_reset.get("interface_overrun")) and not bool(after_reset.get("aqueous_receiver_contaminated")), "Restart cleanly recovers from Step 8 interface overrun")

    _reset()
    _use("SeparationTransferOil")
    _expect("upper_before_lower")

    _reset()
    var initial: Dictionary = _mission.call("get_state_snapshot")
    _check(is_equal_approx(float(initial.get("water_mass_g", 0.0)), 54.89), "Station state records the denser aqueous sample mass")
    _use("SeparationPredictionOilTop")
    _use("SeparationStopper")
    _use("SeparationFunnelGrip")
    var inv_state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(inv_state.get("inverted")) and not bool(inv_state.get("upright")), "Inversion completes cleanly")
    var grip_node := _apparatus.get_node_or_null("SeparatingFunnelStation/SeparationFunnelGrip") as Node
    _check(grip_node != null and str(grip_node.get_meta("rigor_prompt", "")).contains("RETURN"), "Funnel grip prompt updates to RETURN when inverted")
    _check(str(lab.get("_tutorial_target_path")) == "SeparatingFunnelStation/SeparationVentSafe", "Guide highlights SeparationVentSafe immediately after inversion")
    _check(_can_raycast_target(game, "SeparationVentSafe"), "SeparationVentSafe is directly reachable by raycast while inverted")
    _use("SeparationVentSafe")
    var vent_state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(vent_state.get("vented_safely")), "Venting succeeds while inverted")
    _check(str(lab.get("_tutorial_target_path")) == "SeparatingFunnelStation/SeparationFunnelGrip", "Guide highlights SeparationFunnelGrip after safe venting")
    _use("SeparationFunnelGrip")
    var up_state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(up_state.get("upright")) and not bool(up_state.get("inverted")), "Funnel returns upright after venting")
    _check(str(lab.get("_tutorial_target_path")) == "SeparatingFunnelStation/SeparationSettle", "Guide highlights SeparationSettle after returning upright (got='%s')" % str(lab.get("_tutorial_target_path")))
    _use("SeparationSettle")
    await create_timer(0.5).timeout
    var mid_state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(mid_state.get("settling")) and float(mid_state.get("settle_elapsed_s", 0.0)) > 0.1, "Settling progress advances in real time")
    await create_timer(1.3).timeout
    var state: Dictionary = _mission.call("get_state_snapshot")
    _check(bool(state.get("settled")), "Water and oil settle into a visible two-layer system")
    _check(str(lab.get("_tutorial_target_path")) == "SeparatingFunnelStation/SeparationRemoveStopper", "Guide automatically advances to SeparationRemoveStopper once settled (got='%s')" % str(lab.get("_tutorial_target_path")))
    _use("SeparationRemoveStopper")
    _use("SeparationAqueousReceiver")
    _use("SeparationStopcockHandle")
    await create_timer(1.55).timeout
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("interface_at_tap")) and not bool(state.get("interface_overrun")), "The aqueous/oil interface reaches the tap without overrunning")
    _use("SeparationStopcockHandle")
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("aqueous_collected")), "Lower aqueous phase is collected and the stopcock is closed")
    _use("SeparationTransferOil")
    state = _mission.call("get_state_snapshot")
    _check(bool(state.get("oil_transferred")) and bool(state.get("completed")), "Upper oil phase is transferred to its separate receiver")
    _check((state.get("mistakes", []) as Array).is_empty(), "Correct separation route finishes without technique mistakes")
    var title_lbl := _apparatus.get_node_or_null("SeparatingFunnelStation/SeparationStationTitle") as Node3D
    var density_lbl := _apparatus.get_node_or_null("SeparatingFunnelStation/SeparationDensityLabel") as Node3D
    _check(title_lbl != null and title_lbl.position.y >= 2.08, "Station B floating title sits cleanly above the apparatus (y=%.2f)" % (title_lbl.position.y if title_lbl != null else 0.0))
    _check(density_lbl != null and density_lbl.position.y >= 1.88 and density_lbl.position.y < title_lbl.position.y, "Station B density label sits grouped below title and above funnel")
    var stopcock_node := _apparatus.get_node_or_null("SeparatingFunnelStation/SeparationStopcockHandle") as Node3D
    var receiver_node := _apparatus.get_node_or_null("SeparatingFunnelStation/AqueousReceiverVisual") as Node3D
    _check(stopcock_node != null and receiver_node != null and stopcock_node.position.distance_to(receiver_node.position) > 0.16, "Stopcock handle is positioned clear of the aqueous receiver visual")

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


func _can_raycast_target(game: Node3D, node_name: String) -> bool:
    var target := _apparatus.get_node_or_null("SeparatingFunnelStation/" + node_name) as Node3D
    if target == null:
        return false
    var space := game.get_world_3d().direct_space_state
    var station := _apparatus.get_node_or_null("SeparatingFunnelStation") as Node3D
    var origin := station.to_global(Vector3(0.0, 1.56, 1.65)) if station != null else target.global_position + Vector3(0.0, 0.2, 1.4)
    var query := PhysicsRayQueryParameters3D.create(origin, target.global_position, 7)
    var hit := space.intersect_ray(query)
    return not hit.is_empty() and hit.get("collider") == target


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
