extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUT_ALIGNED := "res://docs/screenshots/gameplay/07-flask-aligned.png"
const OUT_INDICATOR := "res://docs/screenshots/gameplay/08-flask-placement-indicator.png"


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load(MAIN_SCENE) as PackedScene
	var game := packed.instantiate() as Node3D
	root.add_child(game)
	current_scene = game
	for _i in range(10):
		await process_frame

	var lab := game.get_node("Lab")
	var mission := lab.get_node("TitrationMission")
	var apparatus := lab.get_node("ExperimentApparatus")
	var flask := apparatus.get_node("TitrationFlask") as RigidBody3D

	# Bring up sample + indicator + water + titration pink endpoint for clarity
	for nm in ["SafetyGoggles", "LabGloves", "BuretteRinse", "Funnel", "NaOHStockBottle", "Funnel", "TipFlush", "MeniscusReader", "PipetteFiller", "VolumetricPipette", "PhenolphthaleinDropper", "WaterBottle", "WaterQuestionMoles"]:
		mission.call("interact_with", apparatus.get_node(nm))
		if nm == "Funnel":
			await create_timer(0.45).timeout
	mission.call("_deliver_titrant", 21.05)
	# Keep the evidence frame focused on the apparatus; the Field Guide remains visible.
	lab.call("set_tutorial_target", "")

	# Frame close-up camera looking straight at the burette tip and flask alignment
	var cam := Camera3D.new()
	cam.fov = 52.0
	game.add_child(cam)
	cam.global_position = Vector3(-0.78, 1.38, 1.18)
	cam.look_at(Vector3(-0.78, 1.15, 0.12), Vector3.UP)
	cam.current = true
	for _i in range(6):
		await process_frame
	root.get_texture().get_image().save_png(OUT_ALIGNED)
	print("SAVED ", OUT_ALIGNED)

	# Also capture the snap indicator while flask is held near the anchor
	mission.call("on_flask_grabbed", flask)
	flask.freeze = true
	flask.global_position = (mission.call("get_flask_anchor_global_position") as Vector3) + Vector3(0.20, 0.08, 0.0)
	for _i in range(6):
		await process_frame
	root.get_texture().get_image().save_png(OUT_INDICATOR)
	print("SAVED ", OUT_INDICATOR)

	quit(0)
