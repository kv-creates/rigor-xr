extends RefCounted
class_name RigorSeparationWorldBuilder
## Procedural, physical-world-only separating-funnel bench. Every control is a
## collision-backed interaction target; visuals are independent of the mission state.

static func build(parent: Node3D) -> Dictionary:
    var refs: Dictionary = {}
    var station := Node3D.new()
    station.name = "SeparatingFunnelStation"
    station.position = Vector3(3.62, 0.0, -2.35)
    parent.add_child(station)

    _build_bench(station)
    _build_separator(station, refs)
    _build_receivers(station, refs)
    _build_controls(station)
    _build_signage(station)
    return refs


static func _build_bench(parent: Node3D) -> void:
    var top := MeshInstance3D.new()
    top.name = "SeparationBenchTop"
    var top_mesh := BoxMesh.new()
    top_mesh.size = Vector3(2.25, 0.13, 1.28)
    top.mesh = top_mesh
    top.position = Vector3(0.0, 0.76, 0.0)
    top.material_override = _material(Color("#263B4B"), 0.42)
    parent.add_child(top)

    for x in [-0.94, 0.94]:
        for z in [-0.49, 0.49]:
            var leg := MeshInstance3D.new()
            var leg_mesh := BoxMesh.new()
            leg_mesh.size = Vector3(0.09, 0.72, 0.09)
            leg.mesh = leg_mesh
            leg.position = Vector3(x, 0.36, z)
            leg.material_override = _material(Color("#536B78"), 0.58)
            parent.add_child(leg)


static func _build_separator(parent: Node3D, refs: Dictionary) -> void:
    var support := Node3D.new()
    support.name = "SeparatorStand"
    support.position = Vector3(-0.18, 0.8125, -0.12)
    parent.add_child(support)

    var base := MeshInstance3D.new()
    base.name = "StandBase"
    var base_mesh := BoxMesh.new()
    base_mesh.size = Vector3(0.62, 0.045, 0.34)
    base.mesh = base_mesh
    base.position.y = 0.035
    base.material_override = _material(Color("#667B89"), 0.36, 0.05)
    support.add_child(base)

    var upright := MeshInstance3D.new()
    var upright_mesh := CylinderMesh.new()
    upright_mesh.top_radius = 0.025
    upright_mesh.bottom_radius = 0.025
    upright_mesh.height = 0.90
    upright.mesh = upright_mesh
    upright.position = Vector3(-0.23, 0.48, 0.0)
    upright.material_override = _material(Color("#AABAC2"), 0.28)
    support.add_child(upright)

    var arm := MeshInstance3D.new()
    var arm_mesh := BoxMesh.new()
    arm_mesh.size = Vector3(0.52, 0.055, 0.06)
    arm.mesh = arm_mesh
    arm.position = Vector3(0.01, 0.84, 0.0)
    arm.material_override = _material(Color("#AABAC2"), 0.28)
    support.add_child(arm)

    var funnel := Node3D.new()
    funnel.name = "SeparatorFunnelVisual"
    funnel.position = Vector3(0.08, 0.45, -0.10)
    support.add_child(funnel)

    var glass := MeshInstance3D.new()
    glass.name = "FunnelGlass"
    var glass_mesh := SphereMesh.new()
    glass_mesh.radius = 0.245
    glass_mesh.height = 0.54
    glass_mesh.radial_segments = 32
    glass_mesh.rings = 18
    glass.mesh = glass_mesh
    glass.scale = Vector3(0.82, 1.0, 0.82)
    glass.material_override = _material(Color(0.80, 0.92, 0.96, 0.20), 0.12, 0.02, true)
    funnel.add_child(glass)

    var neck := MeshInstance3D.new()
    var neck_mesh := CylinderMesh.new()
    neck_mesh.top_radius = 0.055
    neck_mesh.bottom_radius = 0.055
    neck_mesh.height = 0.34
    neck.mesh = neck_mesh
    neck.position.y = 0.36
    neck.material_override = glass.material_override
    funnel.add_child(neck)

    var stopper_visual := MeshInstance3D.new()
    stopper_visual.name = "StopperVisual"
    var stopper_mesh := CylinderMesh.new()
    stopper_mesh.top_radius = 0.085
    stopper_mesh.bottom_radius = 0.052
    stopper_mesh.height = 0.09
    stopper_visual.mesh = stopper_mesh
    stopper_visual.position.y = 0.57
    stopper_visual.material_override = _material(Color("#B68A59"), 0.74)
    funnel.add_child(stopper_visual)

    var water := MeshInstance3D.new()
    water.name = "WaterLowerLayer"
    var water_mesh := CylinderMesh.new()
    water_mesh.top_radius = 0.165
    water_mesh.bottom_radius = 0.105
    water_mesh.height = 0.145
    water.mesh = water_mesh
    water.position.y = -0.105
    water.material_override = _material(Color(0.20, 0.62, 0.90, 0.86), 0.16, 0.08)
    funnel.add_child(water)

    var oil := MeshInstance3D.new()
    oil.name = "OilUpperLayer"
    var oil_mesh := CylinderMesh.new()
    oil_mesh.top_radius = 0.175
    oil_mesh.bottom_radius = 0.165
    oil_mesh.height = 0.13
    oil.mesh = oil_mesh
    oil.position.y = 0.035
    oil.material_override = _material(Color(0.88, 0.57, 0.19, 0.88), 0.22, 0.04)
    funnel.add_child(oil)

    var outlet := MeshInstance3D.new()
    outlet.name = "FunnelOutlet"
    var outlet_mesh := CylinderMesh.new()
    outlet_mesh.top_radius = 0.105
    outlet_mesh.bottom_radius = 0.028
    outlet_mesh.height = 0.22
    outlet.mesh = outlet_mesh
    outlet.position.y = -0.27
    outlet.material_override = glass.material_override
    funnel.add_child(outlet)

    var tap := MeshInstance3D.new()
    tap.name = "SeparatorTap"
    var tap_mesh := CylinderMesh.new()
    tap_mesh.top_radius = 0.028
    tap_mesh.bottom_radius = 0.028
    tap_mesh.height = 0.25
    tap.mesh = tap_mesh
    tap.position.y = -0.31
    tap.material_override = _material(Color("#D8E0E5"), 0.24)
    funnel.add_child(tap)

    var valve_visual := MeshInstance3D.new()
    valve_visual.name = "SeparationValveVisual"
    var valve_mesh := BoxMesh.new()
    valve_mesh.size = Vector3(0.26, 0.045, 0.075)
    valve_visual.mesh = valve_mesh
    valve_visual.position = Vector3(0.0, -0.39, 0.0)
    valve_visual.material_override = _material(Color("#D7A65E"), 0.32, 0.04)
    funnel.add_child(valve_visual)

    refs["funnel"] = funnel
    refs["stopper_visual"] = stopper_visual
    refs["water_layer"] = water
    refs["oil_layer"] = oil
    refs["valve_visual"] = valve_visual
    refs["funnel_glass"] = glass

    # The stopper remains visible after removal instead of disappearing from the procedure.
    var stopper_rest := Node3D.new()
    stopper_rest.name = "RemovedStopperRest"
    stopper_rest.position = Vector3(0.80, 0.87, -0.46)
    parent.add_child(stopper_rest)

    var rest_plug := MeshInstance3D.new()
    rest_plug.name = "StopperRestVisual"
    var rest_plug_mesh := CylinderMesh.new()
    rest_plug_mesh.top_radius = 0.085
    rest_plug_mesh.bottom_radius = 0.052
    rest_plug_mesh.height = 0.09
    rest_plug.mesh = rest_plug_mesh
    rest_plug.position.y = 0.045
    rest_plug.material_override = _material(Color("#B68A59"), 0.74)
    stopper_rest.add_child(rest_plug)

    var rest_label := Label3D.new()
    rest_label.name = "StopperRestLabel"
    rest_label.text = "STOPPER  /  REMOVED"
    rest_label.font_size = 10
    rest_label.pixel_size = 0.0035
    rest_label.position.y = 0.15
    rest_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    rest_label.modulate = Color("#E0EDF2")
    stopper_rest.add_child(rest_label)
    stopper_rest.visible = false
    refs["stopper_rest"] = stopper_rest


static func _build_receivers(parent: Node3D, refs: Dictionary) -> void:
    var water_receiver := _receiver(parent, "AqueousReceiverVisual", Vector3(-0.08, 0.825, -0.29), Color("#2F8FC6"))
    var oil_receiver := _receiver(parent, "OilReceiverVisual", Vector3(0.66, 0.825, 0.31), Color("#C98A35"))
    refs["water_receiver"] = water_receiver
    refs["oil_receiver"] = oil_receiver


static func _receiver(parent: Node3D, node_name: String, position: Vector3, liquid_colour: Color) -> Node3D:
    var node := Node3D.new()
    node.name = node_name
    node.position = position
    parent.add_child(node)

    var glass := MeshInstance3D.new()
    var glass_mesh := CylinderMesh.new()
    glass_mesh.top_radius = 0.16
    glass_mesh.bottom_radius = 0.09
    glass_mesh.height = 0.28
    glass.mesh = glass_mesh
    glass.material_override = _material(Color(0.80, 0.92, 0.96, 0.23), 0.14, 0.01, true)
    glass.position.y = 0.14
    node.add_child(glass)

    var liquid := MeshInstance3D.new()
    liquid.name = "CollectedPhase"
    var liquid_mesh := CylinderMesh.new()
    liquid_mesh.top_radius = 0.125
    liquid_mesh.bottom_radius = 0.075
    liquid_mesh.height = 0.10
    liquid.mesh = liquid_mesh
    liquid.position.y = 0.075
    liquid.material_override = _material(liquid_colour, 0.2, 0.06)
    liquid.visible = false
    node.add_child(liquid)
    return node


static func _build_controls(parent: Node3D) -> void:
    _station(parent, "SeparationPredictionOilTop", "separation_predict_oil_top", "E  /  PREDICT: OIL IS THE UPPER LAYER", Vector3(-0.78, 0.8625, 0.47), Color("#C28A3B"), Vector3(0.35, 0.075, 0.22))
    _station(parent, "SeparationPredictionWaterTop", "separation_predict_water_top", "E  /  PREDICT: WATER IS THE UPPER LAYER", Vector3(-0.36, 0.8625, 0.47), Color("#438DBB"), Vector3(0.35, 0.075, 0.22))
    _station(parent, "SeparationStopper", "separation_secure_stopper", "E  /  SECURE THE FUNNEL STOPPER", Vector3(-0.10, 1.86, -0.10), Color("#AB8055"), Vector3(0.20, 0.13, 0.18))
    _station(parent, "SeparationFunnelGrip", "separation_orient_funnel", "E  /  INVERT THE FUNNEL (HOLD STOPPER)", Vector3(0.34, 1.28, 0.24), Color("#B6CBD4"), Vector3(0.28, 0.22, 0.20))
    _station(parent, "SeparationVentSafe", "separation_vent_away", "E  /  VENT AWAY FROM PEOPLE (INVERTED)", Vector3(-0.48, 1.36, 0.24), Color("#65A88F"), Vector3(0.34, 0.14, 0.22))
    _station(parent, "SeparationVentUnsafe", "separation_vent_toward", "E  /  VENT TOWARD THE OPERATOR  (UNSAFE)", Vector3(0.93, 0.8625, 0.47), Color("#A95F68"), Vector3(0.35, 0.075, 0.22))
    _station(parent, "SeparationSettle", "separation_settle_layers", "E  /  START THE 1.5 s SETTLING INTERVAL", Vector3(0.39, 0.8625, 0.47), Color("#6199A2"), Vector3(0.35, 0.075, 0.22))
    _station(parent, "SeparationRemoveStopper", "separation_remove_stopper", "E  /  REMOVE THE TOP STOPPER AFTER SETTLING", Vector3(0.79, 0.8625, 0.47), Color("#AA8A68"), Vector3(0.28, 0.075, 0.22))
    _station(parent, "SeparationAqueousReceiver", "separation_place_aqueous_receiver", "E  /  CONFIRM THE BLUE AQUEOUS RECEIVER", Vector3(-0.78, 0.8625, 0.70), Color("#367FAF"), Vector3(0.40, 0.075, 0.20))
    var stopcock := _station(parent, "SeparationStopcockHandle", "separation_rotate_stopcock", "E  /  OPEN, WATCH THE INTERFACE, THEN CLOSE THE STOPCOCK", Vector3(-0.10, 0.96, -0.44), Color("#D5A658"), Vector3(0.42, 0.09, 0.20))
    stopcock.set_meta("rigor_marker_y_offset", 0.78)
    _station(parent, "SeparationTransferOil", "separation_transfer_upper_layer", "E  /  TRANSFER THE AMBER UPPER PHASE TO OIL RECEIVER", Vector3(0.25, 0.8625, 0.70), Color("#C28A3B"), Vector3(0.42, 0.075, 0.20))
    _station(parent, "SeparationRestart", "separation_restart", "E  /  RESET THIS STATION", Vector3(0.78, 0.8625, 0.70), Color("#7B8790"), Vector3(0.30, 0.075, 0.20))


static func _build_signage(parent: Node3D) -> void:
    var label := Label3D.new()
    label.name = "SeparationStationTitle"
    label.text = "STATION B  /  LIQUID SEPARATION\nWATER  +  VEGETABLE OIL"
    label.font_size = 17
    label.pixel_size = 0.003
    label.position = Vector3(0.0, 1.75, -0.46)
    label.rotation.y = PI
    label.modulate = Color("#D9EEF3")
    parent.add_child(label)

    var hint := Label3D.new()
    hint.name = "SeparationDensityLabel"
    hint.text = "ρ WATER  0.998 g/mL   /   ρ OIL  0.910 g/mL"
    hint.font_size = 11
    hint.pixel_size = 0.0027
    hint.position = Vector3(0.0, 1.57, -0.46)
    hint.rotation.y = PI
    hint.modulate = Color("#B8D5E0")
    parent.add_child(hint)


static func _station(parent: Node3D, node_name: String, action: String, prompt: String, position: Vector3, tint: Color, size: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = node_name
    body.position = position
    body.collision_layer = 2
    body.collision_mask = 0
    body.add_to_group("rigor_interactable")
    body.set_meta("rigor_station_action", action)
    body.set_meta("rigor_prompt", prompt)
    parent.add_child(body)

    var visual := MeshInstance3D.new()
    visual.name = "WorldProp"
    var mesh := BoxMesh.new()
    mesh.size = size
    visual.mesh = mesh
    visual.material_override = _material(tint, 0.34, 0.035)
    body.add_child(visual)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)

    var text_label := Label3D.new()
    text_label.text = node_name.replace("Separation", "").replace("_", " ").to_upper()
    text_label.font_size = 10
    text_label.pixel_size = 0.004
    text_label.position.y = size.y * 0.5 + 0.09
    text_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    text_label.modulate = Color("#E0EDF2")
    body.add_child(text_label)
    return body


static func _material(colour: Color, roughness: float, emission: float = 0.0, transparent: bool = false) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = colour
    material.roughness = roughness
    material.metallic = 0.035
    if transparent:
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = Color(colour.r, colour.g, colour.b)
        material.emission_energy_multiplier = emission
    return material
