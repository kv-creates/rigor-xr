extends Node3D
class_name RigorReactionKineticsRoomShell

@onready var _world_environment: WorldEnvironment = $WorldEnvironment
@onready var _reflection_probe: ReflectionProbe = $BenchReflectionProbe


func _ready() -> void:
    _configure_environment()
    _configure_fixed_cameras()
    _configure_reflections()
    var viewport := get_viewport()
    if viewport != null:
        viewport.msaa_3d = Viewport.MSAA_4X


func _configure_environment() -> void:
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#DCEAF1")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#C8D9E2")
    environment.ambient_light_energy = 0.38
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.adjustment_enabled = true
    environment.adjustment_brightness = 0.985
    environment.adjustment_contrast = 1.075
    environment.adjustment_saturation = 1.02
    environment.glow_enabled = true
    environment.glow_intensity = 0.045
    environment.glow_bloom = 0.018
    environment.glow_hdr_threshold = 1.35

    if RenderingServer.get_current_rendering_method() == "forward_plus":
        environment.ssao_enabled = true
        environment.ssao_radius = 1.05
        environment.ssao_intensity = 0.75
        environment.ssao_power = 1.12

    _world_environment.environment = environment


func _configure_fixed_cameras() -> void:
    var camera_names := ["CAM_A_EntryWide", "CAM_B_HeroBench", "CAM_C_OppositeCorner"]
    var camera_targets := [
        Vector3(0.0, 1.35, -0.55),
        Vector3(0.35, 1.25, -0.85),
        Vector3(-0.35, 1.30, 0.75),
    ]
    for index in range(camera_names.size()):
        var camera_name: String = camera_names[index]
        var camera := get_node_or_null(NodePath(camera_name)) as Camera3D
        if camera == null:
            push_error("Missing fixed reference camera: " + camera_name)
            continue
        camera.look_at(camera_targets[index], Vector3.UP)

    var entry_camera := get_node("CAM_A_EntryWide") as Camera3D
    entry_camera.current = true


func _configure_reflections() -> void:
    _reflection_probe.update_mode = ReflectionProbe.UPDATE_ONCE
    _reflection_probe.box_projection = true
