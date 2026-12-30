extends Node
class_name RigorTitrationMission
## Event-driven simulation for "The Mystery Bottle". The world builder owns props;
## this node owns procedure, chemistry state, diagnosis and assessment.

signal mastery_completed(mission_id: StringName, score: float, evidence: Dictionary)

const Chemistry = preload("res://scripts/science/titration_chemistry.gd")
const WorldBuilder = preload("res://scripts/lab/titration/titration_world_builder.gd")
const RepairRobot = preload("res://scripts/lab/titration/titration_repair_robot.gd")
const TeacherReport = preload("res://scripts/lab/titration/titration_report.gd")

const MISSION_ID: StringName = &"mystery_bottle"
const STANDARD_NAOH_MOL_L := 0.100
const STOCK_NAOH_ML := 50.0
const PRIMARY_HCL_MOL_L := 0.0840
const TRANSFER_HCL_MOL_L := 0.0916
const ALIQUOT_ML := 25.0
const BURETTE_RESIDUAL_WATER_ML := 0.80
const TIP_AIR_BUBBLE_ML := 0.45
const DIRTY_FLASK_OH_MOLES := 0.00005
const FUNNEL_DRIP_ML := 0.22
const CONCORDANCE_LIMIT_ML := 0.10
const RESULT_ERROR_LIMIT_PERCENT := 0.75
const KEY_TOLERANCE_MOL_L := 0.00045
const FLASK_SNAP_LOCAL_POS := Vector3(-0.78, 0.865, 0.12)
@export var flask_snap_radius := 0.28
@export var flask_snap_height_tolerance := 0.24

var _lab: Node3D
var _hud: RigorTitrationHUD
var _world: Dictionary = {}
var _state: Dictionary = {}
var _stopcock_position := 0
var _notice_cooldown := 0.0
var _funnel_motion: Tween
var _funnel_motion_active := false
var _flask_held := false
var _flask_snapped := true


func configure(lab: Node3D, hud: RigorTitrationHUD) -> void:
    _lab = lab
    _hud = hud
    add_to_group("rigor_titration_mission")
    _world = WorldBuilder.build(_lab.get_node("ExperimentApparatus") as Node3D)
    _lab.set("_chemistry_beaker", _world.get("flask"))
    _reset_all_state()
    _set_objective("Mission 01  /  Find the unknown HCl concentration. Standard titrant: 0.100 mol/L NaOH.")
    _update_chemistry_and_visuals()


func _reset_all_state() -> void:
    _state = {
        "case_name": "Mystery Bottle",
        "case_kind": "primary",
        "true_hcl_mol_l": PRIMARY_HCL_MOL_L,
        "stock_naoh_mol_l": STANDARD_NAOH_MOL_L,
        "stock_naoh_ml": STOCK_NAOH_ML,
        "burette_residual_water_ml": BURETTE_RESIDUAL_WATER_ML,
        "burette_rinsed": false,
        "burette_filled": false,
        "funnel_inserted": false,
        "bubble_remaining_ml": TIP_AIR_BUBBLE_ML,
        "bubble_fault_occurred": false,
        "hidden_transfer_fault": "",
        "flask_dirty": false,
        "dirty_flask_oh_moles": 0.0,
        "goggles": false,
        "gloves": false,
        "pipette_filler": false,
        "sample_volume_ml": 0.0,
        "sample_moles": 0.0,
        "sample_in_flask": false,
        "indicator_present": false,
        "flask_water_ml": 0.0,
        "total_indicated_ml": 0.0,
        "trial_indicated_ml": 0.0,
        "trial_actual_base_ml": 0.0,
        "unmetered_base_ml": 0.0,
        "meniscus_start_ml": null,
        "meniscus_end_ml": null,
        "start_reading_taken": false,
        "end_reading_taken": false,
        "last_reading_error_ml": 0.0,
        "last_view_angle_deg": 0.0,
        "last_overshoot_ml": 0.0,
        "trial_index": 1,
        "trial_complete": false,
        "titres_ml": [],
        "case_titres_ml": [],
        "case_records": [],
        "action_log": [],
        "mistakes": [],
        "swirl_count": 0,
        "water_question_answered": false,
        "water_question_correct": false,
        "keypad_input": "",
        "entered_concentration": "",
        "calculated_concentration": 0.0,
        "final_error_percent": 100.0,
        "main_result_ok": false,
        "transfer_completed": false,
        "acid_waste_sorted": false,
        "base_waste_sorted": false,
        "neutral_waste_sorted": false,
        "glassware_cleaned": false,
        "report_exported": false,
        "power_restored": false,
        "diagnosis": {}
    }
    _stopcock_position = 0
    _reset_funnel_physical_state()
    _snap_flask_to_anchor(true)


func _reset_funnel_physical_state() -> void:
    if is_instance_valid(_funnel_motion):
        _funnel_motion.kill()
    _funnel_motion = null
    _funnel_motion_active = false
    var funnel := _world.get("funnel") as RigidBody3D
    if not is_instance_valid(funnel):
        return
    # Park the funnel on the bench between actions. A deliberate F-pickup temporarily
    # enables physics; releasing it restores this stable parked state.
    funnel.freeze = true
    funnel.position = Vector3(-0.86, 0.98, 0.12)
    funnel.rotation = Vector3.ZERO
    funnel.linear_velocity = Vector3.ZERO
    funnel.angular_velocity = Vector3.ZERO
    funnel.set_meta("rigor_station_action", "insert_funnel")
    funnel.set_meta("rigor_prompt", "PLACE FUNNEL IN BURETTE")
    funnel.sleeping = true


func _process(delta: float) -> void:
    _notice_cooldown = maxf(0.0, _notice_cooldown - delta)
    _update_flask_placement_indicator()
    if _stopcock_position == 0 or bool(_state.get("trial_complete", false)):
        return
    if not bool(_state.get("sample_in_flask", false)) or not bool(_state.get("indicator_present", false)):
        return
    if not is_flask_aligned_for_titration():
        _start_notice_if_clear("Position the titration flask directly beneath the burette tip before titrating.")
        return
    var flow_rate := 2.6 if _stopcock_position == 1 else 0.34
    _deliver_titrant(flow_rate * delta)
    _update_chemistry_and_visuals()


func get_flask_anchor_global_position() -> Vector3:
    var anchor := _world.get("flask_anchor") as Node3D
    if is_instance_valid(anchor):
        return anchor.global_position
    var apparatus := _lab.get_node_or_null("ExperimentApparatus") as Node3D if is_instance_valid(_lab) else null
    if is_instance_valid(apparatus):
        return apparatus.to_global(FLASK_SNAP_LOCAL_POS)
    return FLASK_SNAP_LOCAL_POS


func is_flask_in_snap_zone(flask: Node3D = null) -> bool:
    var body := flask if is_instance_valid(flask) else _world.get("flask") as Node3D
    if not is_instance_valid(body):
        return false
    var anchor_pos := get_flask_anchor_global_position()
    var horiz_dist := Vector2(body.global_position.x - anchor_pos.x, body.global_position.z - anchor_pos.z).length()
    var vert_dist := absf(body.global_position.y - anchor_pos.y)
    return horiz_dist <= flask_snap_radius and vert_dist <= flask_snap_height_tolerance


func is_flask_aligned_for_titration() -> bool:
    if _flask_held:
        return false
    return _flask_snapped or is_flask_in_snap_zone()


func is_flask_snapped() -> bool:
    return _flask_snapped and not _flask_held


func on_flask_grabbed(_body: RigidBody3D) -> void:
    _flask_held = true
    _flask_snapped = false
    _update_flask_placement_indicator()
    _sync_tutorial_guide()


func on_flask_released(body: RigidBody3D, allow_snap: bool = true) -> bool:
    _flask_held = false
    var target := body if is_instance_valid(body) else _world.get("flask") as RigidBody3D
    if allow_snap and is_instance_valid(target) and is_flask_in_snap_zone(target):
        _snap_flask_to_anchor(true)
        _notice("Flask aligned beneath the burette tip and ready for titration.")
        _sync_tutorial_guide()
        return true
    _flask_snapped = false
    _update_flask_placement_indicator()
    _sync_tutorial_guide()
    return false


func _snap_flask_to_anchor(mark_snapped: bool) -> void:
    var flask := _world.get("flask") as RigidBody3D
    if not is_instance_valid(flask):
        return
    var anchor_pos := get_flask_anchor_global_position()
    flask.freeze = true
    flask.global_position = anchor_pos
    flask.global_rotation = Vector3.ZERO
    flask.linear_velocity = Vector3.ZERO
    flask.angular_velocity = Vector3.ZERO
    flask.sleeping = true
    # Keep the flask frozen upright while snapped so neighboring props cannot nudge it
    # or trigger rigid-body jitter. Grabbing restores freeze = false automatically.
    _flask_held = false
    _flask_snapped = mark_snapped
    _update_flask_placement_indicator()


func _update_flask_placement_indicator() -> void:
    var indicator := _world.get("flask_indicator") as MeshInstance3D
    if not is_instance_valid(indicator):
        return
    var flask := _world.get("flask") as RigidBody3D
    if not is_instance_valid(flask):
        indicator.visible = false
        return
    if _flask_snapped and not _flask_held:
        indicator.visible = false
        return
    var in_zone := is_flask_in_snap_zone(flask)
    indicator.visible = _flask_held or not in_zone
    var mat := indicator.material_override as StandardMaterial3D
    if mat != null:
        var col := Color(0.22, 0.92, 0.62, 0.85) if in_zone else Color(0.24, 0.82, 0.94, 0.62)
        mat.albedo_color = col
        mat.emission = Color(col.r, col.g, col.b)


func interact_with(target: Object) -> void:
    if not (target is Node):
        return
    var station := target as Node
    var action := str(station.get_meta("rigor_station_action", ""))
    if action.is_empty():
        return
    if action in ["insert_funnel", "remove_funnel"] and _funnel_motion_active:
        _notice("FUNNEL IN MOTION  /  Let it finish parking before using it again.")
        return

    match action:
        "wear_goggles":
            _state["goggles"] = true
            _record(action, "Safety goggles put on.")
            _complete_step("goggles", "Safety goggles secured.")
        "wear_gloves":
            _state["gloves"] = true
            _record(action, "Lab gloves put on.")
            _complete_step("gloves", "Lab gloves secured.")
        "rinse_burette":
            _state["burette_rinsed"] = true
            _state["burette_residual_water_ml"] = 0.0
            _record(action, "Burette conditioned with 0.100 mol/L NaOH; rinse drained through the tip.")
            _complete_step("burette_rinse", "Burette rinsed with the standard titrant.")
        "insert_funnel":
            _state["funnel_inserted"] = true
            _set_funnel_inserted(true)
            _record(action, "Funnel seated in the burette.")
            _complete_step("funnel_in", "Funnel seated. Fill the burette from the NaOH stock.")
        "fill_burette":
            _fill_burette()
        "remove_funnel":
            if not bool(_state.get("funnel_inserted", false)):
                _record_mistake("funnel_sequence", "FUNNEL SEQUENCE", "The funnel is not seated in the burette.", "Place the funnel into the burette before filling.")
            elif not bool(_state.get("burette_filled", false)):
                _record_mistake("funnel_sequence", "FUNNEL REMOVED TOO SOON", "The funnel was removed before the burette was filled.", "Fill the burette through the seated funnel, then remove it before the initial reading.")
            else:
                _state["funnel_inserted"] = false
                _set_funnel_inserted(false)
                _record(action, "Funnel removed after filling and before the initial meniscus reading.")
                _complete_step("funnel_removed", "Funnel removed. Read the meniscus at eye level.")
        "flush_bubble":
            _flush_burette_tip()
        "read_meniscus":
            _read_meniscus()
        "collect_pipette_filler":
            _state["pipette_filler"] = true
            _record(action, "Pipette filler picked up.")
            _complete_step("pipette_filler", "Pipette filler ready.")
        "pipette_sample":
            _pipette_unknown_sample()
        "add_indicator":
            _state["indicator_present"] = true
            _record(action, "Two drops of phenolphthalein added.")
            _complete_step("indicator", "Phenolphthalein added; watch for the first persistent pale pink.")
        "rinse_flask":
            _rinse_flask()
        "add_flask_water":
            _state["flask_water_ml"] = float(_state.get("flask_water_ml", 0.0)) + 25.0
            _record(action, "25.0 mL distilled water added. Acid moles were unchanged.")
            _update_chemistry_and_visuals()
            _sync_tutorial_guide()
            var added_water := float(_state.get("flask_water_ml", 0.0))
            var current_ph := float(_state.get("pH", 7.0))
            _set_objective("Water check  /  %.1f mL water added (pH %.2f, no target pH). Why does dilution not change the equivalence titre?" % [added_water, current_ph])
            _notice("25.0 mL water added (total %.1f mL, pH %.2f). No target pH required — select the dilution explanation card." % [added_water, current_ph])
        "answer_water_moles":
            _state["water_question_answered"] = true
            _state["water_question_correct"] = true
            _record(action, "Correct explanation: water changes concentration, not acid moles.")
            GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.28})
            _complete_step("water_explanation", "Correct. Dilution does not change the moles of HCl in the flask.")
        "answer_water_volume":
            _state["water_question_answered"] = true
            _state["water_question_correct"] = false
            _record_mistake("water_misconception", "DILUTION MISCONCEPTION", "Adding distilled water does not neutralise HCl. It changes concentration, not the amount of acid present.", "The equivalence titre depends on acid moles and titrant concentration, not the initial flask volume.")
            GameSignals.audio_cue_requested.emit(&"error", {"volume_scale": 0.25})
            _notice("Not quite. Water dilutes the acid; it does not react with or remove HCl.")
        "swirl_flask":
            _state["swirl_count"] = int(_state.get("swirl_count", 0)) + 1
            _record(action, "Flask swirled to mix the titrant throughout the sample.")
            _complete_step("swirl", "Flask mixed. Continue swirling while titrating.")
            var flask := _world.get("flask") as RigidBody3D
            if is_instance_valid(flask):
                if _flask_snapped:
                    # Keep the flask seated upright beneath the burette tip while swirling.
                    var anchor_pos := get_flask_anchor_global_position()
                    var spin_sign := 1.0 if int(_state["swirl_count"]) % 2 == 0 else -1.0
                    var swirl_tween := create_tween()
                    swirl_tween.tween_property(flask, "global_rotation", Vector3(0.0, spin_sign * 0.18, spin_sign * 0.04), 0.12).set_trans(Tween.TRANS_SINE)
                    swirl_tween.tween_property(flask, "global_rotation", Vector3.ZERO, 0.14).set_trans(Tween.TRANS_SINE)
                    flask.global_position = anchor_pos
                else:
                    var spin_sign := 1.0 if int(_state["swirl_count"]) % 2 == 0 else -1.0
                    flask.apply_torque_impulse(Vector3(spin_sign * 0.0012, 0.0, -0.0008 * spin_sign))
        "stopcock_rotate":
            _rotate_stopcock()
        "prepare_repeat":
            _prepare_next_trial()
        "keypad_clear":
            _state["keypad_input"] = ""
            _update_keypad()
            _record(action, "Bench keypad cleared.")
        "keypad_decimal":
            _append_keypad(".")
        "keypad_enter":
            _submit_concentration()
        "repair_diagnose":
            _run_repair_diagnosis()
        "start_transfer":
            _start_transfer_case()
        "dispose_acid_waste":
            _state["acid_waste_sorted"] = true
            _record(action, "Unused HCl sample and acidic rinses placed in the labelled acid-waste stream.")
            _complete_step("acid_waste", "Acid waste sorted.")
        "dispose_base_waste":
            _state["base_waste_sorted"] = true
            _record(action, "NaOH stock residue and burette flush placed in the labelled base-waste stream.")
            _complete_step("base_waste", "Base waste sorted.")
        "dispose_neutral_waste":
            _state["neutral_waste_sorted"] = true
            _record(action, "Neutralised titration mixture placed in the labelled neutralised-waste stream.")
            _complete_step("neutral_waste", "Neutralised waste sorted.")
        "clean_glassware":
            _clean_glassware()
        "export_report":
            _export_teacher_report()
        _:
            if action.begins_with("keypad_digit_"):
                _append_keypad(action.trim_prefix("keypad_digit_"))


func get_state_snapshot() -> Dictionary:
    return _state.duplicate(true)


func has_concordant_titres() -> bool:
    var titres: Array = _state.get("case_titres_ml", [])
    if titres.size() < 2:
        return false
    return Chemistry.titres_concordant(float(titres[titres.size() - 2]), float(titres[titres.size() - 1]), CONCORDANCE_LIMIT_ML)


func _set_funnel_inserted(inserted: bool) -> void:
    var funnel := _world.get("funnel") as RigidBody3D
    if not is_instance_valid(funnel):
        return

    if is_instance_valid(_funnel_motion):
        _funnel_motion.kill()
    _funnel_motion = null
    _funnel_motion_active = true
    funnel.linear_velocity = Vector3.ZERO
    funnel.angular_velocity = Vector3.ZERO
    funnel.freeze = true
    funnel.sleeping = true
    funnel.set_meta("rigor_station_action", "remove_funnel" if inserted else "insert_funnel")
    funnel.set_meta("rigor_prompt", "REMOVE FUNNEL FROM BURETTE" if inserted else "PLACE FUNNEL IN BURETTE")

    var target_position := Vector3(-0.78, 2.32, 0.12) if inserted else Vector3(-0.86, 0.98, 0.12)
    _funnel_motion = create_tween()
    _funnel_motion.set_parallel(true)
    _funnel_motion.tween_property(funnel, "global_position", target_position, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    _funnel_motion.tween_property(funnel, "global_rotation", Vector3.ZERO, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    _funnel_motion.finished.connect(func() -> void:
        if not is_instance_valid(funnel):
            _funnel_motion_active = false
            return
        # Both the burette seat and bench rest are stable parking positions.
        # Keep the prop frozen until the learner deliberately picks it up.
        funnel.linear_velocity = Vector3.ZERO
        funnel.angular_velocity = Vector3.ZERO
        funnel.freeze = true
        funnel.sleeping = true
        _funnel_motion_active = false
    )


func _fill_burette() -> void:
    if not bool(_state.get("funnel_inserted", false)):
        _record_mistake("funnel_missing", "FUNNEL NOT USED", "The burette was filled without the funnel. Some NaOH was spilled and the fill level is unreliable.", "Seat the funnel before filling.")
    if not bool(_state.get("burette_rinsed", false)):
        _record_mistake("burette_water", "BURETTE NOT RINSED", "Rinse water remains inside the burette and dilutes the standard NaOH.", "Condition the burette with NaOH and drain it through the tip before filling.")
    _state["burette_filled"] = true
    var fill_volume_ml := STOCK_NAOH_ML if bool(_state.get("funnel_inserted", false)) else STOCK_NAOH_ML - 3.0
    _state["stock_naoh_ml"] = fill_volume_ml
    _state["burette_stock_ml"] = fill_volume_ml
    _record("fill_burette", "Filled from 0.100 mol/L NaOH stock through the funnel.")
    _update_chemistry_and_visuals()
    _complete_step("burette_fill", "Burette filled with standard NaOH. Remove the funnel next.")


func _flush_burette_tip() -> void:
    if not bool(_state.get("burette_filled", false)):
        _record_mistake("flush_before_fill", "TIP FLUSH SEQUENCE", "The burette tip cannot be flushed before the burette is filled.", "Fill the burette, then flush the tip until the bubble disappears.")
        return
    var remaining := float(_state.get("bubble_remaining_ml", 0.0))
    if remaining > 0.0:
        _state["total_indicated_ml"] = float(_state.get("total_indicated_ml", 0.0)) + remaining
        _state["bubble_remaining_ml"] = 0.0
        _state["bubble_fault_occurred"] = true
    _state["tip_flushed"] = true
    _record("flush_bubble", "Tip flushed; the liquid column is continuous.")
    _complete_step("tip_flush", "Air bubble cleared from the burette tip.")
    _update_chemistry_and_visuals()


func _read_meniscus() -> void:
    if bool(_state.get("trial_complete", false)):
        _notice("This titre is complete. Prepare a fresh flask for another trial.")
        return
    if not bool(_state.get("burette_filled", false)):
        _record_mistake("meniscus_before_fill", "MENISCUS SEQUENCE", "There is no filled burette to read.", "Fill and flush the burette before taking the initial reading.")
        return
    var view := _measure_view_angle()
    var reading_error := Chemistry.meniscus_reading_error_ml(view)
    var scale_reading := float(_state.get("total_indicated_ml", 0.0))
    var observed_reading := scale_reading + reading_error
    _state["last_view_angle_deg"] = view
    _state["last_reading_error_ml"] = reading_error

    if not bool(_state.get("start_reading_taken", false)):
        _state["meniscus_start_ml"] = observed_reading
        _state["start_reading_taken"] = true
        _state["end_reading_taken"] = false
        _record("read_meniscus_start", "Initial burette reading %.2f mL; viewing angle %.2f°; parallax %.3f mL." % [observed_reading, view, reading_error], view, reading_error)
        _complete_step("initial_reading", "Initial meniscus recorded. Read the bottom of the curve at eye level.")
    else:
        if not bool(_state.get("sample_in_flask", false)):
            _record_mistake("end_reading_no_sample", "TITRATION NOT READY", "The final reading was taken without an HCl aliquot in the flask.", "Pipette the sample, add indicator, then titrate.")
            return
        _state["meniscus_end_ml"] = observed_reading
        _state["end_reading_taken"] = true
        var titre := maxf(0.0, observed_reading - float(_state.get("meniscus_start_ml", 0.0)))
        _state["case_titres_ml"].append(titre)
        _state["titres_ml"].append(titre)
        _state["trial_complete"] = true
        var theoretical_ml := Chemistry.equivalence_titre_ml(float(_state.get("sample_moles", 0.0)) - float(_state.get("dirty_flask_oh_moles", 0.0)), _effective_naoh_molarity())
        var overshoot := maxf(0.0, float(_state.get("trial_actual_base_ml", 0.0)) - theoretical_ml)
        _state["last_overshoot_ml"] = overshoot
        if not bool(_state.get("indicator_present", false)):
            _record_mistake("indicator_missing", "INDICATOR NOT ADDED", "Without phenolphthalein there is no visible endpoint cue.", "Add phenolphthalein before titrating.")
        if float(_state.get("pH", 7.0)) < Chemistry.PHENOLPHTHALEIN_TRANSITION_PH:
            _record_mistake("early_endpoint", "ENDPOINT NOT REACHED", "The final reading was taken before the indicator reached its pink transition.", "Continue slowly until a faint pink persists after swirling.")
        if overshoot > 0.10:
            _record_mistake("overshoot", "ENDPOINT OVERSHOT", "The solution received %.2f mL beyond the equivalence estimate." % overshoot, "Switch to dropwise delivery near the endpoint and close the stopcock as soon as pale pink persists.")
        _record("read_meniscus_end", "Final burette reading %.2f mL; titre %.2f mL; viewing angle %.2f°; parallax %.3f mL." % [observed_reading, titre, view, reading_error], view, reading_error)
        GameSignals.titration_measurement_recorded.emit(int(_state.get("trial_index", 1)), titre, reading_error)
        _complete_step("titre_recorded", "Titre %.2f mL recorded. Repeat until two titres agree within 0.10 mL." % titre)
        if has_concordant_titres():
            _set_objective("Concordant titres  /  Two successive values agree within 0.10 mL. Calculate the HCl concentration on the bench keypad.")
        else:
            _set_objective("Repeat the titration  /  Rinse the flask, prepare a fresh aliquot and obtain two titres within 0.10 mL.")
        _update_chemistry_and_visuals()


func _measure_view_angle() -> float:
    var camera := _lab.get_viewport().get_camera_3d() if is_instance_valid(_lab) else null
    if camera == null:
        return 0.0
    # Use the actual view ray's elevation relative to the horizontal bench plane.
    # Mouse pitch on desktop and head pose in OpenXR both update this camera basis.
    var forward := -camera.global_transform.basis.z.normalized()
    return rad_to_deg(asin(clampf(forward.y, -1.0, 1.0)))


func _pipette_unknown_sample() -> void:
    if not bool(_state.get("goggles", false)) or not bool(_state.get("gloves", false)):
        _record_mistake("ppe_missing", "PERSONAL PROTECTIVE EQUIPMENT", "The sample cannot be handled until goggles and gloves are in place.", "Put on both safety goggles and lab gloves before pipetting the unknown acid.")
        _notice("PPE CHECK  /  Put on goggles and gloves before handling the Mystery Bottle.")
        return
    if not bool(_state.get("pipette_filler", false)):
        _state["sample_volume_ml"] = 24.2
        _record_mistake("pipette_volume", "PIPETTE FILLER NOT USED", "The sample was not delivered with the pipette filler; the aliquot is short of 25.0 mL.", "Use the filler to draw solution above the mark, then allow the volumetric pipette to drain.")
    else:
        _state["sample_volume_ml"] = ALIQUOT_ML
    var concentration := float(_state.get("true_hcl_mol_l", PRIMARY_HCL_MOL_L))
    _state["sample_moles"] = concentration * float(_state.get("sample_volume_ml", 0.0)) / 1000.0
    _state["sample_in_flask"] = true
    if bool(_state.get("flask_dirty", false)):
        _record_mistake("dirty_flask", "DIRTY FLASK", "A basic residue remains in the flask and contributes hydroxide to the sample.", "Rinse the flask with distilled water before adding the HCl aliquot.")
    _record("pipette_sample", "Delivered %.1f mL of unknown HCl into the flask." % float(_state.get("sample_volume_ml", 0.0)))
    _complete_step("pipette_sample", "Unknown HCl aliquot delivered.")
    _update_chemistry_and_visuals()


func _rinse_flask() -> void:
    _state["flask_dirty"] = false
    _state["dirty_flask_oh_moles"] = 0.0
    if bool(_state.get("trial_complete", false)):
        _state["sample_in_flask"] = false
        _state["sample_volume_ml"] = 0.0
        _state["sample_moles"] = 0.0
        _state["indicator_present"] = false
        _state["flask_water_ml"] = 0.0
    _record("rinse_flask", "Flask rinsed with distilled water; residual base contamination removed.")
    _complete_step("flask_rinse", "Flask clean. A little water does not alter the acid moles.")
    _update_chemistry_and_visuals()


func _rotate_stopcock() -> void:
    _stopcock_position = (_stopcock_position + 1) % 3
    _state["stopcock_position"] = _stopcock_position
    var handle := _world.get("stopcock") as Node3D
    if is_instance_valid(handle):
        handle.rotation.z = deg_to_rad(0.0 if _stopcock_position == 0 else 45.0 if _stopcock_position == 1 else 90.0)
    var label := "CLOSED" if _stopcock_position == 0 else "FAST FLOW" if _stopcock_position == 1 else "DROPWISE"
    _record("stopcock_rotate", "Stopcock rotated to " + label + ".")
    GameSignals.audio_cue_requested.emit(&"clink", {"volume_scale": 0.24})
    GameSignals.haptic_cue_requested.emit(&"right_hand", 0.18, 0.05, 58.0)
    if _stopcock_position > 0:
        if not bool(_state.get("burette_filled", false)):
            _record_mistake("stopcock_empty", "STOPCOCK OPENED BEFORE FILLING", "The stopcock was opened before the burette was ready.", "Fill the burette and clear the air bubble first.")
        if bool(_state.get("funnel_inserted", false)) and not bool(_state.get("funnel_drip_applied", false)):
            _state["funnel_drip_applied"] = true
            _state["unmetered_base_ml"] = FUNNEL_DRIP_ML
            _state["trial_actual_base_ml"] = float(_state.get("trial_actual_base_ml", 0.0)) + FUNNEL_DRIP_ML
            _record_mistake("funnel_left", "FUNNEL LEFT IN PLACE", "NaOH clinging to the funnel drained into the burette after the initial reading.", "Remove the funnel before taking the initial meniscus.")
    _update_chemistry_and_visuals()
    _sync_tutorial_guide()


func _deliver_titrant(indicated_delta_ml: float) -> void:
    var remaining_stock := maxf(float(_state.get("stock_naoh_ml", STOCK_NAOH_ML)) - float(_state.get("total_indicated_ml", 0.0)), 0.0)
    var indicated := minf(indicated_delta_ml, remaining_stock)
    if indicated <= 0.0:
        _stopcock_position = 0
        _notice("Burette empty. Refill with standard NaOH before continuing.")
        return
    _state["total_indicated_ml"] = float(_state.get("total_indicated_ml", 0.0)) + indicated
    _state["trial_indicated_ml"] = float(_state.get("trial_indicated_ml", 0.0)) + indicated
    var bubble := float(_state.get("bubble_remaining_ml", 0.0))
    var fills_tip := minf(indicated, bubble)
    _state["bubble_remaining_ml"] = maxf(0.0, bubble - fills_tip)
    var reaches_flask := maxf(0.0, indicated - fills_tip)
    _state["trial_actual_base_ml"] = float(_state.get("trial_actual_base_ml", 0.0)) + reaches_flask
    _state["total_actual_base_ml"] = float(_state.get("total_actual_base_ml", 0.0)) + reaches_flask
    _update_chemistry_and_visuals()


func _prepare_next_trial() -> void:
    if not bool(_state.get("trial_complete", false)):
        _record_mistake("repeat_before_titre", "REPEAT SEQUENCE", "The previous titre has not been recorded yet.", "Read the final meniscus before preparing another trial.")
        return
    _state["trial_index"] = int(_state.get("trial_index", 1)) + 1
    _state["trial_indicated_ml"] = 0.0
    _state["trial_actual_base_ml"] = 0.0
    _state["unmetered_base_ml"] = 0.0
    _state["meniscus_start_ml"] = null
    _state["meniscus_end_ml"] = null
    _state["start_reading_taken"] = false
    _state["end_reading_taken"] = false
    _state["trial_complete"] = false
    _state["sample_volume_ml"] = 0.0
    _state["sample_moles"] = 0.0
    _state["sample_in_flask"] = false
    _state["indicator_present"] = false
    _state["flask_water_ml"] = 0.0
    _state["flask_dirty"] = true
    _state["dirty_flask_oh_moles"] = DIRTY_FLASK_OH_MOLES
    _state["pipette_filler"] = false
    _state["water_question_answered"] = false
    _state["water_question_correct"] = false
    _state["funnel_drip_applied"] = false
    _stopcock_position = 0
    _state["stopcock_position"] = 0
    _record("prepare_repeat", "Fresh trial prepared; the used flask must be rinsed before the next aliquot.")
    _set_objective("Trial %d  /  Rinse the flask, deliver a fresh 25.0 mL aliquot, add indicator and repeat." % int(_state["trial_index"]))
    _update_chemistry_and_visuals()


func _append_keypad(value: String) -> void:
    var current := str(_state.get("keypad_input", ""))
    if value == "." and current.contains("."):
        return
    if current.length() >= 8:
        return
    _state["keypad_input"] = current + value
    _record("keypad_entry", "Bench keypad input: " + str(_state["keypad_input"]))
    _update_keypad()


func _submit_concentration() -> void:
    var titres: Array = _state.get("case_titres_ml", [])
    if titres.size() < 2 or not has_concordant_titres():
        _notice("Two successive titres must agree within 0.10 mL before you submit a concentration.")
        return
    var entered := str(_state.get("keypad_input", ""))
    if entered.is_empty() or not entered.is_valid_float():
        _notice("Enter a concentration in mol/L using the physical bench keypad.")
        return
    var last_two_average := (float(titres[titres.size() - 2]) + float(titres[titres.size() - 1])) * 0.5
    var calculated := Chemistry.calculate_unknown_concentration(last_two_average, STANDARD_NAOH_MOL_L, ALIQUOT_ML)
    var true_value := float(_state.get("true_hcl_mol_l", PRIMARY_HCL_MOL_L))
    var final_error := Chemistry.relative_error_percent(calculated, true_value)
    var entered_value := float(entered)
    var keypad_error := absf(entered_value - calculated)
    _state["entered_concentration"] = entered
    _state["calculated_concentration"] = calculated
    _state["final_error_percent"] = final_error

    if keypad_error > KEY_TOLERANCE_MOL_L:
        GameSignals.audio_cue_requested.emit(&"error", {"volume_scale": 0.30})
        _notice("Keypad value does not match your mean titre calculation (%.5f mol/L)." % calculated)
        _record("keypad_rejected", "Entered %.5f mol/L; calculated %.5f mol/L." % [entered_value, calculated])
        return
    if final_error > RESULT_ERROR_LIMIT_PERCENT:
        GameSignals.audio_cue_requested.emit(&"error", {"volume_scale": 0.30})
        _notice("Calculation recorded, but the technique error is %.2f%%. Ask the repair robot, correct the fault and repeat." % final_error)
        _record("keypad_rejected", "Result error %.3f%% is outside the %.1f%% acceptance band." % [final_error, RESULT_ERROR_LIMIT_PERCENT])
        return
    if str(_state.get("case_kind", "primary")) == "primary":
        if not bool(_state.get("water_question_correct", false)):
            _notice("Answer the water-dilution question on the physical bench board before completing the mission.")
            return
        _state["main_result_ok"] = true
        GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.45})
        _state["power_restored"] = true
        GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.45})
        _lab.call("set_wing_powered", MISSION_ID, true)
        var evidence := {
            "case": "Mystery Bottle",
            "titres_ml": _state.get("case_titres_ml", []).duplicate(),
            "concentration_mol_l": calculated,
            "final_error_percent": final_error,
            "technique_actions": _state.get("action_log", []).size(),
            "mistakes": _state.get("mistakes", []).size()
        }
        mastery_completed.emit(MISSION_ID, 1.0, evidence)
        GameSignals.caption_requested.emit(&"power_restored", "The unknown HCl concentration is verified. Laboratory power restored.", &"important")
        _state["case_records"].append(evidence)
        _notice("POWER RESTORED  /  HCl = %.5f mol/L  /  ERROR %.2f%%" % [calculated, final_error])
        _set_objective("The lab is powered. Start the transfer bottle and diagnose its hidden technique fault.")
    else:
        _state["transfer_completed"] = true
        GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.40})
        GameSignals.audio_cue_requested.emit(&"success", {"volume_scale": 0.40})
        var transfer_evidence := {
            "case": "Transfer Bottle",
            "titres_ml": _state.get("case_titres_ml", []).duplicate(),
            "concentration_mol_l": calculated,
            "final_error_percent": final_error,
            "diagnosis": _state.get("diagnosis", {}).duplicate(true)
        }
        _state["case_records"].append(transfer_evidence)
        GameSignals.titration_transfer_completed.emit(true, transfer_evidence)
        _notice("TRANSFER PASSED  /  NEW UNKNOWN VERIFIED WITH %.2f%% ERROR" % final_error)
        _set_objective("Transfer complete  /  Sort acid, base and neutralised waste, then clean the glassware.")
    _record("keypad_accepted", "Entered %.5f mol/L; calculated %.5f mol/L; relative error %.3f%%." % [entered_value, calculated, final_error])
    _state["keypad_input"] = ""
    _update_keypad()


func _start_transfer_case() -> void:
    if not bool(_state.get("main_result_ok", false)):
        _notice("Restore the main Mystery Bottle mission before starting the transfer test.")
        return
    if bool(_state.get("transfer_completed", false)):
        _notice("The transfer test is already complete.")
        return
    _state["case_name"] = "Transfer Bottle"
    _state["case_kind"] = "transfer"
    _state["true_hcl_mol_l"] = TRANSFER_HCL_MOL_L
    _state["case_titres_ml"] = []
    _state["trial_index"] = 1
    _state["trial_indicated_ml"] = 0.0
    _state["trial_actual_base_ml"] = 0.0
    _state["total_indicated_ml"] = 0.0
    _state["total_actual_base_ml"] = 0.0
    _state["stock_naoh_ml"] = STOCK_NAOH_ML
    _state["bubble_remaining_ml"] = TIP_AIR_BUBBLE_ML
    _state["bubble_fault_occurred"] = true
    _state["hidden_transfer_fault"] = "air_bubble"
    _state["burette_rinsed"] = true
    _state["burette_filled"] = true
    _state["burette_residual_water_ml"] = 0.0
    _state["funnel_inserted"] = false
    _state["flask_dirty"] = false
    _state["dirty_flask_oh_moles"] = 0.0
    _state["funnel_drip_applied"] = false
    _state["start_reading_taken"] = false
    _state["end_reading_taken"] = false
    _state["trial_complete"] = false
    _state["sample_in_flask"] = false
    _state["indicator_present"] = false
    _state["sample_volume_ml"] = 0.0
    _state["sample_moles"] = 0.0
    _state["flask_water_ml"] = 0.0
    _state["pipette_filler"] = false
    _state["diagnosis"] = {}
    _stopcock_position = 0
    _state["stopcock_position"] = 0
    _record("start_transfer", "New unknown started. Hidden transfer fault seeded in the burette tip.")
    _set_objective("Transfer Bottle  /  New unknown HCl. The apparatus contains one hidden fault. Run a fresh titration and use PATCH's offline diagnosis.")
    _notice("Transfer case started. Inspect the apparatus, record every technique step.")
    _update_chemistry_and_visuals()


func _run_repair_diagnosis() -> void:
    var diagnosis: Dictionary = RepairRobot.diagnose(_state)
    _state["diagnosis"] = diagnosis.duplicate(true)
    _record("repair_diagnosis", str(diagnosis.get("title", "")) + ": " + str(diagnosis.get("message", "")))
    GameSignals.titration_diagnosis_provided.emit(StringName(str(diagnosis.get("code", "clear"))), str(diagnosis.get("message", "")))
    _notice("PATCH  /  " + str(diagnosis.get("title", "")) + "\n" + str(diagnosis.get("message", "")))
    if not str(diagnosis.get("correction", "")).is_empty():
        _set_objective("PATCH correction  /  " + str(diagnosis.get("correction", "")))


func _clean_glassware() -> void:
    if not bool(_state.get("transfer_completed", false)):
        _notice("Complete the unseen transfer titration before closing the practical.")
        return
    if not bool(_state.get("acid_waste_sorted", false)) or not bool(_state.get("base_waste_sorted", false)) or not bool(_state.get("neutral_waste_sorted", false)):
        _record_mistake("waste_unsorted", "WASTE NOT SORTED", "Glassware cannot be returned until the acid, base and neutralised waste streams are separated.", "Use the three labelled waste containers before the cleaning sink.")
        _notice("Sort the three waste streams before cleaning the glassware.")
        return
    _state["glassware_cleaned"] = true
    _record("clean_glassware", "Burette, pipette and flask cleaned and returned to the rack.")
    _complete_step("glassware_cleaned", "All waste sorted and glassware cleaned.")
    _set_objective("Mission complete  /  Export the teacher report from the physical clipboard.")
    _notice("MISSION TECHNIQUE COMPLETE  /  Glassware clean and waste correctly sorted.")


func _export_teacher_report() -> void:
    _record("export_report", "Teacher report export requested from the physical bench clipboard.")
    var report := TeacherReport.export_report(_state)
    _state["report_exported"] = bool(report.get("ok", false))
    if bool(report.get("ok", false)):
        _notice("TEACHER REPORT EXPORTED\n" + str(report.get("csv_path", "")) + "\n" + str(report.get("html_path", "")))
        _set_objective("Practical complete  /  Your local teacher report is ready.")
    else:
        _notice("REPORT EXPORT FAILED  /  " + str(report.get("message", "Unknown file error.")))


func _update_chemistry_and_visuals() -> void:
    var acid_moles := float(_state.get("sample_moles", 0.0)) if bool(_state.get("sample_in_flask", false)) else 0.0
    var delivered_ml := float(_state.get("trial_actual_base_ml", 0.0))
    var base_moles := delivered_ml / 1000.0 * _effective_naoh_molarity()
    base_moles += float(_state.get("dirty_flask_oh_moles", 0.0)) if bool(_state.get("flask_dirty", false)) else 0.0
    var total_volume := float(_state.get("sample_volume_ml", 0.0)) + float(_state.get("flask_water_ml", 0.0)) + delivered_ml
    total_volume = maxf(total_volume, 0.001)
    var ph := Chemistry.calculate_ph(acid_moles, base_moles, total_volume)
    var pink := bool(_state.get("indicator_present", false)) and Chemistry.indicator_is_pink(ph)
    _state["pH"] = ph
    _state["indicator_pink"] = pink
    if is_instance_valid(_hud):
        _hud.set_chemistry(ph, pink, delivered_ml, int(_state.get("trial_index", 1)))
    var liquid := _world.get("flask_liquid") as MeshInstance3D
    var flask_volume_ml := float(_state.get("sample_volume_ml", 0.0)) + float(_state.get("flask_water_ml", 0.0)) + delivered_ml
    if is_instance_valid(liquid):
        liquid.visible = flask_volume_ml > 0.1
        var fill_ratio := clampf(flask_volume_ml / 60.0, 0.18, 1.0) if liquid.visible else 0.0
        liquid.scale.y = maxf(fill_ratio, 0.01)
        var liquid_mesh := liquid.mesh as CylinderMesh
        var full_height := liquid_mesh.height if liquid_mesh != null else 0.14
        # Keep liquid bottom seated cleanly at the inside floor of the Erlenmeyer flask.
        liquid.position.y = 0.012 + full_height * fill_ratio * 0.5
        var material := liquid.material_override as StandardMaterial3D
        if material != null:
            material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            material.albedo_color = Color(0.95, 0.55, 0.78, 0.88) if pink else Color(0.74, 0.88, 0.95, 0.78)
            material.emission_enabled = pink
            material.emission = Color("#EC6AB0") if pink else Color.WHITE
            material.emission_energy_multiplier = 0.35 if pink else 0.0
    var burette_liquid := _world.get("burette_liquid") as Node3D
    if is_instance_valid(burette_liquid):
        var filled := bool(_state.get("burette_filled", false))
        var stock_volume := maxf(float(_state.get("stock_naoh_ml", STOCK_NAOH_ML)), 0.001)
        var remaining := clampf(stock_volume - float(_state.get("total_indicated_ml", 0.0)), 0.0, stock_volume)
        var fill_ratio := remaining / stock_volume
        burette_liquid.visible = filled and fill_ratio > 0.005
        burette_liquid.scale.y = maxf(0.005, fill_ratio)
        var liquid_mesh := burette_liquid.mesh as CylinderMesh
        var full_height := liquid_mesh.height if liquid_mesh != null else 1.20
        var base_y := float(_world.get("burette_liquid_base_y", 0.06))
        burette_liquid.position.y = base_y + full_height * fill_ratio * 0.5
    _update_keypad()


func _effective_naoh_molarity() -> float:
    return Chemistry.effective_titrant_molarity(
        STANDARD_NAOH_MOL_L,
        float(_state.get("stock_naoh_ml", STOCK_NAOH_ML)),
        float(_state.get("burette_residual_water_ml", 0.0))
    )


func _update_keypad() -> void:
    var display := _world.get("keypad_display") as Label3D
    if not is_instance_valid(display):
        return
    var value := str(_state.get("keypad_input", ""))
    display.text = "HCl  /  " + (value if not value.is_empty() else "—") + " mol/L"


func _record(action: String, detail: String, view_angle_deg: float = 0.0, reading_error_ml: float = 0.0) -> void:
    var entry := {
        "trial": int(_state.get("trial_index", 1)),
        "case": str(_state.get("case_name", "Mystery Bottle")),
        "action": action,
        "detail": detail,
        "view_angle_deg": view_angle_deg,
        "reading_error_ml": reading_error_ml,
        "time_s": Time.get_ticks_msec() / 1000.0
    }
    (_state["action_log"] as Array).append(entry)
    if action.begins_with("keypad"):
        GameSignals.audio_cue_requested.emit(&"buttons", {"volume_scale": 0.18})
    GameSignals.titration_step_completed.emit(StringName(action), entry.duplicate(true))


func _record_mistake(code: String, title: String, message: String, correction: String) -> void:
    var mistakes: Array = _state.get("mistakes", [])
    for existing in mistakes:
        if existing is Dictionary and str(existing.get("code", "")) == code and int(existing.get("trial", 1)) == int(_state.get("trial_index", 1)):
            return
    mistakes.append({
        "code": code,
        "title": title,
        "message": message,
        "correction": correction,
        "trial": int(_state.get("trial_index", 1)),
        "case": str(_state.get("case_name", "Mystery Bottle"))
    })
    _state["mistakes"] = mistakes
    _record("mistake_" + code, title + ": " + message)


func _complete_step(step_id: String, message: String) -> void:
    GameSignals.technique_observed.emit(StringName(step_id), &"completed", {"message": message, "trial": int(_state.get("trial_index", 1))})
    _notice(message)
    _sync_tutorial_guide()



func _sync_tutorial_guide() -> void:
    if not is_instance_valid(_hud) or _state.is_empty():
        return

    var target := ""
    var title := ""
    var instruction := ""
    var tip := "Windows: E / click to use the highlighted item. OpenXR: point and press trigger."
    var step := 1
    var total := 19
    var primary := str(_state.get("case_kind", "primary")) == "primary"
    var titres: Array = _state.get("case_titres_ml", [])

    if bool(_state.get("report_exported", false)):
        title = "Practical complete"
        instruction = "Your technique record has been saved locally. Review the titres, observations and correction history with your educator."
        tip = "You can repeat the practical to improve consistency."
        step = 19
    elif bool(_state.get("glassware_cleaned", false)):
        target = "TeacherClipboard"
        title = "Create your learning record"
        instruction = "Use the clipboard to export the teacher report with your actions, mistakes, titres and calculated concentration."
        tip = "The report is saved on this device."
        step = 18
    elif bool(_state.get("transfer_completed", false)):
        if not bool(_state.get("acid_waste_sorted", false)):
            target = "AcidWasteBin"
            title = "Sort the acidic waste"
            instruction = "Place unused HCl and acidic rinses in the clearly labelled acid-waste container."
            step = 15
        elif not bool(_state.get("base_waste_sorted", false)):
            target = "BaseWasteBin"
            title = "Sort the alkaline waste"
            instruction = "Place NaOH stock residue and burette flush in the base-waste container."
            step = 16
        elif not bool(_state.get("neutral_waste_sorted", false)):
            target = "NeutralWasteBin"
            title = "Separate the neutralised mixture"
            instruction = "Dispose of the completed titration mixture in the neutralised-waste container."
            step = 17
        else:
            target = "GlasswareCleaningSink"
            title = "Clean and return the glassware"
            instruction = "Rinse the burette, pipette and flask, then return the equipment to its storage area."
            step = 18
    elif bool(_state.get("main_result_ok", false)) and primary:
        target = "TransferBottle"
        title = "Test your technique on a new sample"
        instruction = "Start the Transfer Bottle practical. A fresh unknown contains a hidden technique fault; do not reuse the previous answer."
        tip = "PATCH diagnoses from this case's local action history."
        step = 14
    else:
        var diagnosis: Dictionary = _state.get("diagnosis", {})
        var transfer_diagnosed := not primary and not diagnosis.is_empty()
        var bubble_remaining := float(_state.get("bubble_remaining_ml", 0.0))
        if not primary and not transfer_diagnosed:
            target = "RepairRobot"
            title = "Ask PATCH to inspect the new case"
            instruction = "Run the offline diagnosis before repeating the titration. PATCH checks the transfer case history for a hidden setup fault."
            tip = "The repair assistant works locally; no network connection is needed."
            step = 15
        elif bool(_state.get("flask_dirty", false)):
            target = "FlaskRinseTap"
            title = "Rinse the flask before a fresh trial"
            instruction = "Wash away the alkaline residue before pipetting a new aliquot. Residual base would consume some of the acid."
            step = 8
        elif bubble_remaining > 0.001 and bool(_state.get("burette_filled", false)) and not bool(_state.get("funnel_inserted", false)):
            target = "TipFlush"
            title = "Step 7 — clear the burette tip"
            instruction = "The filling funnel has already been removed and is resting on the bench. Aim at the small TIP FLUSH control directly below the burette and press E to clear the trapped air bubble."
            tip = "This is a different action from removing the funnel. Keep the funnel parked; flush the burette outlet before reading the meniscus."
            step = 7 if primary else 16
        elif not bool(_state.get("goggles", false)):
            target = "SafetyGoggles"
            title = "Protect your eyes first"
            instruction = "Find the safety goggles on the preparation bench and put them on before handling the unknown acid."
            step = 1
        elif not bool(_state.get("gloves", false)):
            target = "LabGloves"
            title = "Put on laboratory gloves"
            instruction = "Wear the nitrile gloves before handling the sample and glassware."
            step = 2
        elif not bool(_state.get("burette_rinsed", false)):
            target = "BuretteRinse"
            title = "Condition the burette"
            instruction = "Rinse the burette with the standard 0.100 mol/L NaOH solution, then drain the rinse through the tip."
            tip = "Conditioning prevents residual water from diluting the titrant."
            step = 3
        elif bool(_state.get("funnel_inserted", false)) and not bool(_state.get("burette_filled", false)):
            target = "NaOHStockBottle"
            title = "Fill the burette"
            instruction = "Use the funnel to transfer standard NaOH into the burette without spilling."
            step = 5
        elif bool(_state.get("funnel_inserted", false)) and bool(_state.get("burette_filled", false)):
            target = "Funnel"
            title = "Remove the filling funnel"
            instruction = "Take the funnel out before recording the initial reading. Liquid left in it can drip into the burette and distort the titre."
            step = 6
        elif not bool(_state.get("funnel_inserted", false)) and not bool(_state.get("burette_filled", false)):
            target = "Funnel"
            title = "Seat the funnel"
            instruction = "Place the funnel into the burette mouth so the standard solution can be added cleanly."
            step = 4
        elif not bool(_state.get("start_reading_taken", false)):
            target = "MeniscusReader"
            title = "Record the initial meniscus"
            instruction = "Bring your view to the bottom of the meniscus and read at eye level. Avoid looking from above or below."
            tip = "The simulation records parallax from your current view angle."
            step = 8 if primary else 17
        elif not bool(_state.get("pipette_filler", false)):
            target = "PipetteFiller"
            title = "Use the pipette filler"
            instruction = "Pick up the filler before drawing the unknown acid into the 25.0 mL volumetric pipette."
            step = 9 if primary else 18
        elif not bool(_state.get("sample_in_flask", false)):
            target = "VolumetricPipette"
            title = "Deliver a measured aliquot"
            instruction = "Transfer exactly 25.0 mL of the unknown HCl into the clean titration flask."
            tip = "Use the volumetric pipette, not an approximate pour."
            step = 10 if primary else 19
        elif not bool(_state.get("indicator_present", false)):
            target = "PhenolphthaleinDropper"
            title = "Add the indicator"
            instruction = "Add two drops of phenolphthalein to the acid sample. The endpoint is the first faint pink that persists after swirling."
            step = 11 if primary else 19
        elif primary and not bool(_state.get("water_question_answered", false)):
            var water_ml := float(_state.get("flask_water_ml", 0.0))
            var current_ph := float(_state.get("pH", 7.0))
            if water_ml < 25.0:
                target = "WaterBottle"
                title = "Explore dilution (add 25.0 mL)"
                instruction = "Add 25.0 mL of distilled water to demonstrate dilution. Observe how the pH changes. No target pH is required. Then select the explanation that describes what happens to the amount of HCl."
                tip = "Current pH: %.2f  ·  Water added: %.1f / 25.0 mL. Acid moles and equivalence titre stay unchanged." % [current_ph, water_ml]
                step = 12
            else:
                target = "WaterQuestionMoles"
                title = "Explain dilution"
                instruction = "25.0 mL of distilled water added (no target pH required). Select the explanation that describes what happens to the amount of HCl in the flask."
                tip = "Current pH: %.2f  ·  Water added: %.1f mL. Acid moles and equivalence titre stay unchanged." % [current_ph, water_ml]
                step = 13
        elif primary and not bool(_state.get("water_question_correct", false)):
            var water_ml := float(_state.get("flask_water_ml", 0.0))
            var current_ph := float(_state.get("pH", 7.0))
            target = "WaterQuestionMoles"
            title = "Choose the correct dilution explanation"
            instruction = "Select the card that says the amount of HCl stays constant when water is added. Water does not neutralise the acid."
            tip = "Current pH: %.2f  ·  Water added: %.1f mL. No target pH here; the phenolphthalein endpoint (pH 8.2) is during titration." % [current_ph, water_ml]
            step = 13
        elif bool(_state.get("indicator_pink", false)) and int(_stopcock_position) == 0 and bool(_state.get("sample_in_flask", false)) and not bool(_state.get("end_reading_taken", false)):
            target = "MeniscusReader"
            title = "Record the final meniscus"
            instruction = "The stopcock is closed and the endpoint colour is present. Read the bottom of the meniscus at eye level to record the final volume and calculate the titre."
            tip = "Titre = final burette reading − initial burette reading."
            step = 14 if primary else 19
        elif bool(_state.get("trial_complete", false)):
            if has_concordant_titres():
                target = "BenchKeypad"
                title = "Calculate the unknown concentration"
                instruction = "Average the two concordant titres, apply the 1:1 HCl/NaOH mole ratio, then enter the concentration on the physical keypad."
                tip = "C(HCl) = C(NaOH) × V(titre) / 25.0 mL."
                step = 14
            else:
                target = "PrepareNextTrial"
                title = "Repeat for a reliable result"
                instruction = "Prepare a fresh trial. Rinse the flask, deliver a new 25.0 mL aliquot and repeat until two successive titres agree within 0.10 mL."
                step = 13
        else:
            if not is_flask_aligned_for_titration():
                target = "TitrationFlask"
                title = "Position the flask under the burette"
                instruction = "Pick up the titration flask and release it inside the ring directly beneath the burette tip before dispensing titrant."
                tip = "The ring turns green when the flask is aligned. Moving the flask never resets its contents."
                step = 13 if primary else 19
            else:
                target = "StopcockHandle"
                title = "Titrate with control"
                if int(_stopcock_position) == 0:
                    instruction = "Open the stopcock to FAST FLOW while continuously swirling the flask. Watch the live pH and delivered volume."
                elif int(_stopcock_position) == 1:
                    instruction = "Keep swirling. As the endpoint approaches, rotate to DROPWISE delivery so you can stop accurately."
                else:
                    instruction = "Add titrant drop by drop. When a faint pink colour persists after swirling, close the stopcock immediately."
                tip = "You can swirl by selecting the flask. Phenolphthalein changes near pH 8.2."
                step = 13 if primary else 19

    var progress := clampf(float(maxi(step - 1, 0)) / float(total), 0.0, 1.0)
    _hud.set_tutorial_card(title, instruction, tip, progress, "FIELD GUIDE  /  STEP %02d" % step)
    if is_instance_valid(_lab) and _lab.has_method("set_tutorial_target"):
        _lab.call("set_tutorial_target", target)


func _measure_error_for_state() -> float:
    return absf(float(_state.get("last_reading_error_ml", 0.0)))


func _set_objective(message: String) -> void:
    if is_instance_valid(_hud):
        _hud.set_objective(message)
    _sync_tutorial_guide()


func _notice(message: String) -> void:
    if is_instance_valid(_hud):
        _hud.show_notice(message)


func _start_notice_if_clear(message: String) -> void:
    if _notice_cooldown <= 0.0:
        _notice(message)
        _notice_cooldown = 1.5
