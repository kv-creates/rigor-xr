extends SceneTree

const AppScene = preload("res://scenes/app_root.tscn")
const MISSION_IDS: Array[StringName] = [&"monsoon_city", &"beam", &"pendulum", &"diffusion", &"reaction_landscape", &"climate_co2", &"earthquake_catalog", &"openflume_piv", &"exoplanet_population", &"battery_ocv"]

var _output_dir := ""
var _capture_failures := 0


func _init() -> void:
    call_deferred("_run_capture_suite")


func _run_capture_suite() -> void:
    root.size = Vector2i(1440, 900)
    var requested_output_dir := OS.get_environment("RIGOR_XR_SCREENSHOT_DIR")
    _output_dir = requested_output_dir if not requested_output_dir.is_empty() else ProjectSettings.globalize_path("res://artifacts/app-screenshots")
    DirAccess.make_dir_recursive_absolute(_output_dir)

    var app := AppScene.instantiate()
    root.add_child(app)
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    _capture("00-expedition-dashboard")
    app.call("_toggle_directory")
    await process_frame
    await RenderingServer.frame_post_draw
    _capture("01-research-campus")
    app.call("_toggle_directory")
    await process_frame
    await RenderingServer.frame_post_draw
    _capture("02-mission-directory")
    app.call("_toggle_directory")
    await process_frame

    for mission_id: StringName in MISSION_IDS:
        app.call("_open_mission", mission_id)
        await process_frame
        await process_frame
        var lab := app.get("_active_lab") as Node3D
        if lab == null:
            _capture_failures += 1
            push_error("Screenshot capture could not open mission: " + String(mission_id))
            continue
        var hud := lab.get("_hud") as RigorExperimentHUD
        if hud == null:
            _capture_failures += 1
            push_error("Screenshot capture could not find HUD: " + String(mission_id))
            continue
        # Run directly from the mission's instrument state; gameplay does not
        # require typing or locking a prediction before the model can respond.
        hud.call("_on_run_experiment")
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw
        _capture("mission-" + String(mission_id))
        lab.emit_signal("exit_requested")
        await process_frame
        await process_frame

    app.queue_free()
    await process_frame
    if _capture_failures > 0:
        push_error("RIGOR XR screenshot capture failed: " + str(_capture_failures) + " image(s) were not created.")
        quit(1)
        return
    print("RIGOR XR screenshot capture: PASS (spatial learning dashboard, immersive campus and ten first-person science worlds).")
    quit(0)


func _capture(filename: String) -> void:
    var viewport_texture := root.get_texture()
    if viewport_texture == null:
        _capture_failures += 1
        push_error("Root viewport texture is unavailable for " + filename)
        return
    var image := viewport_texture.get_image()
    if image == null or image.is_empty():
        _capture_failures += 1
        push_error("Could not capture rendered viewport for " + filename)
        return
    var path := _output_dir.path_join(filename + ".png")
    var error := image.save_png(path)
    if error != OK:
        _capture_failures += 1
        push_error("Could not save screenshot " + path + ": " + error_string(error))
        return
    print("SCREENSHOT " + path + "  " + str(image.get_width()) + "x" + str(image.get_height()))
