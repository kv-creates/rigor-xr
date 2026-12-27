extends SceneTree

const AppScene = preload("res://scenes/app_root.tscn")
const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const MISSION_IDS: Array[StringName] = [&"pendulum", &"beam", &"reaction_landscape", &"diffusion", &"climate_co2", &"earthquake_catalog", &"openflume_piv", &"exoplanet_population", &"battery_ocv"]

var _output_dir := ""
var _capture_failures := 0


func _initialize() -> void:
    call_deferred("_run_capture_suite")


func _run_capture_suite() -> void:
    root.size = Vector2i(1440, 900)
    _output_dir = ProjectSettings.globalize_path("res://artifacts/app-screenshots")
    DirAccess.make_dir_recursive_absolute(_output_dir)

    var app := AppScene.instantiate()
    root.add_child(app)
    await process_frame
    await process_frame
    await RenderingServer.frame_post_draw
    _capture("00-dashboard")

    for mission_id: StringName in MISSION_IDS:
        app.call("_open_mission", mission_id)
        await process_frame
        await process_frame
        var lab := app.get("_active_lab") as Node3D
        if lab == null:
            _capture_failures += 1
            push_error("Screenshot capture could not open mission: " + String(mission_id))
            continue
        var mission := MissionCatalogScript.get_by_id(mission_id)
        var parameters: Dictionary = {}
        for parameter: Dictionary in mission.parameters:
            parameters[str(parameter.id)] = float(parameter.default)
        lab.call("_on_prediction_locked", mission_id, {"statement": "Screenshot validation hypothesis; this is not a scientific observation."})
        lab.call("_on_run_requested", mission_id, parameters)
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
    print("RIGOR XR screenshot capture: PASS (dashboard plus nine mission workspaces).")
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