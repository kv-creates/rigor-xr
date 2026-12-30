extends RigidBody3D
class_name RigorBreakableSample

signal shattered_at(world_position: Vector3)

var _has_shattered := false
var _minimum_break_speed := 3.8


func _ready() -> void:
    contact_monitor = true
    max_contacts_reported = 6
    body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node) -> void:
    if _has_shattered:
        return
    if linear_velocity.length() >= _minimum_break_speed:
        shatter()


func shatter() -> void:
    if _has_shattered:
        return
    _has_shattered = true
    var impact_position := global_position
    var debris_parent := get_parent()
    shattered_at.emit(impact_position)

    var rng := RandomNumberGenerator.new()
    rng.seed = int(absf(impact_position.x * 1000.0 + impact_position.z * 100.0)) + 9173
    for index in range(9):
        var shard := RigidBody3D.new()
        shard.name = "GlassShard_%02d" % index
        shard.mass = 0.035 + float(index % 3) * 0.012
        shard.collision_layer = 4
        shard.collision_mask = 5
        shard.linear_damp = 0.10
        shard.angular_damp = 0.12

        var shard_mesh := MeshInstance3D.new()
        var wedge := BoxMesh.new()
        wedge.size = Vector3(
            rng.randf_range(0.07, 0.15),
            rng.randf_range(0.025, 0.09),
            rng.randf_range(0.04, 0.11)
        )
        shard_mesh.mesh = wedge
        var glass := StandardMaterial3D.new()
        glass.albedo_color = Color("#9BCBC3", 0.62)
        glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        glass.roughness = 0.16
        glass.metallic = 0.08
        glass.cull_mode = BaseMaterial3D.CULL_DISABLED
        shard_mesh.material_override = glass
        shard.add_child(shard_mesh)

        var collision := CollisionShape3D.new()
        var collision_box := BoxShape3D.new()
        collision_box.size = wedge.size
        collision.shape = collision_box
        shard.add_child(collision)

        debris_parent.add_child(shard)
        shard.global_position = impact_position + Vector3(
            rng.randf_range(-0.12, 0.12),
            rng.randf_range(-0.06, 0.12),
            rng.randf_range(-0.12, 0.12)
        )
        shard.apply_central_impulse(Vector3(
            rng.randf_range(-2.8, 2.8),
            rng.randf_range(1.2, 4.2),
            rng.randf_range(-2.8, 2.8)
        ))
        shard.apply_torque_impulse(Vector3(
            rng.randf_range(-1.8, 1.8),
            rng.randf_range(-1.8, 1.8),
            rng.randf_range(-1.8, 1.8)
        ))
        get_tree().create_timer(7.0).timeout.connect(shard.queue_free)

    queue_free()
