extends Node
class_name RigorSeparatingFunnelMission
## Optional Station B. Demonstrates immiscible phase ordering, safe venting,
## settling, controlled lower-phase drainage and upper-phase transfer.

const Chemistry = preload("res://scripts/lab/separation/separation_chemistry.gd")
const WorldBuilder = preload("res://scripts/lab/separation/separation_world_builder.gd")

const SETTLE_DURATION_S := 1.5
const WATER_VOLUME_ML := 55.0
const OIL_VOLUME_ML := 45.0
const DRAIN_RATE_ML_S := 38.0
const INTERFACE_OVERRUN_GRACE_S := 0.65
const INTERFACE_EPSILON_ML := 0.02

var _hud: Control
var _refs: Dictionary = {}
var _state: Dictionary = {}
var _settle_elapsed_s := 0.0
var _settle_hud_timer_s := 0.0
var _interface_elapsed_s := 0.0
var _lab: Node3D
var _tutorial_active := false


func configure(parent: Node3D, hud: Control, lab: Node3D = null) -> void:
    _hud = hud
    _lab = lab
    _refs = WorldBuilder.build(parent)
    _reset_state()


func _process(delta: float) -> void:
    if bool(_state.get("settling", false)) and not bool(_state.get("settled", false)):
        _settle_elapsed_s += delta
        _settle_hud_timer_s += delta
        _state["settle_elapsed_s"] = _settle_elapsed_s
        if _settle_elapsed_s >= SETTLE_DURATION_S:
            _state["settling"] = false
            _state["settled"] = true
            _settle_hud_timer_s = 0.0
            _record("layers_settled", "The water/oil interface is clear after standing upright.")
            _notice("CLEAR INTERFACE  /  The denser aqueous phase is at the bottom.")
            _set_objective("Station B  /  Remove the stopper, place the receiver and drain the lower aqueous phase.")
        elif _settle_hud_timer_s >= 0.20:
            _settle_hud_timer_s = 0.0
            _sync_tutorial_guide()
    if bool(_state.get("stopcock_open", false)) and not bool(_state.get("aqueous_collected", false)):
        var remaining := float(_state.get("aqueous_remaining_ml", WATER_VOLUME_ML))
        if remaining > INTERFACE_EPSILON_ML:
            var drained := Chemistry.drained_volume_ml(remaining, DRAIN_RATE_ML_S, delta)
            remaining = maxf(0.0, remaining - drained)
            _state["aqueous_remaining_ml"] = remaining
            _state["aqueous_collected_ml"] = float(_state.get("aqueous_collected_ml", 0.0)) + drained
            _refresh_visuals()
            if remaining <= INTERFACE_EPSILON_ML:
                _state["interface_at_tap"] = true
                _interface_elapsed_s = 0.0
                _notice("INTERFACE AT THE TAP  /  Close the stopcock now.")
                _set_objective("Station B  /  Close the stopcock at the water/oil boundary. Do not let the upper oil phase enter the aqueous receiver.")
        elif bool(_state.get("interface_at_tap", false)):
            _interface_elapsed_s += delta
            _state["interface_elapsed_s"] = _interface_elapsed_s
            if _interface_elapsed_s > INTERFACE_OVERRUN_GRACE_S and not bool(_state.get("interface_overrun", false)):
                _state["interface_overrun"] = true
                _state["aqueous_receiver_contaminated"] = true
                _record_mistake("interface_overrun", "INTERFACE OVERRUN", "The stopcock stayed open after the aqueous/oil boundary reached the tap. Oil contaminated the lower-phase receiver.", "Close the stopcock as soon as the interface reaches the tap.")
                _notice("OIL IN THE AQUEOUS RECEIVER  /  Reset Station B and repeat the separation.")
                _set_objective("Station B  /  Interface overrun. Select RESET to repeat and close the stopcock promptly at the boundary.")


func _reset_state() -> void:
    _settle_elapsed_s = 0.0
    _interface_elapsed_s = 0.0
    _state = {
        "station": "liquid_liquid_separation",
        "prediction": "",
        "prediction_correct": false,
        "stopper_secured": false,
        "inverted": false,
        "vented_safely": false,
        "upright": true,
        "settling": false,
        "settle_elapsed_s": 0.0,
        "settled": false,
        "stopper_removed": false,
        "aqueous_receiver_positioned": false,
        "stopcock_open": false,
        "aqueous_remaining_ml": WATER_VOLUME_ML,
        "aqueous_collected_ml": 0.0,
        "interface_at_tap": false,
        "interface_elapsed_s": 0.0,
        "interface_overrun": false,
        "aqueous_receiver_contaminated": false,
        "aqueous_collected": false,
        "oil_transferred": false,
        "completed": false,
        "water_density_g_ml": Chemistry.WATER_DENSITY_G_ML,
        "oil_density_g_ml": Chemistry.VEGETABLE_OIL_DENSITY_G_ML,
        "water_mass_g": Chemistry.mass_g(WATER_VOLUME_ML, Chemistry.WATER_DENSITY_G_ML),
        "oil_mass_g": Chemistry.mass_g(OIL_VOLUME_ML, Chemistry.VEGETABLE_OIL_DENSITY_G_ML),
        "action_log": [],
        "mistakes": []
    }
    _refresh_visuals()


func interact_with(target: Object) -> void:
    if not (target is Node):
        return
    var action := str((target as Node).get_meta("rigor_station_action", ""))
    match action:
        "separation_predict_oil_top":
            _state["prediction"] = "vegetable_oil"
            _state["prediction_correct"] = Chemistry.is_density_order_correct("vegetable_oil")
            _record("predict_oil_top", "Predicted the lower-density vegetable oil will form the upper layer.")
            _notice("CORRECT  /  Oil is less dense than water, so it floats above the aqueous phase.")
        "separation_predict_water_top":
            _state["prediction"] = "water"
            _record_mistake("density_order_wrong", "LAYER ORDER", "The prediction placed denser water above the less-dense oil.", "Compare the densities: vegetable oil is about 0.910 g/mL; water is about 0.998 g/mL.")
        "separation_secure_stopper":
            _state["stopper_secured"] = true
            _record("secure_stopper", "Stopper seated before inversion.")
            _refresh_visuals()
            _notice("STOPPER SECURED  /  Keep the stopcock closed before inverting.")
        "separation_orient_funnel":
            _orient_funnel()
        "separation_vent_away":
            _vent_away_from_operator()
        "separation_vent_toward":
            _record_mistake("unsafe_vent_direction", "UNSAFE VENT DIRECTION", "The funnel was pointed toward the operator while venting.", "Point the funnel away from people, then open the tap briefly to release pressure.")
        "separation_settle_layers":
            _start_settling()
        "separation_remove_stopper":
            _remove_stopper()
        "separation_place_aqueous_receiver":
            if not bool(_state.get("settled", false)) or not bool(_state.get("stopper_removed", false)):
                _record_mistake("receiver_not_ready", "RECEIVER SEQUENCE", "The aqueous receiver was positioned before the funnel was upright, settled and unstoppered.", "Wait for a clear interface, then remove the stopper and position the receiver.")
            else:
                _state["aqueous_receiver_positioned"] = true
                _record("position_aqueous_receiver", "Clean labelled aqueous receiver placed under the stopcock.")
                _notice("RECEIVER READY  /  Lower aqueous phase can be collected.")
        "separation_rotate_stopcock":
            _rotate_stopcock()
        "separation_transfer_upper_layer":
            _transfer_upper_layer()
        "separation_restart":
            _reset_state()
            _record("restart_station", "Station B reset for another attempt.")
            _notice("STATION B RESET  /  Prepare the water/oil mixture again.")
        _:
            return
    _tutorial_active = true
    _sync_tutorial_guide()


func activate_tutorial() -> void:
    if is_instance_valid(_hud) and _hud.has_method("set_station_context"):
        _hud.call("set_station_context", "RIGOR  /  STATION B — LIQUID SEPARATION", "Separate 55 mL of water and 45 mL of vegetable oil by density. Follow the Station B Field Guide.", false)
    if not _tutorial_active:
        _tutorial_active = true
        if GameSignals:
            GameSignals.caption_requested.emit(&"station_b_intro", "Station B. Separate vegetable oil from water using their different densities and a separating funnel.", &"important")
    _sync_tutorial_guide()


func deactivate_tutorial() -> void:
    _tutorial_active = false


func _sync_tutorial_guide() -> void:
    if not _tutorial_active or not is_instance_valid(_hud):
        return
    var target := ""
    var title := ""
    var instruction := ""
    var tip := "Windows: E / click to use the highlighted control. OpenXR: point and press trigger."
    var step := 1
    var total := 10
    if bool(_state.get("completed", false)):
        title = "Station B complete"
        instruction = "Both liquid phases have been collected separately. Review the sequence and repeat to improve consistency."
        tip = "The educator can review the local action and mistake history."
        step = 10
    elif bool(_state.get("interface_overrun", false)) or bool(_state.get("aqueous_receiver_contaminated", false)):
        target = "SeparatingFunnelStation/SeparationRestart"
        title = "Reset after interface overrun"
        instruction = "Oil entered the aqueous receiver before the stopcock was closed. Select RESET to start a clean separation."
        tip = "Close the stopcock as soon as the water/oil boundary reaches the tap."
        step = 8
    elif bool(_state.get("interface_at_tap", false)) and bool(_state.get("stopcock_open", false)):
        target = "SeparatingFunnelStation/SeparationStopcockHandle"
        title = "Close at the phase boundary"
        instruction = "The water/oil interface has reached the tap. Close the stopcock now to keep oil out of the aqueous receiver."
        tip = "A brief delay contaminates the lower-phase collection."
        step = 9
    elif not bool(_state.get("prediction_correct", false)):
        target = "SeparatingFunnelStation/SeparationPredictionOilTop"
        title = "Predict the layer order"
        instruction = "Choose the card that places vegetable oil above water. Oil is less dense, so it forms the upper layer."
        tip = "Oil: 0.910 g/mL  ·  Water: 0.998 g/mL"
        step = 1
    elif not bool(_state.get("stopper_secured", false)):
        target = "SeparatingFunnelStation/SeparationStopper"
        title = "Secure the stopper"
        instruction = "Seat the stopper and confirm the stopcock is closed before lifting or inverting the separating funnel."
        step = 2
        target = "SeparatingFunnelStation/SeparationSettle"
        if bool(_state.get("settling", false)):
            var pct := clampi(int(round(_settle_elapsed_s / SETTLE_DURATION_S * 100.0)), 0, 100)
            title = "Settling phases (%d%%)" % pct
            instruction = "Keep the funnel upright and still until the water/oil boundary clears."
            tip = "Settling progress: %.1f / %.1f s" % [minf(_settle_elapsed_s, SETTLE_DURATION_S), SETTLE_DURATION_S]
        else:
            title = "Start the settling interval"
            instruction = "Press E on the highlighted SETTLE control. Keep the funnel upright and still for the 1.5-second interval while the blue water layer separates below the amber oil."
            tip = "Do not open the stopcock yet. Wait for the Field Guide to advance to Step 07."
        step = 6
        target = "SeparatingFunnelStation/SeparationFunnelGrip"
        title = "Invert the funnel"
        instruction = "Hold the stopper in place and invert the funnel. Keep the stopcock closed during the turn."
        step = 3
    elif bool(_state.get("inverted", false)) and not bool(_state.get("vented_safely", false)):
        target = "SeparatingFunnelStation/SeparationVentSafe"
        title = "Vent away from people"
        instruction = "Keep the funnel inverted and point its outlet away from everyone. Open the tap briefly to release trapped pressure."
        tip = "Never direct the outlet toward yourself or another person."
        step = 4
    elif not bool(_state.get("upright", true)):
        target = "SeparatingFunnelStation/SeparationFunnelGrip"
        title = "Return the funnel upright"
        instruction = "After venting, turn the funnel upright and place it securely in the stand."
        step = 5
    elif not bool(_state.get("settled", false)):
        target = "SeparatingFunnelStation/SeparationSettle"
        target = "SeparatingFunnelStation/SeparationSettle"
        if bool(_state.get("settling", false)):
            var pct := clampi(int(round(_settle_elapsed_s / SETTLE_DURATION_S * 100.0)), 0, 100)
            title = "Settling phases (%d%%)" % pct
            instruction = "Keep the funnel upright and still until the water/oil boundary clears."
            tip = "Settling progress: %.1f / %.1f s" % [minf(_settle_elapsed_s, SETTLE_DURATION_S), SETTLE_DURATION_S]
        else:
            title = "Start the settling interval"
            instruction = "Press E on the highlighted SETTLE control. Keep the funnel upright and still for the 1.5-second interval while the blue water layer separates below the amber oil."
            tip = "Do not open the stopcock yet. Wait for the Field Guide to advance to Step 07."
        step = 6
        step = 6
    elif not bool(_state.get("stopper_removed", false)):
        target = "SeparatingFunnelStation/SeparationRemoveStopper"
        title = "Remove the top stopper"
        instruction = "Press E on the highlighted REMOVE STOPPER control. The stopper is removed from the funnel and appears on the marked rest spot beside the stand."
        step = 7
    elif not bool(_state.get("aqueous_receiver_positioned", false)):
        target = "SeparatingFunnelStation/SeparationAqueousReceiver"
        title = "Confirm the aqueous receiver"
        instruction = "The blue AQUEOUS beaker is already shown beneath the tap. Press E on the highlighted receiver control to confirm it is ready before opening the valve."
        tip = "Do not use the amber OIL receiver for the lower water phase."
        step = 8
    elif not bool(_state.get("aqueous_collected", false)):
        target = "SeparatingFunnelStation/SeparationStopcockHandle"
        title = "Drain the lower water phase"
        instruction = "Press E on the highlighted TAP control to open it. Watch the blue/amber boundary move down the neck, then press E again as soon as it reaches the tap to close the valve."
        tip = "The interface can arrive quickly. Keep your view on the funnel and close the tap before amber oil enters the blue receiver."
        step = 9
    else:
        target = "SeparatingFunnelStation/SeparationTransferOil"
        title = "Transfer the upper oil layer"
        instruction = "With the tap closed, press E on the highlighted OIL TRANSFER control once. The remaining amber upper phase is moved to the separate OIL receiver; it does not drain through the tap."
        tip = "Check that the blue lower phase has already been collected before transferring the amber upper phase."
        step = 10
    var progress := 1.0 if bool(_state.get("completed", false)) else float(step - 1) / float(total)
    _hud.call("set_tutorial_card", title, instruction, tip, progress, "STATION B  /  STEP %02d" % step)
    if is_instance_valid(_lab) and _lab.has_method("set_tutorial_target"):
        _lab.call("set_tutorial_target", target)


func _orient_funnel() -> void:
    if not bool(_state.get("stopper_secured", false)):
        _record_mistake("invert_unstoppered", "STOPPER NOT SECURED", "The funnel was inverted before the stopper was secured.", "Seat the stopper before lifting and inverting the separating funnel.")
        return
    if not bool(_state.get("prediction_correct", false)):
        _record_mistake("density_order_wrong", "LAYER PREDICTION REQUIRED", "The relative phase density has not been identified correctly.", "Predict that the less-dense vegetable oil forms the upper layer.")
        return
    if bool(_state.get("stopcock_open", false)):
        _record_mistake("invert_with_valve_open", "STOPCOCK OPEN", "The funnel cannot be inverted safely with the stopcock open.", "Close the stopcock before turning the funnel.")
        return
    if bool(_state.get("upright", true)):
        _state["upright"] = false
        _state["inverted"] = true
        _record("invert_funnel", "Separating funnel inverted with stopper secured and stopcock closed.")
        _refresh_visuals()
        _notice("INVERTED  /  Keep a hand on the stopper and point the outlet away from people.")
    else:
        if not bool(_state.get("vented_safely", false)):
            _record_mistake("return_before_vent", "VENT BEFORE RETURNING", "The funnel was returned upright before trapped pressure was safely released.", "Keep the funnel inverted and vent away from people first.")
            return
        _state["upright"] = true
        _state["inverted"] = false
        _record("return_upright", "Funnel returned upright after safe venting.")
        _refresh_visuals()
        _notice("UPRIGHT  /  Select SETTLE to allow the water and oil layers to separate.")


func _vent_away_from_operator() -> void:
    if not bool(_state.get("inverted", false)):
        _record_mistake("vent_before_inversion", "VENTING SEQUENCE", "The tap was opened for venting before the funnel was inverted.", "Invert the stoppered funnel first, point it away from people, then vent briefly.")
        return
    _state["vented_safely"] = true
    _record("vent_away", "Pressure released with the funnel inverted and directed away from people.")
    _notice("SAFE VENT  /  Pressure released away from the operator. Return the funnel upright.")


func _start_settling() -> void:
    if not bool(_state.get("upright", false)) or not bool(_state.get("vented_safely", false)):
        _record_mistake("settle_before_vent", "SETTLING SEQUENCE", "The funnel was not safely vented and returned upright before settling.", "Vent while inverted, return upright and place the funnel in its stand.")
        return
    if bool(_state.get("settled", false)):
        _notice("The interface is already clear.")
        return
    _state["settling"] = true
    _settle_elapsed_s = 0.0
    _settle_hud_timer_s = 0.0
    _record("allow_to_settle", "The funnel was kept upright and stationary while the two phases separated.")
    _notice("SETTLING (0%%)  /  Wait for the boundary between the two layers to become clear.")


func _remove_stopper() -> void:
    if bool(_state.get("inverted", false)) or not bool(_state.get("upright", false)):
        _record_mistake("remove_stopper_inverted", "STOPPER REMOVAL", "The stopper was removed while the funnel was inverted.", "Return the funnel upright before removing the stopper.")
        return
    if not bool(_state.get("settled", false)):
        _record_mistake("remove_stopper_before_settled", "INTERFACE NOT SETTLED", "The stopper was removed before the two phases formed a clear boundary.", "Keep the funnel upright and wait for a clear interface.")
        return
    _state["stopper_removed"] = true
    _record("remove_stopper", "Stopper removed before draining to admit air and prevent glugging.")
    _refresh_visuals()
    _notice("STOPPER REMOVED  /  Place the labelled aqueous receiver under the tap.")


func _rotate_stopcock() -> void:
    if bool(_state.get("stopcock_open", false)):
        _state["stopcock_open"] = false
        var completed := bool(_state.get("interface_at_tap", false)) and not bool(_state.get("interface_overrun", false))
        if completed:
            _state["aqueous_collected"] = true
            _record("close_at_interface", "Stopcock closed as the water/oil boundary reached the tap.")
            _notice("LOWER PHASE COLLECTED  /  Keep the stopcock closed and transfer the upper oil layer from the top.")
            _refresh_visuals()
        elif float(_state.get("aqueous_remaining_ml", WATER_VOLUME_ML)) > INTERFACE_EPSILON_ML:
            _record_mistake("drain_closed_early", "LOWER PHASE INCOMPLETE", "The stopcock was closed before the interface reached the tap.", "Reopen and continue slowly; close when the boundary reaches the stopcock.")
        elif bool(_state.get("interface_overrun", false)) or bool(_state.get("aqueous_receiver_contaminated", false)):
            _record("close_stopcock", "Stopcock closed after interface overrun.")
            _notice("RECEIVER CONTAMINATED  /  Reset Station B and close the stopcock sooner at the boundary.")
        else:
            _record("close_stopcock", "Stopcock closed after draining.")
        _refresh_visuals()
        return

    if not bool(_state.get("settled", false)):
        _record_mistake("drain_before_settling", "INTERFACE NOT CLEAR", "The stopcock was opened before the phases had settled.", "Wait for a sharp water/oil boundary before draining.")
        return
    if not bool(_state.get("stopper_removed", false)):
        _record_mistake("drain_with_stopper", "STOPPER STILL IN PLACE", "The stopcock was opened while the stopper remained seated, preventing smooth drainage.", "Remove the stopper before opening the stopcock.")
        return
    if not bool(_state.get("aqueous_receiver_positioned", false)):
        _record_mistake("receiver_missing", "RECEIVER MISSING", "The lower phase was released before a clean receiver was positioned.", "Place the labelled aqueous receiver under the tap.")
        return
    if bool(_state.get("aqueous_collected", false)):
        _notice("The lower aqueous phase is already collected.")
        return
    _state["stopcock_open"] = true
    _interface_elapsed_s = 0.0
    _record("open_stopcock", "Stopcock opened for controlled drainage of the denser lower aqueous phase.")
    _refresh_visuals()
    _notice("DRAINING  /  Watch for the boundary to reach the tap; close immediately at the interface.")


func _transfer_upper_layer() -> void:
    if bool(_state.get("interface_overrun", false)) or bool(_state.get("aqueous_receiver_contaminated", false)):
        _record_mistake("upper_phase_contaminated", "LOWER RECEIVER CONTAMINATED", "Oil entered the aqueous receiver when the stopcock remained open at the interface.", "Reset the station and close the stopcock as soon as the boundary reaches the tap.")
        return
    if not bool(_state.get("aqueous_collected", false)):
        _record_mistake("upper_before_lower", "PHASE ORDER", "The upper oil phase was transferred before the lower aqueous phase was separated.", "Drain and collect the denser lower aqueous layer first.")
        return
    if bool(_state.get("stopcock_open", false)) or bool(_state.get("aqueous_receiver_contaminated", false)):
        _record_mistake("upper_phase_contaminated", "LOWER RECEIVER CONTAMINATED", "The stopcock remained open or the aqueous receiver was contaminated at the interface.", "Close the stopcock cleanly at the interface before pouring the upper phase from the top.")
        return
    _state["oil_transferred"] = true
    _state["completed"] = true
    _record("transfer_upper_layer", "Upper vegetable-oil layer poured from the top into its separate receiver.")
    _notice("STATION B COMPLETE  /  Both liquid phases collected separately.")
    _set_objective("Station B complete  /  The water/oil phases have been separated without cross-contamination.")
    _refresh_visuals()


func get_state_snapshot() -> Dictionary:
    return _state.duplicate(true)


func _record(action: String, detail: String) -> void:
    (_state["action_log"] as Array).append({
        "action": action,
        "detail": detail,
        "elapsed_s": Time.get_ticks_msec() / 1000.0
    })


func _record_mistake(code: String, title: String, message: String, correction: String) -> void:
    var mistakes: Array = _state.get("mistakes", [])
    for existing in mistakes:
        if existing is Dictionary and str(existing.get("code", "")) == code:
            return
    mistakes.append({"code": code, "title": title, "message": message, "correction": correction})
    _state["mistakes"] = mistakes
    _record("mistake_" + code, title + "  /  " + message)
    _notice(title + "  /  " + correction)


func _refresh_visuals() -> void:
    var stopper := _refs.get("stopper_visual") as MeshInstance3D
    var water := _refs.get("water_layer") as MeshInstance3D
    var oil := _refs.get("oil_layer") as MeshInstance3D
    var funnel := _refs.get("funnel") as Node3D
    var valve := _refs.get("valve_visual") as MeshInstance3D
    var water_receiver := _refs.get("water_receiver") as Node3D
    var oil_receiver := _refs.get("oil_receiver") as Node3D
    var stopper_rest := _refs.get("stopper_rest") as Node3D

    if is_instance_valid(funnel):
        funnel.rotation.z = PI if bool(_state.get("inverted", false)) else 0.0
    var grip := _refs.get("funnel_grip") as Node
    if grip == null and is_instance_valid(funnel):
        var st := funnel.get_parent().get_parent() if funnel.get_parent() != null else null
        if st != null:
            grip = st.get_node_or_null("SeparationFunnelGrip")
    if grip != null:
        grip.set_meta("rigor_prompt", "E  /  RETURN THE FUNNEL UPRIGHT" if bool(_state.get("inverted", false)) else "E  /  INVERT THE FUNNEL (HOLD STOPPER)")
    if is_instance_valid(stopper):
        stopper.visible = not bool(_state.get("stopper_removed", false))
    if is_instance_valid(stopper_rest):
        stopper_rest.visible = bool(_state.get("stopper_removed", false))
    if is_instance_valid(valve):
        valve.rotation.z = deg_to_rad(65.0) if bool(_state.get("stopcock_open", false)) else 0.0
    if is_instance_valid(water):
        var fraction := clampf(float(_state.get("aqueous_remaining_ml", WATER_VOLUME_ML)) / WATER_VOLUME_ML, 0.0, 1.0)
        water.scale.y = maxf(0.015, fraction)
        water.visible = fraction > 0.01
    if is_instance_valid(oil):
        oil.visible = not bool(_state.get("oil_transferred", false))
    if is_instance_valid(water_receiver):
        var liquid := water_receiver.get_node_or_null("CollectedPhase") as MeshInstance3D
        if liquid != null:
            liquid.visible = float(_state.get("aqueous_collected_ml", 0.0)) > 0.5
            liquid.scale.y = maxf(0.05, float(_state.get("aqueous_collected_ml", 0.0)) / WATER_VOLUME_ML)
    if is_instance_valid(oil_receiver):
        var liquid := oil_receiver.get_node_or_null("CollectedPhase") as MeshInstance3D
        if liquid != null:
            liquid.visible = bool(_state.get("oil_transferred", false))


func _notice(message: String) -> void:
    if is_instance_valid(_hud) and _hud.has_method("show_notice"):
        _hud.call("show_notice", message)


func _set_objective(message: String) -> void:
    if is_instance_valid(_hud) and _hud.has_method("set_objective"):
        _hud.call("set_objective", message)
    _sync_tutorial_guide()
