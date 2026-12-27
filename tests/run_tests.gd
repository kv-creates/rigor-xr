extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")
const ScienceAdapterScript = preload("res://scripts/science/science_adapter.gd")
const CapsuleManagerScript = preload("res://scripts/core/capsule_manager.gd")
const DATASET_PATH := "res://data/experimental/pendulum/len1_cond1_1.csv"

var _failure_count := 0


func _initialize() -> void:
    call_deferred("_run_suite")


func _run_suite() -> void:
    _test_mission_catalog()
    _test_science_models()
    _test_experimental_dataset()
    _test_capsule_contract()
    await _test_application_flow()
    if _failure_count > 0:
        push_error("RIGOR XR tests failed: " + str(_failure_count) + " check(s).")
        quit(1)
        return
    print("RIGOR XR tests: PASS (catalogue, four scientific models, 6,000-row source dataset, blind capsule file round-trip, app boot, four mission entries, HUD and result rendering, and return navigation).")
    quit(0)


func _check(condition: bool, message: String) -> void:
    if not condition:
        _failure_count += 1
        push_error(message)


func _near(actual: float, expected: float, tolerance: float, message: String) -> void:
    _check(absf(actual - expected) <= tolerance, message + " | actual=" + str(actual) + " expected=" + str(expected))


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


func _test_science_models() -> void:
    var science := ScienceAdapterScript.new() as RigorScienceAdapter
    var pendulum_parameters := {"length_m": 1.0, "initial_angle_deg": 5.0, "gravity_m_s2": 9.80665}
    var pendulum := science.run_experiment(&"pendulum", pendulum_parameters)
    _check(pendulum.status == "ok", "Pendulum model should complete.")
    _near(float(pendulum.metrics.finite_amplitude_period_s), 2.006, 0.002, "Pendulum period should approach small-angle limit.")
    _check(pendulum.series[0].points.size() == 361, "Pendulum RK4 trajectory should have 361 points.")
    var pendulum_repeat := science.run_experiment(&"pendulum", pendulum_parameters)
    _near(float(pendulum_repeat.metrics.finite_amplitude_period_s), float(pendulum.metrics.finite_amplitude_period_s), 1e-12, "Pendulum model must be deterministic.")

    var beam := science.run_experiment(&"beam", {"span_m": 2.0, "load_n": 1000.0, "youngs_modulus_gpa": 200.0, "second_moment_m4": 0.0000667})
    _check(beam.status == "ok", "Beam model should complete.")
    var beam_expected := 1000.0 * pow(2.0, 3.0) / (48.0 * 200e9 * 0.0000667) * 1000.0
    _near(float(beam.metrics.midspan_deflection_mm), beam_expected, 1e-10, "Beam formula must match Euler-Bernoulli reference.")

    var chemistry := science.run_experiment(&"reaction_landscape", {"temperature_k": 1500.0})
    _check(chemistry.status == "ok", "NIST-backed reaction kinetics model should complete.")
    var chemistry_expected := 1.26e-10 * exp(-58700.0 / (8.314462618 * 1500.0))
    _near(float(chemistry.metrics.rate_constant_cm3_molecule_s), chemistry_expected, 1e-22, "Arrhenius rate must match the NIST source expression.")
    _check(chemistry.reference_series.points.size() == 26, "NIST reference series should contain the published tabulated temperature points.")
    _check(str(chemistry.reference_series.label).contains("NIST"), "Chemistry reference trace must retain source attribution.")

    var diffusion := science.run_experiment(&"diffusion", {"diffusivity_m2_s": 0.0000000001, "domain_length_m": 0.0002, "initial_concentration": 1.0, "elapsed_s": 10.0})
    _check(diffusion.status == "ok", "Diffusion model should complete.")
    _near(float(diffusion.metrics.initial_mean_concentration_relative), 0.5, 1e-12, "No-flux diffusion mean must remain conserved.")
    _check(diffusion.series[0].points.size() == 101, "Diffusion profile should expose 101 spatial samples.")

    var invalid := science.run_experiment(&"beam", {"span_m": -1.0})
    _check(invalid.status == "error", "Invalid physical parameters must be rejected.")
    var unknown := science.run_experiment(&"unknown", {})
    _check(unknown.status == "error", "Unknown mission IDs must be rejected.")
    var non_finite := science.run_experiment(&"pendulum", {"length_m": INF, "initial_angle_deg": 20.0, "gravity_m_s2": 9.81})
    _check(non_finite.status == "error", "Non-finite inputs must be rejected.")


func _test_experimental_dataset() -> void:
    _check(FileAccess.file_exists(DATASET_PATH), "Bundled experimental sensor dataset is missing.")
    var file := FileAccess.open(DATASET_PATH, FileAccess.READ)
    if file == null:
        _check(false, "Could not open experimental sensor dataset.")
        return
    var line_count := 0
    var peak_count := 0
    while not file.eof_reached():
        var line := file.get_line().strip_edges()
        if line.is_empty():
            continue
        line_count += 1
        if line_count > 1:
            var columns := line.split(",")
            if columns.size() >= 4 and columns[3] == "1":
                peak_count += 1
    file.close()
    _check(line_count == 6001, "Expected header plus exactly 6,000 measured rows; got " + str(line_count))
    _check(peak_count == 115, "Unexpected measured peak-marker count; got " + str(peak_count))


func _test_capsule_contract() -> void:
    var protocol := CapsuleManagerScript.build_blind_protocol(&"pendulum", {"length_m": 0.5, "initial_angle_deg": 20.0, "gravity_m_s2": 9.81})
    _check(not protocol.has("prediction") and not protocol.has("result"), "Blind protocol must not leak original prediction or result.")
    _check(bool(CapsuleManagerScript.validate_protocol(protocol).ok), "A valid blind protocol should validate.")
    var invalid := protocol.duplicate(true)
    invalid["mission_id"] = "not-a-mission"
    _check(not bool(CapsuleManagerScript.validate_protocol(invalid).ok), "Unknown mission IDs must fail capsule validation.")
    var non_numeric := protocol.duplicate(true)
    non_numeric["parameters"]["length_m"] = "0.5"
    _check(not bool(CapsuleManagerScript.validate_protocol(non_numeric).ok), "Non-numeric capsule parameters must fail.")

    var path := "user://rigor_capsule_test.json"
    var saved := CapsuleManagerScript.save_protocol(path, protocol)
    _check(bool(saved.ok), "Blind capsule should save to local user storage.")
    var loaded := CapsuleManagerScript.load_protocol(path)
    _check(bool(loaded.ok), "Saved blind capsule should round-trip through JSON.")
    if bool(loaded.ok):
        _check(loaded.protocol.mission_id == "pendulum", "Capsule round-trip should preserve mission ID.")
        _check(loaded.protocol.parameters == protocol.parameters, "Capsule round-trip should preserve parameter values.")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

    var reference := {"metrics": {"period_s": 1.0, "delta_percent": 2.0}}
    var replica := {"metrics": {"period_s": 1.01, "delta_percent": 2.01}}
    var comparison := CapsuleManagerScript.compare_results(reference, replica, 0.02)
    _check(bool(comparison.ok) and bool(comparison.within_tolerance), "Independent replication metrics should compare within 2% tolerance.")


func _test_application_flow() -> void:
    var packed_scene := load("res://scenes/app_root.tscn") as PackedScene
    if packed_scene == null:
        _check(false, "Main application scene could not be loaded.")
        return
    var app := packed_scene.instantiate()
    root.add_child(app)
    await process_frame
    var xr_origin := app.get_node_or_null("PersistentXROrigin") as XROrigin3D
    _check(xr_origin != null, "Persistent OpenXR origin must be created.")
    var xr_screen: Node3D = xr_origin.get_node_or_null("XRWorldSpaceInterface") if xr_origin != null else null
    _check(xr_screen != null, "World-space XR interface panel must be created.")
    var xr_viewport: SubViewport = xr_screen.get_node_or_null("Viewport") as SubViewport if xr_screen != null else null
    _check(xr_viewport != null, "World-space UI SubViewport must be created.")
    if xr_screen != null:
        var screen_mesh := xr_screen.get_node_or_null("ScreenMesh") as MeshInstance3D
        _check(screen_mesh != null, "World-space UI screen mesh must be present.")
        if screen_mesh != null and screen_mesh.mesh is QuadMesh:
            _near((screen_mesh.mesh as QuadMesh).size.x, 1.6, 1e-6, "XR UI panel width should preserve the side-mounted layout.")
        _check(xr_screen.position.x < -0.5, "XR UI panel should sit to the left of the apparatus, not occlude it.")
    if xr_origin != null:
        var left_pointer := xr_origin.get_node_or_null("LeftHand/UIFunctionPointer") as RigorXRUIPointer
        var right_pointer := xr_origin.get_node_or_null("RightHand/UIFunctionPointer") as RigorXRUIPointer
        _check(left_pointer != null, "Left controller laser pointer must be attached.")
        _check(right_pointer != null, "Right controller laser pointer must be attached.")
        if left_pointer != null:
            _check(left_pointer.get_node_or_null("UIRay") is RayCast3D, "Left pointer must include a raycast.")
        if right_pointer != null:
            _check(right_pointer.get_node_or_null("UIRay") is RayCast3D, "Right pointer must include a raycast.")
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

    var mission_ids: Array[StringName] = [&"pendulum", &"beam", &"reaction_landscape", &"diffusion"]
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
        _check(lab.get_node_or_null("LabSignage") != null, "Mission signage missing for " + String(mission_id))
        var hud: RigorExperimentHUD = null
        for child in lab.get_children():
            if child is CanvasLayer:
                for view in child.get_children():
                    if view is RigorExperimentHUD:
                        hud = view
        _check(hud != null, "Experiment HUD missing for " + String(mission_id))
        if hud != null:
            var capsule_picker := lab.get("_file_dialog") as FileDialog
            _check(capsule_picker != null, "Capsule file picker should be created for every mission.")
            if capsule_picker != null:
                _check(capsule_picker.get_parent() == hud, "Capsule file picker should be embedded inside the HUD for desktop and XR modes.")
        if hud != null:
            var defaults: Dictionary = {}
            for parameter: Dictionary in MissionCatalogScript.get_by_id(mission_id).parameters:
                defaults[str(parameter.id)] = float(parameter.default)
            lab.call("_on_prediction_locked", mission_id, {"statement": "automated test prediction"})
            lab.call("_on_run_requested", mission_id, defaults)
            await process_frame
            _check(not hud.get("_result_label").text.is_empty(), "Result summary should render for " + String(mission_id))
            _check(hud.get("_chart") != null, "Result chart should be attached for " + String(mission_id))
            if xr_viewport != null:
                lab.call("set_xr_mode", true, xr_viewport)
                _check(hud.get_parent() == xr_viewport, "Experiment HUD should reparent to the 3D XR viewport.")
                lab.call("set_xr_mode", false, xr_viewport)
                _check(hud.get_parent() is CanvasLayer, "Experiment HUD should return to the desktop canvas layer.")
        lab.emit_signal("exit_requested")
        await process_frame
        _check(dashboard.visible, "Returning from " + String(mission_id) + " should reveal dashboard.")
    app.queue_free()
    await process_frame
