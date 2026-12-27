extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")

var _failure_count := 0


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_mission_catalog()
    await _test_application_flow()

    if _failure_count > 0:
        push_error("RIGOR XR smoke tests failed: " + str(_failure_count) + " check(s).")
        quit(1)
        return

    print("RIGOR XR smoke tests: PASS (catalogue, parameter metadata, app boot, all four lab entries, HUD presence, and return).")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failure_count += 1
        push_error(message)


func _test_mission_catalog() -> void:
    var missions: Array = MissionCatalogScript.get_all()
    _check(missions.size() == 4, "Expected exactly four core missions.")

    var seen_ids: Dictionary = {}
    for mission in missions:
        _check(mission.is_valid(), "Mission definition failed validation: " + String(mission.mission_id))
        _check(not seen_ids.has(mission.mission_id), "Duplicate mission ID: " + String(mission.mission_id))
        seen_ids[mission.mission_id] = true

        for parameter: Dictionary in mission.parameters:
            var minimum := float(parameter.get("min", 0.0))
            var maximum := float(parameter.get("max", 0.0))
            var default_value := float(parameter.get("default", minimum))
            _check(maximum > minimum, "Parameter max must exceed min.")
            _check(default_value >= minimum and default_value <= maximum, "Parameter default is outside its range.")
            _check(float(parameter.get("step", 0.0)) > 0.0, "Parameter step must be positive.")

    _check(MissionCatalogScript.get_by_id(&"pendulum") != null, "Pendulum mission lookup failed.")
    _check(MissionCatalogScript.get_by_id(&"beam") != null, "Beam mission lookup failed.")
    _check(MissionCatalogScript.get_by_id(&"reaction_landscape") != null, "Chemistry mission lookup failed.")
    _check(MissionCatalogScript.get_by_id(&"diffusion") != null, "Diffusion mission lookup failed.")
    _check(MissionCatalogScript.get_by_id(&"unknown") == null, "Unknown mission lookup should return null.")


func _test_application_flow() -> void:
    var packed_scene := load("res://scenes/app_root.tscn") as PackedScene
    if packed_scene == null:
        _check(false, "Main application scene could not be loaded.")
        return

    var app := packed_scene.instantiate()
    root.add_child(app)
    await process_frame

    var dashboard: Control = null
    for child in app.get_children():
        if child is CanvasLayer:
            for view in child.get_children():
                if view is Control and view.has_signal("mission_selected"):
                    dashboard = view
                    break
    if dashboard == null:
        _check(false, "Dashboard did not initialise.")
        app.queue_free()
        await process_frame
        return

    var mission_ids: Array[StringName] = [
        &"pendulum",
        &"beam",
        &"reaction_landscape",
        &"diffusion"
    ]
    for mission_id: StringName in mission_ids:
        app.call("_open_mission", mission_id)
        await process_frame

        var lab: Node3D = null
        for child in app.get_children():
            if child is Node3D and child.has_signal("exit_requested"):
                lab = child
                break

        if lab == null:
            _check(false, "Mission did not create a lab: " + String(mission_id))
            continue

        _check(not dashboard.visible, "Dashboard should hide while a mission is open.")
        var signage := lab.get_node_or_null("LabSignage") as Label3D
        _check(signage != null, "Mission signage was not added for " + String(mission_id))
        if signage != null:
            _check(not signage.text.is_empty(), "Mission signage text is empty.")

        var hud_layer: CanvasLayer = null
        for child in lab.get_children():
            if child is CanvasLayer:
                hud_layer = child
                break

        _check(hud_layer != null, "Experiment HUD canvas layer was not created for " + String(mission_id))
        if hud_layer != null:
            _check(hud_layer.get_child_count() == 1, "Experiment HUD root was not attached for " + String(mission_id))

        lab.emit_signal("exit_requested")
        await process_frame
        _check(dashboard.visible, "Returning from " + String(mission_id) + " should reveal the dashboard.")

    app.queue_free()
    await process_frame
