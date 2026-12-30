extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUTPUT_DIR := "res://docs/screenshots/gameplay"

var _failed := false


func _initialize() -> void:
    call_deferred("_capture_live_gameplay")


func _capture_live_gameplay() -> void:
    root.size = Vector2i(1600, 900)
    var absolute_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
    var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
    if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
        push_error("Could not create live gameplay screenshot directory: " + error_string(mkdir_error))
        quit(1)
        return

    var packed := load(MAIN_SCENE) as PackedScene
    if packed == null:
        push_error("Main scene did not load for runtime gameplay capture.")
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(6):
        await process_frame

    var player := game.get_node_or_null("Player")
    var lab := game.get_node_or_null("Lab")
    var mission := lab.get_node_or_null("TitrationMission") if lab != null else null
    var apparatus := lab.get_node_or_null("ExperimentApparatus") if lab != null else null
    if player == null or lab == null or mission == null or apparatus == null:
        push_error("Live screenshot capture could not resolve the player, lab, mission and apparatus.")
        quit(1)
        return
    player.call("begin_first_person")
    player.call("place_at", Vector3(0.0, 0.0, -1.55), Vector3(0.0, 0.0, 1.0))
    var capture_camera := player.call("get_camera") as Camera3D
    if capture_camera != null:
        capture_camera.rotation.x = deg_to_rad(-18.0)

    lab.call("set_tutorial_target", "")
    await _capture("00-mystery-bottle-lab.png")
    _use(lab, apparatus, "SafetyGoggles")
    _use(lab, apparatus, "LabGloves")
    _use(lab, apparatus, "BuretteRinse")
    var funnel := apparatus.get_node("Funnel") as RigidBody3D
    _use(lab, apparatus, "Funnel")
    var seated := await _wait_for_funnel_motion(mission, funnel, "remove_funnel")
    if not seated:
        quit(1)
        return
    _use(lab, apparatus, "NaOHStockBottle")
    _use(lab, apparatus, "Funnel")
    var returned := await _wait_for_funnel_motion(mission, funnel, "insert_funnel")
    if not returned:
        quit(1)
        return
    _use(lab, apparatus, "TipFlush")
    _use(lab, apparatus, "MeniscusReader")
    var preparation_state: Dictionary = mission.call("get_state_snapshot")
    if bool(preparation_state.get("funnel_inserted", true)) or not bool(preparation_state.get("start_reading_taken", false)) or float(preparation_state.get("bubble_remaining_ml", 1.0)) > 0.001:
        _failed = true
        push_error("Burette-preparation capture blocked: funnel, tip bubble or initial reading is in the wrong state.")
        quit(1)
        return
    mission.call("_sync_tutorial_guide")
    lab.call("set_tutorial_target", "")
    await _capture("01-burette-preparation.png")

    _use(lab, apparatus, "PipetteFiller")
    _use(lab, apparatus, "VolumetricPipette")
    _use(lab, apparatus, "PhenolphthaleinDropper")
    _use(lab, apparatus, "WaterBottle")
    _use(lab, apparatus, "WaterQuestionMoles")
    _use(lab, apparatus, "TitrationFlask")
    await _settle_motion()
    var aliquot_state: Dictionary = mission.call("get_state_snapshot")
    if not bool(aliquot_state.get("sample_in_flask", false)) or not bool(aliquot_state.get("water_question_correct", false)):
        _failed = true
        push_error("Prepared-aliquot capture blocked: sample or dilution explanation is incomplete.")
        quit(1)
        return
    mission.call("_sync_tutorial_guide")
    lab.call("set_tutorial_target", "")
    await _capture("02-prepared-aliquot.png")

    _use(lab, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 19.80)
    _use(lab, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 1.25)
    _use(lab, apparatus, "StopcockHandle")
    _use(lab, apparatus, "MeniscusReader")
    var endpoint_state: Dictionary = mission.call("get_state_snapshot")
    if not bool(endpoint_state.get("indicator_pink", false)) or not bool(endpoint_state.get("end_reading_taken", false)):
        _failed = true
        push_error("Endpoint capture blocked: persistent pink endpoint or final meniscus is missing.")
        quit(1)
        return
    mission.call("_sync_tutorial_guide")
    lab.call("set_tutorial_target", "")
    await _capture("03-pink-endpoint.png")

    _use(lab, apparatus, "PrepareNextTrial")
    _use(lab, apparatus, "FlaskRinseTap")
    _use(lab, apparatus, "PipetteFiller")
    _use(lab, apparatus, "VolumetricPipette")
    _use(lab, apparatus, "PhenolphthaleinDropper")
    _use(lab, apparatus, "MeniscusReader")
    _use(lab, apparatus, "WaterBottle")
    _use(lab, apparatus, "WaterQuestionMoles")
    _use(lab, apparatus, "TitrationFlask")
    _use(lab, apparatus, "StopcockHandle")
    _use(lab, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 21.05)
    _use(lab, apparatus, "StopcockHandle")
    _use(lab, apparatus, "MeniscusReader")
    _enter_keypad(lab, apparatus, "0.0842")
    var result_state: Dictionary = mission.call("get_state_snapshot")
    if not bool(result_state.get("main_result_ok", false)) or not bool(lab.get("_chemistry_powered")):
        _failed = true
        push_error("Power-restored capture blocked: the accepted concentration is not recorded.")
        quit(1)
        return
    mission.call("_sync_tutorial_guide")
    lab.call("set_tutorial_target", "")
    await _capture("04-power-restored.png")

    if _failed:
        quit(1)
    else:
        print("MYSTERY BOTTLE LIVE SCREENSHOTS: PASS (five images captured from the running Godot scene).")
        quit(0)


func _use(lab: Node, apparatus: Node, node_path: String) -> void:
    var target := apparatus.get_node_or_null(node_path)
    if target == null:
        _failed = true
        push_error("Screenshot route missing world node: " + node_path)
        return
    # Drive the same prompt-resolution and interaction router used by the player.
    lab.call("get_interaction_prompt", target)
    lab.call("interact_with", target)


func _enter_keypad(lab: Node, apparatus: Node, value: String) -> void:
    var keypad := apparatus.get_node_or_null("BenchKeypad")
    if keypad == null:
        _failed = true
        push_error("Screenshot route is missing BenchKeypad.")
        return
    for character in value:
        var key_name := "Key_decimal" if character == "." else "Key_" + character
        var key := keypad.get_node_or_null(key_name)
        if key == null:
            _failed = true
            push_error("Screenshot route is missing keypad key " + character)
        else:
            lab.call("get_interaction_prompt", key)
            lab.call("interact_with", key)
    var enter := keypad.get_node_or_null("Key_ENTER")
    if enter == null:
        _failed = true
        push_error("Screenshot route is missing keypad ENTER.")
    else:
        lab.call("get_interaction_prompt", enter)
        lab.call("interact_with", enter)


func _wait_for_funnel_motion(mission: Node, funnel: RigidBody3D, expected_action: String) -> bool:
    for frame_index in range(120):
        await process_frame
        var moving := bool(mission.get("_funnel_motion_active"))
        var action := str(funnel.get_meta("rigor_station_action", ""))
        if not moving and action == expected_action:
            return true
    _failed = true
    push_error("Funnel did not finish moving into the expected state: " + expected_action)
    return false


func _settle_motion() -> void:
    await create_timer(0.52).timeout


func _capture(file_name: String) -> void:
    for frame_index in range(18):
        await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        _failed = true
        push_error("Runtime screenshot is empty: " + file_name)
        return
    if image.get_width() < 1280 or image.get_height() < 720:
        _failed = true
        push_error("Screenshot resolution below 1280x720: " + file_name)
        return
    var path := ProjectSettings.globalize_path(OUTPUT_DIR.path_join(file_name))
    var error := image.save_png(path)
    if error != OK:
        _failed = true
        push_error("Could not save live screenshot " + path + ": " + error_string(error))
    else:
        print("LIVE_GAMEPLAY_SCREENSHOT ", path, " ", image.get_width(), "x", image.get_height())
