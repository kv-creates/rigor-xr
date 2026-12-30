extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"

var _failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error("FAIL  " + message)


func _run() -> void:
	root.size = Vector2i(1440, 900)
	var packed := load(MAIN_SCENE) as PackedScene
	_check(packed != null, "Main scene loads")
	if packed == null:
		quit(1)
		return
	var game := packed.instantiate() as Node3D
	root.add_child(game)
	current_scene = game
	for _i in range(6):
		await process_frame

	var lab := game.get_node_or_null("Lab")
	var mission := lab.get_node_or_null("TitrationMission") if lab != null else null
	var apparatus := lab.get_node_or_null("ExperimentApparatus") if lab != null else null
	var flask := apparatus.get_node_or_null("TitrationFlask") as RigidBody3D if apparatus != null else null
	var anchor := apparatus.get_node_or_null("BuretteFlaskAnchor") as Node3D if apparatus != null else null
	var burette := apparatus.get_node_or_null("BuretteAssembly") as Node3D if apparatus != null else null
	var tip := burette.get_node_or_null("BuretteTip") as MeshInstance3D if burette != null else null
	var indicator := apparatus.get_node_or_null("FlaskPlacementIndicator") as MeshInstance3D if apparatus != null else null
	var player := game.get_node_or_null("Player")

	_check(mission != null and flask != null and anchor != null and tip != null and indicator != null, "Flask, anchor, burette tip and placement indicator exist")
	if mission == null or flask == null or anchor == null or tip == null or indicator == null:
		quit(1)
		return

	# 1. Vertical alignment with burette nozzle and bench surface clearance
	var horiz_offset := Vector2(anchor.global_position.x - tip.global_position.x, anchor.global_position.z - tip.global_position.z).length()
	_check(horiz_offset < 0.005, "Anchor is centered vertically beneath burette tip (dxz=%.4f)" % horiz_offset)
	var tip_bottom_y := tip.global_position.y - 0.06
	var flask_rim_y := anchor.global_position.y + 0.36
	_check(tip_bottom_y > flask_rim_y, "Burette tip bottom (%.3f) clears flask rim (%.3f)" % [tip_bottom_y, flask_rim_y])
	_check(bool(mission.call("is_flask_snapped")) and not indicator.visible, "Flask starts aligned beneath burette with indicator hidden")

	# 2. Chemistry preservation setup
	for nm in ["SafetyGoggles", "LabGloves", "BuretteRinse", "Funnel", "NaOHStockBottle", "Funnel", "TipFlush", "MeniscusReader", "PipetteFiller", "VolumetricPipette", "PhenolphthaleinDropper", "WaterBottle", "WaterQuestionMoles"]:
		mission.call("interact_with", apparatus.get_node(nm))
		if nm == "Funnel":
			await create_timer(0.45).timeout
	var state_before := mission.call("get_state_snapshot") as Dictionary
	var moles_before := float(state_before.get("sample_moles", 0.0))
	var water_before := float(state_before.get("flask_water_ml", 0.0))
	_check(moles_before > 0.0, "Sample HCl moles present before moving flask")

	# 3. Grabbing shows indicator; releasing FAR away does NOT snap
	mission.call("on_flask_grabbed", flask)
	_check(indicator.visible, "Placement indicator appears when flask is grabbed")
	var far_pos := anchor.global_position + Vector3(0.85, 0.04, 0.0)
	flask.freeze = true
	flask.global_position = far_pos
	flask.freeze = false
	var snapped_far := bool(mission.call("on_flask_released", flask, true))
	_check(not snapped_far, "Releasing flask far from anchor does not snap")
	_check(flask.global_position.distance_to(anchor.global_position) > 0.5, "Far flask stays near release position")
	_check(not bool(mission.call("is_flask_aligned_for_titration")), "Titration gate rejects misplaced flask")

	# 4. Open stopcock while misplaced must NOT silently dispense titrant
	mission.call("interact_with", apparatus.get_node("StopcockHandle"))
	var base_before_wait := float((mission.call("get_state_snapshot") as Dictionary).get("trial_actual_base_ml", 0.0))
	for _i in range(15):
		await physics_frame
	var base_after_wait := float((mission.call("get_state_snapshot") as Dictionary).get("trial_actual_base_ml", 0.0))
	_check(is_equal_approx(base_before_wait, base_after_wait), "No titrant dispensed while flask is misplaced")
	# Close stopcock
	mission.call("interact_with", apparatus.get_node("StopcockHandle"))
	mission.call("interact_with", apparatus.get_node("StopcockHandle"))

	# 5. Releasing NEAR anchor snaps cleanly upright and preserves chemistry
	mission.call("on_flask_grabbed", flask)
	flask.freeze = true
	flask.global_position = anchor.global_position + Vector3(0.14, 0.09, -0.10)
	flask.global_rotation = Vector3(0.25, 0.4, -0.2)
	flask.freeze = false
	var snapped_near := bool(mission.call("on_flask_released", flask, true))
	_check(snapped_near, "Releasing flask inside snap zone snaps beneath burette")
	_check(flask.global_position.distance_to(anchor.global_position) < 0.01, "Snapped flask rests at anchor position")
	_check(flask.global_rotation.length() < 0.01, "Snapped flask stands upright")
	_check(not indicator.visible, "Placement indicator hides after successful snap")

	var state_after := mission.call("get_state_snapshot") as Dictionary
	_check(is_equal_approx(float(state_after.get("sample_moles", 0.0)), moles_before), "Moving/snapping flask preserves acid moles")
	_check(is_equal_approx(float(state_after.get("flask_water_ml", 0.0)), water_before), "Moving/snapping flask preserves water volume")

	# 6. Throw release (allow_snap = false) does not force-snap even when close
	mission.call("on_flask_grabbed", flask)
	var snapped_throw := bool(mission.call("on_flask_released", flask, false))
	_check(not snapped_throw, "Throw release skips auto-snap")

	# 7. Snap back and verify swirling still works without losing position
	mission.call("on_flask_released", flask, true)
	mission.call("interact_with", apparatus.get_node("TitrationFlask"))
	for _i in range(6):
		await physics_frame
	_check(flask.global_position.distance_to(anchor.global_position) < 0.08, "Flask remains stable beneath burette after swirling")
	_check(player != null, "Desktop player node exists")

	if _failures == 0:
		print("FLASK PLACEMENT REGRESSION TESTS PASSED")
		quit(0)
	else:
		push_error("FLASK PLACEMENT TESTS FAILED: %d" % _failures)
		quit(1)
