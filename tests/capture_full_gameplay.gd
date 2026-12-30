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

    await _capture("00-mystery-bottle-lab.png")
    _use(mission, apparatus, "SafetyGoggles")
    _use(mission, apparatus, "LabGloves")
    _use(mission, apparatus, "BuretteRinse")
    _use(mission, apparatus, "Funnel")
    await _settle_motion()
    _use(mission, apparatus, "NaOHStockBottle")
    _use(mission, apparatus, "Funnel")
    await _settle_motion()
    _use(mission, apparatus, "TipFlush")
    _use(mission, apparatus, "MeniscusReader")
    await _capture("01-burette-preparation.png")

    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "WaterBottle")
    _use(mission, apparatus, "WaterQuestionMoles")
    _use(mission, apparatus, "TitrationFlask")
    await _settle_motion()
    await _capture("02-prepared-aliquot.png")

    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 19.80)
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 1.25)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")
    await _capture("03-pink-endpoint.png")

    _use(mission, apparatus, "PrepareNextTrial")
    _use(mission, apparatus, "FlaskRinseTap")
    _use(mission, apparatus, "PipetteFiller")
    _use(mission, apparatus, "VolumetricPipette")
    _use(mission, apparatus, "PhenolphthaleinDropper")
    _use(mission, apparatus, "MeniscusReader")
    _use(mission, apparatus, "WaterBottle")
    _use(mission, apparatus, "WaterQuestionMoles")
    _use(mission, apparatus, "TitrationFlask")
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "StopcockHandle")
    mission.call("_deliver_titrant", 21.05)
    _use(mission, apparatus, "StopcockHandle")
    _use(mission, apparatus, "MeniscusReader")
    _enter_keypad(mission, apparatus, "0.0842")
    await _capture("04-power-restored.png")

    if _failed:
        quit(1)
    else:
        print("MYSTERY BOTTLE LIVE SCREENSHOTS: PASS (five images captured from the running Godot scene).")
        quit(0)


func _use(mission: Node, apparatus: Node, node_path: String) -> void:
    var target := apparatus.get_node_or_null(node_path)
    if target == null:
        _failed = true
        push_error("Screenshot route missing world node: " + node_path)
        return
    mission.call("interact_with", target)


func _enter_keypad(mission: Node, apparatus: Node, value: String) -> void:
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
            mission.call("interact_with", key)
    var enter := keypad.get_node_or_null("Key_ENTER")
    if enter == null:
        _failed = true
        push_error("Screenshot route is missing keypad ENTER.")
    else:
        mission.call("interact_with", enter)


func _settle_motion() -> void:
    for _frame in range(28):
        await process_frame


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
