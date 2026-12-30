extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUTPUT_DIR := "res://docs/screenshots/gameplay"

var _failed := false
var _mission: Node
var _apparatus: Node


func _initialize() -> void:
    call_deferred("_capture_separation_station")


func _capture_separation_station() -> void:
    root.size = Vector2i(1600, 900)
    var absolute_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
    var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
    if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
        push_error("Could not create screenshot directory: " + error_string(mkdir_error))
        quit(1)
        return

    var packed := load(MAIN_SCENE) as PackedScene
    if packed == null:
        push_error("Main scene did not load for Station B screenshot capture.")
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(6):
        await process_frame

    var lab := game.get_node_or_null("Lab")
    var player := game.get_node_or_null("Player")
    _mission = lab.get_node_or_null("SeparationMission") if lab != null else null
    _apparatus = lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    var hud := lab.get("_hud") as Control if lab != null else null
    var guide_step := hud.get("_tutorial_step") as Label if hud != null else null
    var dashboard_title := hud.get("_title") as Label if hud != null else null
    if player == null or _mission == null or _apparatus == null or guide_step == null or dashboard_title == null:
        push_error("Station B runtime objects were not mounted for screenshot capture.")
        quit(1)
        return

    # The learner is now at Station B, so show Station B's guide rather than
    # leaving Station A's initial goggles instruction on the screen.
    _mission.call("activate_tutorial")
    if not guide_step.text.contains("STATION B  /  STEP 01"):
        _failed = true
        push_error("Station B screenshot guide did not switch to the Station B first step: " + guide_step.text)
    player.call("place_at", Vector3(3.62, 0.0, -4.45), Vector3(0.0, 0.0, 1.0))
    player.call("begin_first_person")
    await _capture("05-separating-funnel-station.png")

    _use("SeparationPredictionOilTop")
    _use("SeparationStopper")
    _use("SeparationFunnelGrip")
    _use("SeparationVentSafe")
    _use("SeparationFunnelGrip")
    _use("SeparationSettle")
    await create_timer(1.7).timeout
    _use("SeparationRemoveStopper")
    _use("SeparationAqueousReceiver")
    _use("SeparationStopcockHandle")
    await create_timer(1.55).timeout
    _use("SeparationStopcockHandle")
    _use("SeparationTransferOil")
    var state: Dictionary = _mission.call("get_state_snapshot")
    if not bool(state.get("completed", false)):
        _failed = true
        push_error("Station B did not complete during screenshot capture.")
    await _capture("06-separated-liquid-phases.png")

    if _failed:
        quit(1)
    else:
        print("SEPARATING-FUNNEL LIVE SCREENSHOTS: PASS (two runtime captures).")
        quit(0)


func _use(node_name: String) -> void:
    var target := _apparatus.get_node_or_null("SeparatingFunnelStation/" + node_name)
    if target == null:
        _failed = true
        push_error("Station B screenshot route missing object: " + node_name)
    else:
        _mission.call("interact_with", target)


func _capture(file_name: String) -> void:
    for frame_index in range(5):
        await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.is_empty() or image.get_width() < 1280 or image.get_height() < 720:
        _failed = true
        push_error("Station B screenshot is empty or below 1280x720: " + file_name)
        return
    var path := ProjectSettings.globalize_path(OUTPUT_DIR.path_join(file_name))
    var error := image.save_png(path)
    if error != OK:
        _failed = true
        push_error("Could not save Station B screenshot: " + error_string(error))
    else:
        print("LIVE_GAMEPLAY_SCREENSHOT ", path, " ", image.get_width(), "x", image.get_height())
