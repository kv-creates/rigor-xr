extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const OUTPUT_DIR := "res://docs/screenshots/gameplay"
var _failed := false


func _initialize() -> void:
    call_deferred("_capture_gameplay")


func _capture_gameplay() -> void:
    root.size = Vector2i(1600, 900)
    var absolute_dir := ProjectSettings.globalize_path(OUTPUT_DIR)
    var mkdir_error := DirAccess.make_dir_recursive_absolute(absolute_dir)
    if mkdir_error != OK and mkdir_error != ERR_ALREADY_EXISTS:
        push_error("Could not create gameplay screenshot directory: " + error_string(mkdir_error))
        quit(1)
        return

    var packed := load(MAIN_SCENE) as PackedScene
    if packed == null:
        push_error("Main scene did not load for gameplay capture.")
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    root.add_child(game)
    current_scene = game
    for index in range(5):
        await process_frame

    var player := game.get_node_or_null("Player")
    var lab := game.get_node_or_null("Lab")
    var menu := game.get_node_or_null("ChemistrySystemMenu")
    var hud := lab.get("_hud") as Control if lab != null else null
    if player == null or lab == null or menu == null or hud == null:
        push_error("Main gameplay screenshot could not resolve the live Chemistry nodes.")
        quit(1)
        return

    menu.call("show_tutorial")
    await _capture("00-field-brief.png")
    menu.call("_dismiss_tutorial")
    await process_frame

    var rise := lab.find_child("Predict_RISE", true, false)
    if rise == null:
        push_error("Prediction station was missing during screenshot capture.")
        quit(1)
        return
    lab.call("interact_with", rise)
    var beaker := lab.find_child("ChemistryPrepBeaker", true, false) as RigidBody3D
    if beaker != null:
        player.call("_grab_body", beaker)
        player.call("_release_held_body", false)
    var sample := beaker.find_child("ChemistrySenseSample", true, false) if beaker != null else null
    if sample != null:
        sample.call("interact_waft")
    await _settle()
    await _capture("01-prediction-and-bench.png")

    hud.call("_on_run_experiment")
    await _settle()
    var result: Dictionary = lab.get("_last_result")
    if str(result.get("status", "")) != "ok":
        push_error("Chemistry model did not produce a result for the runtime capture.")
        quit(1)
        return
    await _capture("02-reaction-evidence.png")

    hud.call("_show_mastery_question")
    var questions: Array = hud.get("_assessment_questions")
    if questions.size() != 4:
        push_error("Expected the 4-stage Chemistry Field Check.")
        quit(1)
        return
    for index in range(3):
        var question: Dictionary = questions[index]
        hud.call("_on_mastery_answer", int(question.get("answer", -1)), str(question.get("feedback", "")))
    await _settle()
    await _capture("03-transfer-1700k.png")

    var transfer: Dictionary = questions[3]
    hud.call("_on_mastery_answer", int(transfer.get("answer", -1)), str(transfer.get("feedback", "")))
    await _settle()
    if not bool(lab.get("_chemistry_powered")):
        push_error("The Chemistry relay was not powered after completing the transfer case.")
        quit(1)
        return
    await _capture("04-power-restored.png")

    if _failed:
        quit(1)
    else:
        print("FINAL GAMEPLAY SCREENSHOTS: PASS (5 images captured from the live main scene).")
        quit(0)


func _settle() -> void:
    for index in range(5):
        await process_frame
    await RenderingServer.frame_post_draw


func _capture(file_name: String) -> void:
    await _settle()
    var image := root.get_texture().get_image()
    if image == null or image.is_empty():
        _failed = true
        push_error("Runtime screenshot returned an empty image: " + file_name)
        return
    if image.get_width() < 1280 or image.get_height() < 720:
        _failed = true
        push_error("Runtime screenshot dimensions are below the 1280x720 acceptance gate: " + file_name)
        return
    var path := ProjectSettings.globalize_path(OUTPUT_DIR.path_join(file_name))
    var error := image.save_png(path)
    if error != OK:
        _failed = true
        push_error("Could not save live gameplay screenshot " + path + ": " + error_string(error))
    else:
        print("LIVE_GAMEPLAY_SCREENSHOT ", path, " ", image.get_width(), "x", image.get_height())
