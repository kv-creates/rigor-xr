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
    # The ten-world directory is already presented on the launch dashboard.
    # Continue from the campus into the individual first-person lab captures.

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
        if mission_id == &"reaction_landscape":
            # Screenshot-only framing from the front side of the apparatus labels.
            # This does not change the mission spawn used during gameplay.
            var player := app.get("_player") as Node3D
            if player == null:
                _capture_failures += 1
                push_error("Chemistry screenshot capture could not find the first-person player.")
                continue

            var camera_local := Vector3(-1.8, 0.0, 3.35)
            var target_local := Vector3(0.8, 1.40, -0.30)
            var facing_local := target_local - camera_local
            var facing_world := (lab.global_transform.basis * Vector3(facing_local.x, 0.0, facing_local.z)).normalized()
            player.call("place_at", lab.to_global(camera_local), facing_world)
            var player_camera := player.call("get_camera") as Camera3D
            if player_camera != null:
                player_camera.fov = 76.0
                player_camera.rotation.x = -0.10
                player.set("_pitch", -0.10)
            await process_frame
            await process_frame

            # Chemistry is the only world that requires an explicit physical
            # RISE / FALL / SAME commitment before the model can run.
            var rise_switch := lab.get_node_or_null("ExperimentApparatus/ReactionPredictionPad/Predict_RISE") as Area3D
            if rise_switch == null:
                _capture_failures += 1
                push_error("Chemistry screenshot capture could not find the physical RISE switch.")
                continue
            lab.call("interact_with", rise_switch)
            await process_frame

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
