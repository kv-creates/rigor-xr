extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_mission_catalog()
    await _test_application_flow()
    print("RIGOR XR smoke tests: PASS (catalogue, parameters, app boot, mission entry, and return).")
    quit(0)


func _test_mission_catalog() -> void:
    var missions: Array = MissionCatalogScript.get_all()
    assert(missions.size() == 4, "Expected exactly four core missions.")

    var seen_ids: Dictionary = {}
    for mission in missions:
        assert(mission.is_valid(), "Mission definition failed validation: " + String(mission.mission_id))
        assert(not seen_ids.has(mission.mission_id), "Duplicate mission ID: " + String(mission.mission_id))
        seen_ids[mission.mission_id] = true

        for parameter: Dictionary in mission.parameters:
            var minimum := float(parameter.get("min", 0.0))
            var maximum := float(parameter.get("max", 0.0))
            var default_value := float(parameter.get("default", minimum))
            assert(maximum > minimum, "Parameter max must exceed min.")
            assert(default_value >= minimum and default_value <= maximum, "Parameter default is outside its range.")
            assert(float(parameter.get("step", 0.0)) > 0.0, "Parameter step must be positive.")

    assert(MissionCatalogScript.get_by_id(&"pendulum") != null, "Pendulum mission lookup failed.")
    assert(MissionCatalogScript.get_by_id(&"beam") != null, "Beam mission lookup failed.")
    assert(MissionCatalogScript.get_by_id(&"reaction_landscape") != null, "Chemistry mission lookup failed.")
    assert(MissionCatalogScript.get_by_id(&"diffusion") != null, "Diffusion mission lookup failed.")
    assert(MissionCatalogScript.get_by_id(&"unknown") == null, "Unknown mission lookup should return null.")


func _test_application_flow() -> void:
    var packed_scene := load("res://scenes/app_root.tscn") as PackedScene
    assert(packed_scene != null, "Main application scene could not be loaded.")

    var app := packed_scene.instantiate()
    root.add_child(app)
    await process_frame

    var dashboard: Control
    for child in app.get_children():
        if child is CanvasLayer:
            for view in child.get_children():
                if view is Control and view.has_signal("mission_selected"):
                    dashboard = view
                    break
    assert(dashboard != null, "Dashboard did not initialise.")

    app.call("_open_mission", &"pendulum")
    await process_frame

    var lab: Node
    for child in app.get_children():
        if child.has_signal("exit_requested") and child is Node3D:
            lab = child
            break
    assert(lab != null, "Mission did not create a lab environment.")
    assert(not dashboard.visible, "Dashboard should hide while a mission is open.")

    var hud_layer := lab.get_node_or_null("CanvasLayer")
    assert(hud_layer != null, "Experiment HUD canvas layer was not created.")
    assert(hud_layer.get_child_count() == 1, "Experiment HUD root was not attached.")

    lab.emit_signal("exit_requested")
    await process_frame
    assert(dashboard.visible, "Returning from the lab should reveal the dashboard.")

    app.queue_free()
    await process_frame
