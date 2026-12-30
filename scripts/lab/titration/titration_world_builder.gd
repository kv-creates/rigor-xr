extends RefCounted
class_name RigorTitrationWorldBuilder
## Builds tactile 3D laboratory props. Each action target is a physics body in the room.

static func build(parent: Node3D) -> Dictionary:
    var refs: Dictionary = {}
    _build_burette(parent, refs)
    _build_flask(parent, refs)

    _station(parent, "SafetyGoggles", "wear_goggles", "E  /  PUT ON SAFETY GOGGLES", Vector3(-2.25, 1.00, 0.12), Color("#3F91B7"), Vector3(0.34, 0.16, 0.24))
    _station(parent, "LabGloves", "wear_gloves", "E  /  PUT ON LAB GLOVES", Vector3(-1.78, 1.00, 0.12), Color("#58A5A0"), Vector3(0.34, 0.16, 0.24))
    _station(parent, "BuretteRinse", "rinse_burette", "E  /  RINSE THE BURETTE WITH NaOH", Vector3(-1.33, 1.00, 0.12), Color("#5B9BBA"), Vector3(0.25, 0.20, 0.22))
    refs["funnel"] = _station(parent, "Funnel", "insert_funnel", "PLACE FUNNEL IN BURETTE", Vector3(-0.86, 0.97, 0.12), Color("#B1D9E2"), Vector3(0.22, 0.22, 0.22), "cylinder", true, 0.18)
    _station(parent, "NaOHStockBottle", "fill_burette", "E  /  FILL FROM 0.100 mol/L NaOH STOCK", Vector3(-0.35, 1.03, 0.12), Color("#7BA6C4"), Vector3(0.24, 0.34, 0.24), "cylinder", true, 0.35)
    # Seat TipFlush and StopcockHandle above CentralIslandTop (Y = 0.86) so HandReachRay hits them cleanly.
    _station(parent, "TipFlush", "flush_bubble", "E  /  FLUSH THE TIP UNTIL THE AIR BUBBLE IS GONE", Vector3(-0.56, 0.93, 0.30), Color("#78C8D6"), Vector3(0.22, 0.14, 0.16))
    _station(parent, "MeniscusReader", "read_meniscus", "E  /  READ THE MENISCUS AT EYE LEVEL", Vector3(-0.78, 1.66, -0.12), Color("#F1C779"), Vector3(0.20, 0.10, 0.18))

    _station(parent, "PipetteFiller", "collect_pipette_filler", "E  /  TAKE THE PIPETTE FILLER", Vector3(0.55, 0.96, 0.12), Color("#5C91B7"), Vector3(0.22, 0.20, 0.22), "cylinder", true, 0.16)
    _station(parent, "VolumetricPipette", "pipette_sample", "E  /  DELIVER 25.0 mL OF UNKNOWN HCl", Vector3(0.92, 1.10, 0.22), Color("#B5D4DA"), Vector3(0.12, 0.48, 0.12), "cylinder", true, 0.12)
    _station(parent, "PhenolphthaleinDropper", "add_indicator", "E  /  ADD PHENOLPHTHALEIN", Vector3(1.08, 1.01, -0.06), Color("#C17DAB"), Vector3(0.16, 0.30, 0.16), "cylinder", true, 0.14)
    _station(parent, "FlaskRinseTap", "rinse_flask", "E  /  RINSE THE FLASK WITH DISTILLED WATER", Vector3(-1.08, 0.96, 0.32), Color("#5EA5BB"), Vector3(0.22, 0.20, 0.22))
    _station(parent, "WaterBottle", "add_flask_water", "E  /  ADD WATER TO THE FLASK  ·  THEN EXPLAIN WHY TITRE IS UNCHANGED", Vector3(0.70, 1.03, 0.30), Color("#70B8D0"), Vector3(0.18, 0.34, 0.18), "cylinder", true, 0.24)
    refs["stopcock"] = _station(parent, "StopcockHandle", "stopcock_rotate", "E  /  ROTATE THE STOPCOCK: FAST → DROPWISE → CLOSED", Vector3(-0.78, 0.95, 0.38), Color("#E1B36A"), Vector3(0.30, 0.10, 0.12))
    _station(parent, "PrepareNextTrial", "prepare_repeat", "E  /  PREPARE A CLEAN FLASK FOR THE NEXT TITRE", Vector3(-0.92, 0.95, -0.32), Color("#9DB9A3"), Vector3(0.24, 0.18, 0.22))

    _station(parent, "WaterQuestionMoles", "answer_water_moles", "E  /  WATER DILUTES; IT DOES NOT REMOVE HCl MOLES", Vector3(0.32, 0.94, -0.34), Color("#4DAD8E"), Vector3(0.48, 0.16, 0.18))
    _station(parent, "WaterQuestionVolume", "answer_water_volume", "E  /  WATER NEUTRALISES THE ACID", Vector3(0.88, 0.94, -0.34), Color("#AE7777"), Vector3(0.48, 0.16, 0.18))

    _station(parent, "RepairRobot", "repair_diagnose", "E  /  ASK THE OFFLINE REPAIR ROBOT TO DIAGNOSE YOUR TECHNIQUE", Vector3(-3.25, 0.95, 2.15), Color("#8DB6BB"), Vector3(0.42, 0.55, 0.36), "cylinder")
    _station(parent, "TransferBottle", "start_transfer", "E  /  START THE UNSEEN TRANSFER TITRATION", Vector3(3.80, 0.98, 1.34), Color("#B29B6C"), Vector3(0.28, 0.38, 0.24), "cylinder")
    _station(parent, "TeacherClipboard", "export_report", "E  /  EXPORT THE TEACHER TECHNIQUE REPORT", Vector3(0.92, 0.871, 3.68), Color("#D1B77C"), Vector3(0.34, 0.10, 0.28))

    _station(parent, "AcidWasteBin", "dispose_acid_waste", "E  /  SORT UNUSED ACID INTO ACID WASTE", Vector3(-3.20, 0.55, -1.65), Color("#D19A61"), Vector3(0.48, 0.42, 0.42))
    _station(parent, "BaseWasteBin", "dispose_base_waste", "E  /  SORT NaOH / FLUSH WASTE INTO BASE WASTE", Vector3(-2.55, 0.55, -1.65), Color("#78A9C4"), Vector3(0.48, 0.42, 0.42))
    _station(parent, "NeutralWasteBin", "dispose_neutral_waste", "E  /  SORT THE TITRATION MIXTURE INTO NEUTRALISED WASTE", Vector3(-1.90, 0.55, -1.65), Color("#75B39A"), Vector3(0.48, 0.42, 0.42))
    _station(parent, "GlasswareCleaningSink", "clean_glassware", "E  /  CLEAN AND RETURN ALL GLASSWARE", Vector3(-1.20, 0.60, -1.65), Color("#73A9BC"), Vector3(0.50, 0.28, 0.42))

    _build_keypad(parent, refs)
    var meniscus := Node3D.new()
    meniscus.name = "MeniscusEyeLine"
    meniscus.position = Vector3(-0.78, 1.66, -0.12)
    parent.add_child(meniscus)
    refs["meniscus"] = meniscus
    return refs


static func _build_burette(parent: Node3D, refs: Dictionary) -> void:
    var rig := Node3D.new()
    rig.name = "BuretteAssembly"
    rig.position = Vector3(-0.78, 0.90, 0.12)
    parent.add_child(rig)

    var tube := MeshInstance3D.new()
    tube.name = "BuretteGlass"
    var glass := CylinderMesh.new()
    glass.top_radius = 0.055
    glass.bottom_radius = 0.055
    glass.height = 0.94
    tube.mesh = glass
    tube.position.y = 0.95
    tube.material_override = _material(Color(0.78, 0.91, 0.95, 0.26), 0.18, 0.05)
    rig.add_child(tube)

    var liquid := MeshInstance3D.new()
    liquid.name = "BuretteLiquid"
    var liquid_mesh := CylinderMesh.new()
    liquid_mesh.top_radius = 0.043
    liquid_mesh.bottom_radius = 0.043
    liquid_mesh.height = 0.84
    liquid.mesh = liquid_mesh
    liquid.position.y = 0.90
    liquid.visible = false
    liquid.material_override = _material(Color("#77B6D6"), 0.24, 0.08)
    rig.add_child(liquid)

    for index in range(11):
        var mark := MeshInstance3D.new()
        var mark_mesh := BoxMesh.new()
        mark_mesh.size = Vector3(0.11 if index % 5 == 0 else 0.065, 0.008, 0.012)
        mark.mesh = mark_mesh
        mark.position = Vector3(0.075, 0.54 + float(index) * 0.078, 0.0)
        mark.material_override = _material(Color("#DFEAF0"), 0.7)
        rig.add_child(mark)

    var tip := MeshInstance3D.new()
    tip.name = "BuretteTip"
    var tip_mesh := CylinderMesh.new()
    tip_mesh.top_radius = 0.024
    tip_mesh.bottom_radius = 0.006
    tip_mesh.height = 0.12
    tip.mesh = tip_mesh
    # Bottom of tip sits at local y = 0.38 -> world Y = 1.28, cleanly above flask rim (1.22).
    tip.position.y = 0.44
    tip.material_override = _material(Color("#D1E1E8"), 0.22)
    rig.add_child(tip)

    var anchor := Marker3D.new()
    anchor.name = "BuretteFlaskAnchor"
    anchor.position = Vector3(-0.78, 0.865, 0.12)
    parent.add_child(anchor)

    var indicator := MeshInstance3D.new()
    indicator.name = "FlaskPlacementIndicator"
    var ring_mesh := TorusMesh.new()
    ring_mesh.inner_radius = 0.155
    ring_mesh.outer_radius = 0.190
    indicator.mesh = ring_mesh
    indicator.scale = Vector3(1.0, 0.22, 1.0)
    indicator.position = Vector3(-0.78, 0.882, 0.12)
    indicator.visible = false
    var ring_mat := StandardMaterial3D.new()
    ring_mat.albedo_color = Color(0.24, 0.82, 0.94, 0.68)
    ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    ring_mat.emission_enabled = true
    ring_mat.emission = Color(0.24, 0.82, 0.94)
    ring_mat.emission_energy_multiplier = 0.55
    ring_mat.roughness = 0.25
    ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    indicator.material_override = ring_mat
    parent.add_child(indicator)

    refs["burette_liquid"] = liquid
    refs["burette_liquid_base_y"] = liquid.position.y - liquid_mesh.height * 0.5
    refs["burette_rig"] = rig
    refs["flask_anchor"] = anchor
    refs["flask_indicator"] = indicator


static func _build_flask(parent: Node3D, refs: Dictionary) -> void:
    var flask := RigidBody3D.new()
    flask.name = "TitrationFlask"
    # Spawn directly beneath the burette tip on CentralIslandTop (Y = 0.86) with collision base at local y = 0.0.
    flask.position = Vector3(-0.78, 0.865, 0.12)
    flask.mass = 0.42
    flask.gravity_scale = 1.0
    flask.linear_damp = 0.35
    flask.angular_damp = 1.8
    flask.continuous_cd = true
    flask.freeze = false
    flask.collision_layer = 4
    flask.collision_mask = 5
    flask.add_to_group("rigor_interactable")
    flask.add_to_group("rigor_grabbable")
    flask.set_meta("rigor_station_action", "swirl_flask")
    flask.set_meta("rigor_prompt", "E  /  SWIRL THE TITRATION FLASK")
    parent.add_child(flask)

    var collision := CollisionShape3D.new()
    var shape := CylinderShape3D.new()
    shape.radius = 0.15
    shape.height = 0.36
    collision.shape = shape
    collision.position.y = 0.18
    flask.add_child(collision)

    var glass := MeshInstance3D.new()
    glass.name = "FlaskGlass"
    var glass_mesh := CylinderMesh.new()
    glass_mesh.top_radius = 0.15
    glass_mesh.bottom_radius = 0.075
    glass_mesh.height = 0.32
    glass.mesh = glass_mesh
    glass.position.y = 0.16
    glass.material_override = _material(Color(0.78, 0.91, 0.95, 0.20), 0.16, 0.03)
    flask.add_child(glass)

    var liquid := MeshInstance3D.new()
    liquid.name = "FlaskLiquid"
    var liquid_mesh := CylinderMesh.new()
    liquid_mesh.top_radius = 0.105
    liquid_mesh.bottom_radius = 0.138
    liquid_mesh.height = 0.14
    liquid.mesh = liquid_mesh
    liquid.position.y = 0.08
    liquid.visible = false
    var liquid_mat := _material(Color(0.74, 0.88, 0.95, 0.78), 0.18, 0.0)
    liquid_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    liquid.material_override = liquid_mat
    flask.add_child(liquid)

    refs["flask"] = flask
    refs["flask_liquid"] = liquid


static func _build_keypad(parent: Node3D, refs: Dictionary) -> void:
    var board := Node3D.new()
    board.name = "BenchKeypad"
    # Seated flush on HeroBenchTop (X in [1.81, 2.69], Y = 0.86, Z in [-1.75, 0.65]).
    board.position = Vector3(2.14, 0.89, 0.39)
    parent.add_child(board)

    var backing := MeshInstance3D.new()
    var backing_mesh := BoxMesh.new()
    backing_mesh.size = Vector3(0.62, 0.06, 0.48)
    backing.mesh = backing_mesh
    backing.material_override = _material(Color("#172C3E"), 0.34)
    board.add_child(backing)

    var display := Label3D.new()
    display.name = "KeypadDisplay"
    display.text = "HCl  /  — mol/L"
    display.font_size = 14
    display.pixel_size = 0.0055
    display.position = Vector3(0.0, 0.09, -0.21)
    display.modulate = Color("#A8E9D8")
    board.add_child(display)
    refs["keypad_display"] = display

    var keys := ["7", "8", "9", "4", "5", "6", "1", "2", "3", "0", ".", "ENTER"]
    for index in range(keys.size()):
        var key: String = str(keys[index])
        var x := float(index % 3) * 0.17 - 0.17
        var z := float(index / 3) * 0.085 - 0.13
        var action: String = "keypad_enter" if key == "ENTER" else "keypad_decimal" if key == "." else "keypad_digit_" + key
        var key_node_name: String = "Key_decimal" if key == "." else "Key_" + key
        var target := _station(board, key_node_name, action, "E  /  " + key, Vector3(x, 0.055, z), Color("#4B7892") if key != "ENTER" else Color("#4A9A7D"), Vector3(0.14, 0.045, 0.07))
        target.set_meta("rigor_key_value", key)
    _station(board, "Key_Clear", "keypad_clear", "E  /  CLEAR", Vector3(0.0, 0.055, 0.195), Color("#A56F6F"), Vector3(0.24, 0.045, 0.065))


static func _station(parent: Node3D, node_name: String, action: String, prompt: String, position: Vector3, tint: Color, size: Vector3, shape_kind: String = "box", grabbable: bool = false, mass: float = 0.25) -> CollisionObject3D:
    var body: CollisionObject3D
    if grabbable:
        var rigid := RigidBody3D.new()
        rigid.mass = mass
        rigid.continuous_cd = true
        rigid.linear_damp = 1.0
        rigid.angular_damp = 3.0
        body = rigid
        body.collision_layer = 4
        body.collision_mask = 5
        body.add_to_group("rigor_grabbable")
    else:
        var stationary := StaticBody3D.new()
        body = stationary
        body.collision_layer = 2
        body.collision_mask = 0

    body.name = node_name
    body.position = position
    body.add_to_group("rigor_interactable")
    body.set_meta("rigor_station_action", action)
    body.set_meta("rigor_prompt", prompt)
    parent.add_child(body)

    var mesh_instance := MeshInstance3D.new()
    mesh_instance.name = "WorldProp"
    if shape_kind == "cylinder":
        var cylinder_mesh := CylinderMesh.new()
        cylinder_mesh.top_radius = minf(size.x, size.z) * 0.5
        cylinder_mesh.bottom_radius = cylinder_mesh.top_radius
        cylinder_mesh.height = size.y
        mesh_instance.mesh = cylinder_mesh
    else:
        var box_mesh := BoxMesh.new()
        box_mesh.size = size
        mesh_instance.mesh = box_mesh
    mesh_instance.material_override = _material(tint, 0.36, 0.04)
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    if shape_kind == "cylinder":
        var cylinder_shape := CylinderShape3D.new()
        cylinder_shape.radius = minf(size.x, size.z) * 0.5
        cylinder_shape.height = size.y
        collision.shape = cylinder_shape
    else:
        var box := BoxShape3D.new()
        box.size = size
        collision.shape = box
    body.add_child(collision)
    if body is RigidBody3D:
        # Instruments are anchored at their authored bench positions until a learner
        # deliberately picks them up. This prevents start-of-scene drift and falls.
        (body as RigidBody3D).freeze = true
        (body as RigidBody3D).sleeping = true

    var label := Label3D.new()
    label.text = node_name.replace("_", " ").to_upper()
    label.font_size = 10
    label.pixel_size = 0.0045
    label.modulate = Color("#DCEAF0")
    label.position.y = size.y * 0.5 + 0.11
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    body.add_child(label)
    return body

static func _material(colour: Color, roughness: float, emission: float = 0.0) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = colour
    material.roughness = roughness
    material.metallic = 0.06
    if emission > 0.0:
        material.emission_enabled = true
        material.emission = colour
        material.emission_energy_multiplier = emission
    return material
