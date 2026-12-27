extends SceneTree

const MissionCatalogScript = preload("res://scripts/catalog/mission_catalog.gd")


func _initialize() -> void:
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

    print("RIGOR XR smoke tests: PASS (4 missions, unique IDs, valid parameter metadata).")
    quit(0)
