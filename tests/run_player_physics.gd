extends Node
## Regression coverage for grounded first-person movement and physically constrained props.

const PlayerScript = preload("res://scripts/player/first_person_controller.gd")

var _failures := 0


var _finished := false


func _ready() -> void:
    call_deferred("_run")
    call_deferred("_watchdog")


func _watchdog() -> void:
    await get_tree().create_timer(30.0).timeout
    if not _finished:
        push_error("Player physics regression timed out before completion.")
        get_tree().quit(1)


func _run() -> void:
    var world := Node3D.new()
    world.name = "PlayerPhysicsTestWorld"
    get_tree().root.add_child(world)

    var floor_body := StaticBody3D.new()
    floor_body.name = "TestFloor"
    floor_body.collision_layer = 1
    floor_body.collision_mask = 5
    floor_body.position.y = -0.10
    var floor_collision := CollisionShape3D.new()
    var floor_shape := BoxShape3D.new()
    floor_shape.size = Vector3(18.0, 0.20, 18.0)
    floor_collision.shape = floor_shape
    floor_body.add_child(floor_collision)
    world.add_child(floor_body)

    var player := PlayerScript.new() as CharacterBody3D
    player.name = "Player"
    world.add_child(player)
    player.call("place_at", Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, -1.0))
    var hands_root := player.get_node("FirstPersonCamera/HandsMotionRoot") as Node3D
    _check(hands_root != null and hands_root.get_node_or_null("LeftReachHand") != null and hands_root.get_node_or_null("RightReachHand") != null, "Both first-person glove hands are mounted in the camera view")
    _check(InputMap.has_action("rigor_throw"), "The desktop throw action is registered")

    for _frame in range(4):
        await get_tree().physics_frame

    _check(player.is_on_floor(), "Player capsule settles on the walkable floor")
    _check(float(player.get("walk_speed")) <= 2.8 and float(player.get("sprint_speed")) <= 4.0, "Desktop and headset movement use a calmer walking pace")
    _check(float(player.get("camera_bob_amount")) <= 0.005, "Camera bob stays subtle to reduce motion discomfort")
    _check(player.collision_mask == 5, "Player collides with world and movable props, not interaction-only controls")
    var hand_reach_ray := player.get_node("FirstPersonCamera/HandReachRay") as RayCast3D
    _check(hand_reach_ray.collision_mask == 7, "Interaction ray respects world occlusion while detecting props and controls")
    player.call("end_first_person")
    _check(player.collision_layer == 0 and player.collision_mask == 0, "Hidden desktop capsule is non-physical in XR mode")
    player.call("begin_first_person")
    _check(player.collision_layer == 1 and player.collision_mask == 5, "Desktop collision layers restore when leaving XR mode")

    Input.action_press("rigor_move_forward")
    for _frame in range(90):
        await get_tree().process_frame
    Input.action_release("rigor_move_forward")
    var moved_z := player.global_position.z
    _check(moved_z < 1.4, "Forward input moves the player with grounded acceleration (z=%.3f, speed=%.3f)" % [moved_z, Vector2(player.velocity.x, player.velocity.z).length()])

    for _frame in range(48):
        await get_tree().process_frame
    var residual_speed := Vector2(player.velocity.x, player.velocity.z).length()
    _check(residual_speed < 0.18, "Braking removes residual movement without prolonged ice-like sliding")

    var prop := RigidBody3D.new()
    prop.name = "MovableTestBeaker"
    prop.mass = 0.45
    prop.collision_layer = 4
    prop.collision_mask = 5
    prop.add_to_group("rigor_grabbable")
    var prop_collision := CollisionShape3D.new()
    var prop_shape := SphereShape3D.new()
    prop_shape.radius = 0.12
    prop_collision.shape = prop_shape
    prop.add_child(prop_collision)
    world.add_child(prop)
    prop.global_position = Vector3(0.0, 1.36, player.global_position.z - 1.35)

    for _frame in range(3):
        await get_tree().process_frame

    var original_parent := prop.get_parent()
    var original_gravity := prop.gravity_scale
    var original_layer := prop.collision_layer
    var original_mask := prop.collision_mask
    var interacted: Array = []
    player.connect("interact_requested", func(target: Object) -> void: interacted.append(target))
    player.call("_use_hand", prop, false)
    _check(interacted.size() == 1 and interacted[0] == prop, "E-style use dispatches the flask interaction")
    _check(player.get("_held_body") == null, "Using a grabbable flask does not silently pick it up")

    player.call("_grab_body", prop)

    _check(prop.get_parent() == original_parent, "Grabbed prop remains in the physical world hierarchy")
    _check(not prop.freeze, "Grabbed prop remains a live rigid body rather than a frozen camera child")
    _check(prop.collision_layer == original_layer and prop.collision_mask == original_mask, "Grabbed prop retains its world collision layers")
    _check(is_equal_approx(prop.gravity_scale, 0.0), "Hand constraint temporarily counteracts gravity")

    for _frame in range(48):
        await get_tree().process_frame

    var held_offset: Vector3 = player.get("held_local_offset")
    var player_camera := player.get_node("FirstPersonCamera") as Camera3D
    var hand_target: Vector3 = player_camera.to_global(held_offset)
    _check(prop.global_position.distance_to(hand_target) < 0.38, "Damped hand constraint brings the prop to the hand socket")

    player.call("_release_held_body", false)
    _check(is_equal_approx(prop.gravity_scale, original_gravity), "Release restores the prop's original gravity")
    _check(prop.collision_layer == original_layer and prop.collision_mask == original_mask, "Release preserves the prop's original collision configuration")
    _check(prop.linear_velocity.length() <= 0.80, "A normal drop cannot inherit a large spring velocity")

    # Explicit G throw applies a bounded, deliberate velocity; F release above remains a drop.
    prop.global_position = Vector3(0.0, 1.0, player.global_position.z - 1.0)
    player.call("_grab_body", prop)
    player.call("_release_held_body", true)
    await get_tree().physics_frame
    var thrown_speed := prop.linear_velocity.length()
    _check(thrown_speed > 2.2 and thrown_speed < 3.4, "G throw produces a controlled, predictable toss (speed=%.3f m/s)" % thrown_speed)

    # Instruments begin parked/frozen so they do not wander before use. Once
    # picked up and released, they must re-enter physics and fall rather than
    # remaining suspended at the hand socket.
    var parked_prop := RigidBody3D.new()
    parked_prop.name = "ParkedBenchInstrument"
    parked_prop.mass = 0.18
    parked_prop.collision_layer = 4
    parked_prop.collision_mask = 5
    parked_prop.freeze = true
    var parked_shape := CollisionShape3D.new()
    var parked_sphere := SphereShape3D.new()
    parked_sphere.radius = 0.10
    parked_shape.shape = parked_sphere
    parked_prop.add_child(parked_shape)
    world.add_child(parked_prop)
    parked_prop.global_position = Vector3(1.5, 1.25, player.global_position.z - 1.0)
    _check(parked_prop.freeze, "Unused bench instruments begin parked and stable")
    player.call("_grab_body", parked_prop)
    _check(not parked_prop.freeze, "Picking up a parked instrument enables its live physics")
    for _frame in range(24):
        await get_tree().process_frame
    player.call("_release_held_body", false)
    var release_y := parked_prop.global_position.y
    _check(not parked_prop.freeze, "Releasing a picked-up bench instrument does not freeze it in mid-air")
    await get_tree().create_timer(0.45).timeout
    _check(parked_prop.global_position.y < release_y - 0.08, "Released bench instrument falls under gravity instead of hovering")

    var drop_test := RigidBody3D.new()
    drop_test.name = "DropAndSettleProp"
    drop_test.mass = 0.25
    drop_test.collision_layer = 4
    drop_test.collision_mask = 5
    var drop_shape := CollisionShape3D.new()
    var drop_sphere := SphereShape3D.new()
    drop_sphere.radius = 0.10
    drop_shape.shape = drop_sphere
    drop_test.add_child(drop_shape)
    world.add_child(drop_test)
    drop_test.global_position = Vector3(3.0, 2.0, 0.0)
    await get_tree().create_timer(0.75).timeout
    _check(drop_test.global_position.y > 0.08 and drop_test.global_position.y < 0.28, "A dropped prop settles on the room floor instead of falling through it")

    var stack_base := RigidBody3D.new()
    stack_base.name = "PropStackBase"
    stack_base.collision_layer = 4
    stack_base.collision_mask = 5
    var base_shape := CollisionShape3D.new()
    var base_sphere := SphereShape3D.new()
    base_sphere.radius = 0.18
    base_shape.shape = base_sphere
    stack_base.add_child(base_shape)
    world.add_child(stack_base)
    stack_base.global_position = Vector3(4.0, 0.20, 0.0)

    var stack_top := RigidBody3D.new()
    stack_top.name = "PropStackTop"
    stack_top.collision_layer = 4
    stack_top.collision_mask = 5
    var top_shape := CollisionShape3D.new()
    var top_sphere := SphereShape3D.new()
    top_sphere.radius = 0.18
    top_shape.shape = top_sphere
    stack_top.add_child(top_shape)
    world.add_child(stack_top)
    stack_top.global_position = Vector3(4.0, 1.30, 0.0)
    await get_tree().create_timer(1.0).timeout
    _check(stack_top.global_position.y > stack_base.global_position.y + 0.24, "Movable props collide with and stack on other movable props")

    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    world.queue_free()
    await get_tree().process_frame

    if _failures > 0:
        push_error("RIGOR XR player physics tests failed: " + str(_failures) + " assertion(s).")
        _finished = true
        get_tree().quit(1)
        return
    print("RIGOR XR player movement/physics tests: PASS")
    _finished = true
    get_tree().quit(0)


func _check(condition: bool, message: String) -> void:
    if condition:
        print("PASS  ", message)
    else:
        _failures += 1
        push_error("FAIL  " + message)
