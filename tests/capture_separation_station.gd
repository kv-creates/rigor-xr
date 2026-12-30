extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUTPUT_DIR := "res://docs/screenshots/gameplay"

var _failed := false
var _lab: Node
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

    _lab = game.get_node_or_null("Lab")
    var player := game.get_node_or_null("Player")
    _mission = _lab.get_node_or_null("SeparationMission") if _lab != null else null
    _apparatus = _lab.get_node_or_null("ExperimentApparatus") if _lab != null else null
    if player == null or _mission == null or _apparatus == null:
        push_error("Station B runtime objects were not mounted for screenshot capture.")
        quit(1)
        return

    player.call("place_at", Vector3(3.62, 0.0, -4.45), Vector3(0.0, 0.0, 1.0))
    player.call("begin_first_person")
    var prediction := _apparatus.get_node("SeparatingFunnelStation/SeparationPredictionOilTop")
    _lab.call("get_interaction_prompt", prediction)
    _mission.call("_sync_tutorial_guide")
    _lab.call("set_tutorial_target", "")
    await _capture("05-separating-funnel-station.png")

    _lab.call("interact_with", prediction)
    _use("SeparationStopper")
    _use("SeparationFunnelGrip")
    _use("SeparationVentSafe")
    _use("SeparationFunnelGrip")
    _use("SeparationSettle")
    var settled := await _wait_for_state("settled", 240)
    if not settled:
        _fail("Station B phases did not settle before the screenshot timeout.")
        quit(1)
        return

    _use("SeparationRemoveStopper")
    _use("SeparationAqueousReceiver")
    _use("SeparationStopcockHandle")

    # Wait for the actual phase boundary; do not use a fixed drain delay.
    var interface_reached := await _wait_for_state("interface_at_tap", 360)
    var state: Dictionary = _mission.call("get_state_snapshot")
    if not interface_reached or bool(state.get("interface_overrun", false)):
        _fail("Station B did not reach the stopcock boundary cleanly.")
        quit(1)
        return

    _mission.call("_sync_tutorial_guide")
    _lab.call("set_tutorial_target", "")
    await _capture("06-station-b-interface-at-tap.png")

    # Close immediately after recording the interface-at-tap evidence frame.
    _use("SeparationStopcockHandle")
    state = _mission.call("get_state_snapshot")
    if not bool(state.get("aqueous_collected", false)) or bool(state.get("interface_overrun", false)):
        _fail("The lower aqueous phase was not collected cleanly at the boundary.")
        quit(1)
        return

    _use("SeparationTransferOil")
    state = _mission.call("get_state_snapshot")
    if not bool(state.get("completed", false)):
        _fail("Station B did not complete after transferring the upper oil phase.")
        quit(1)
        return
    _mission.call("_sync_tutorial_guide")
    _lab.call("set_tutorial_target", "")
    await _capture("07-separated-liquid-phases.png")

    if _failed:
        quit(1)
    else:
        print("SEPARATING-FUNNEL LIVE SCREENSHOTS: PASS (three state-verified runtime captures).")
        quit(0)


func _use(node_name: String) -> void:
    var target := _apparatus.get_node_or_null("SeparatingFunnelStation/" + node_name)
    if target == null:
        _fail("Station B screenshot route missing object: " + node_name)
        return
    _lab.call("get_interaction_prompt", target)
    _lab.call("interact_with", target)


func _wait_for_state(state_key: String, max_frames: int) -> bool:
    for frame_index in range(max_frames):
        var state: Dictionary = _mission.call("get_state_snapshot")
        if bool(state.get(state_key, false)):
            return true
        await process_frame
    return false


func _fail(message: String) -> void:
    _failed = true
    push_error(message)


func _capture(file_name: String) -> void:
    for frame_index in range(2):
        await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.is_empty() or image.get_width() < 1280 or image.get_height() < 720:
        _fail("Station B screenshot is empty or below 1280x720: " + file_name)
        return
    var path := ProjectSettings.globalize_path(OUTPUT_DIR.path_join(file_name))
    var error := image.save_png(path)
    if error != OK:
        _fail("Could not save Station B screenshot: " + error_string(error))
    else:
        print("LIVE_GAMEPLAY_SCREENSHOT ", path, " ", image.get_width(), "x", image.get_height())
