extends SceneTree

const MAIN_SCENE := "res://scenes/main.tscn"
const ProgressScript = preload("res://scripts/core/learning_progress.gd")

var _failures := 0
var _counts := {
    "prediction": 0,
    "run_started": 0,
    "run_completed": 0,
    "explanation": 0,
    "transfer_pass": 0,
    "hint_requested": 0,
    "hint_provided": 0,
    "technique": 0,
    "restored": 0
}


func _initialize() -> void:
    call_deferred("_run_full_playthrough")


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)


func _run_full_playthrough() -> void:
    root.size = Vector2i(1440, 900)
    var packed := load(MAIN_SCENE) as PackedScene
    _check(packed != null, "main scene resource loads")
    if packed == null:
        quit(1)
        return
    var game := packed.instantiate() as Node3D
    _check(game != null, "chemistry game root instantiates")
    if game == null:
        quit(1)
        return
    root.add_child(game)
    current_scene = game
    for frame_index in range(4):
        await process_frame

    var bus := root.get_node_or_null("GameSignals")
    _check(bus != null, "shared GameSignals autoload is active")
    if bus == null:
        quit(1)
        return
    bus.prediction_committed.connect(func(_mission: StringName, _prediction: Dictionary) -> void: _counts["prediction"] += 1)
    bus.experiment_run_started.connect(func(_id: int, _mission: StringName, _parameters: Dictionary) -> void: _counts["run_started"] += 1)
    bus.experiment_run_completed.connect(func(_id: int, _mission: StringName, _result: Dictionary) -> void: _counts["run_completed"] += 1)
    bus.explanation_step_completed.connect(func(_step: StringName, _answer: StringName, _correct: bool, _evidence: Dictionary) -> void: _counts["explanation"] += 1)
    bus.transfer_case_completed.connect(func(_temperature: float, passed: bool, _evidence: Dictionary) -> void:
        if passed:
            _counts["transfer_pass"] += 1
    )
    bus.misconception_hint_requested.connect(func(_id: StringName, _context: Dictionary) -> void: _counts["hint_requested"] += 1)
    bus.misconception_hint_provided.connect(func(_id: StringName, _message: String) -> void: _counts["hint_provided"] += 1)
    bus.technique_observed.connect(func(_id: StringName, _quality: StringName, _evidence: Dictionary) -> void: _counts["technique"] += 1)
    bus.power_restored.connect(func(_evidence: Dictionary) -> void: _counts["restored"] += 1)

    var player := game.get_node_or_null("Player") as CharacterBody3D
    var lab := game.get_node_or_null("Lab")
    var menu := game.get_node_or_null("ChemistrySystemMenu")
    var hud := lab.get("_hud") as Control if lab != null else null
    _check(player != null and lab != null and hud != null and menu != null, "player, chemistry lab, HUD and system menu are wired")
    if player == null or lab == null or hud == null or menu == null:
        quit(1)
        return

    if bool(menu.get("_tutorial_open")):
        menu.call("_dismiss_tutorial")
    else:
        player.call("begin_first_person")
    await process_frame
    _check(bool(player.get("_control_enabled")), "tutorial dismissal hands input control to the player")

    var antigravity_room := lab.find_child("AfterhoursFurnishedChemistryRoom", true, false)
    _check(antigravity_room != null, "Antigravity furnished Chemistry GLB is loaded into the live lab")
    var beaker := lab.find_child("ChemistryPrepBeaker", true, false) as RigidBody3D
    var sample := beaker.find_child("ChemistrySenseSample", true, false) if beaker != null else null
    _check(beaker != null and sample != null, "SenseSample is attached to the actual preparation beaker, not a floating placeholder")

    var prediction_switch := lab.find_child("Predict_RISE", true, false)
    _check(prediction_switch != null, "physical RISE prediction switch exists")
    if prediction_switch != null:
        lab.call("interact_with", prediction_switch)
    await process_frame
    _check(_counts["prediction"] == 1, "physical prediction station commits a prediction on the shared bus")

    if beaker != null:
        var original_beaker_parent := beaker.get_parent()
        player.call("_grab_body", beaker)
        _check(beaker.get_parent() == player.get("_camera"), "desktop glove grabs the real physics beaker")
        player.call("_release_held_body", false)
        _check(beaker.get_parent() == original_beaker_parent, "desktop glove releases the beaker back into the apparatus")
    if sample != null:
        sample.call("interact_waft")
    await process_frame
    _check(_counts["technique"] >= 1, "safe waft gesture is recorded as a technique")
    _check(bool(sample.get("dangerous_to_sniff")) if sample != null else false, "sample is explicitly marked unsafe to sniff directly")

    hud.call("_on_run_experiment")
    for frame_index in range(3):
        await process_frame
    var lab_result: Dictionary = lab.get("_last_result")
    _check(str(lab_result.get("status", "")) == "ok", "Arrhenius model runs through the real HUD-to-lab signal path")
    _check(_counts["run_started"] == 1 and _counts["run_completed"] == 1, "experiment lifecycle start and completion events are emitted")
    var field_check_button := hud.get("_assessment_toggle_button") as Button
    _check(field_check_button != null and not field_check_button.disabled, "successful model run unlocks the Field Check")

    hud.call("_show_mastery_question")
    var questions: Array = hud.get("_assessment_questions")
    _check(questions.size() == 4, "Field Check contains three explanation steps and the 1700 K transfer case")
    if questions.size() != 4:
        quit(1)
        return

    var first_question: Dictionary = questions[0]
    hud.call("_on_mastery_answer", 1, str(first_question.get("feedback", "")))
    _check(not str(hud.get("_last_patch_hint")).is_empty(), "wrong answer opens an offline misconception hint")
    _check(_counts["hint_requested"] == 1 and _counts["hint_provided"] == 1, "PATCH hint request and response events are emitted")

    for question_index in range(questions.size()):
        var question: Dictionary = questions[question_index]
        var correct_index := int(question.get("answer", -1))
        hud.call("_on_mastery_answer", correct_index, str(question.get("feedback", "")))
    await process_frame
    _check(bool(hud.get("_assessment_complete")), "all explanation and transfer questions complete")
    _check(_counts["transfer_pass"] == 1, "unseen 1700 K transfer case is passed as an extrapolation boundary")
    _check(_counts["explanation"] >= 5, "explanation events include the rejected misconception attempt and correct answers")
    _check(_counts["restored"] == 1, "power restoration event fires once")

    var saved := ProgressScript.get_record(&"reaction_landscape")
    _check(bool(saved.get("completed", false)) and float(saved.get("mastery_score", 0.0)) >= 1.0, "mastery evidence persists locally")
    _check(bool(lab.get("_chemistry_powered")), "physical Chemistry relay enters the powered state")

    var report: Dictionary = ProgressScript.export_teacher_report()
    _check(bool(report.get("ok", false)), "teacher CSV and HTML report export succeeds")
    _check(FileAccess.file_exists(str(report.get("csv_path", ""))) and FileAccess.file_exists(str(report.get("html_path", ""))), "both teacher report files exist on disk")

    menu.call("_set_setting", "captions", false)
    var sense_manager := root.get_node_or_null("SenseManager")
    _check(sense_manager != null and not bool(sense_manager.call("get_captions_enabled")), "captions setting is applied to SenseManager")
    menu.call("_set_setting", "captions", true)
    menu.call("_set_setting", "seated_mode", true)
    var player_camera := player.get("_camera") as Camera3D
    _check(player_camera != null and is_equal_approx(player_camera.position.y, 1.24), "seated mode lowers the desktop eye point and updates player geometry")
    menu.call("_set_setting", "seated_mode", false)
    menu.call("toggle_pause")
    _check(paused, "pause menu freezes pausable world nodes")
    menu.call("toggle_pause")
    _check(not paused, "resume restores world processing")

    _check(_counts["restored"] == 1 and ProgressScript.get_completed_count() >= 1, "saved state survives the gameplay and report flow")
    print("FULL_PLAYTHROUGH_COUNTS ", JSON.stringify(_counts))

    game.call("_restart_session")
    for frame_index in range(6):
        await process_frame
    var restarted := current_scene as Node3D
    _check(restarted != null and restarted != game, "restart action reloads the Chemistry main scene")
    _check(restarted != null and restarted.get_node_or_null("Lab") != null and restarted.get_node_or_null("Player") != null, "restarted scene boots back into a playable Chemistry lab")
    if _failures > 0:
        push_error("Full playthrough failed with " + str(_failures) + " assertion(s).")
        quit(1)
    else:
        print("FULL PLAYTHROUGH: PASS")
        quit(0)
