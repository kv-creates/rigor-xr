extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUT_STEP8 := "res://docs/screenshots/gameplay/09-station-b-drainage.png"
const OUT_COMPLETE := "res://docs/screenshots/gameplay/10-station-b-complete.png"


func _initialize() -> void:
	call_deferred("_capture")


func _capture() -> void:
	root.size = Vector2i(1280, 720)
	var packed := load(MAIN_SCENE) as PackedScene
	var game := packed.instantiate() as Node3D
	root.add_child(game)
	current_scene = game
	for _i in range(8):
		await process_frame

	var lab := game.get_node("Lab")
	var mission := lab.get_node("SeparationMission")
	var station := lab.get_node("ExperimentApparatus/SeparatingFunnelStation") as Node3D

	# Camera positioned on the -Z side (normal player view where title reads left-to-right)
	var cam := Camera3D.new()
	cam.fov = 68.0
	game.add_child(cam)
	cam.global_position = station.to_global(Vector3(-0.32, 1.56, -1.70))
	cam.look_at(station.to_global(Vector3(-0.08, 1.64, 0.0)), Vector3.UP)
	cam.current = true

	# Walk straight through Steps 1 -> 8
	var prediction := station.get_node("SeparationPredictionOilTop")
	lab.call("get_interaction_prompt", prediction)
	lab.call("interact_with", prediction)
	mission.call("interact_with", station.get_node("SeparationStopper"))
	mission.call("interact_with", station.get_node("SeparationFunnelGrip"))
	mission.call("interact_with", station.get_node("SeparationVentSafe"))
	mission.call("interact_with", station.get_node("SeparationFunnelGrip"))
	mission.call("interact_with", station.get_node("SeparationSettle"))
	await create_timer(1.7).timeout
	mission.call("interact_with", station.get_node("SeparationRemoveStopper"))
	mission.call("interact_with", station.get_node("SeparationAqueousReceiver"))
	mission.call("interact_with", station.get_node("SeparationStopcockHandle"))
	await create_timer(1.55).timeout
	for _i in range(5):
		await process_frame
	root.get_texture().get_image().save_png(OUT_STEP8)
	print("SAVED ", OUT_STEP8)

	# Close at interface -> Transfer oil -> Complete!
	mission.call("interact_with", station.get_node("SeparationStopcockHandle"))
	mission.call("interact_with", station.get_node("SeparationTransferOil"))
	for _i in range(5):
		await process_frame
	root.get_texture().get_image().save_png(OUT_COMPLETE)
	print("SAVED ", OUT_COMPLETE)

	quit(0)
