extends SceneTree

const MODEL_PATH := "res://assets/models/reaction_kinetics/reaction_kinetics_lab.glb"
const MANIFEST_PATH := "res://assets/models/reaction_kinetics/reaction_kinetics_lab_manifest.json"
const OUTPUT_PATH := "res://artifacts/reaction-kinetics-furnished-lab"
const CAMERA_NAMES := [
    "CAM_A_EntryWide",
    "CAM_B_HeroBench",
    "CAM_C_OppositeCorner",
]
const CAMERA_POSITIONS := [
    Vector3(0.0, 1.68, -4.28),
    Vector3(-1.72, 1.58, -2.38),
    Vector3(4.65, 2.62, 3.72),
]
const CAMERA_TARGETS := [
    Vector3(0.0, 1.24, 0.35),
    Vector3(0.15, 1.18, 0.15),
    Vector3(-0.75, 1.20, -0.55),
]
const CAMERA_FILES := [
    "chemistry-lab-cam-a-entry-wide.png",
    "chemistry-lab-cam-b-hero-bench.png",
    "chemistry-lab-cam-c-opposite-corner.png",
]

var _failures := 0


func _initialize() -> void:
    call_deferred("_capture")


func _capture() -> void:
    root.size = Vector2i(1600, 1000)
    var out_dir := ProjectSettings.globalize_path(OUTPUT_PATH)
    DirAccess.make_dir_recursive_absolute(out_dir)

    if not FileAccess.file_exists(MANIFEST_PATH):
        push_error("Furnished Chemistry manifest is missing: " + MANIFEST_PATH)
        quit(1)
        return
    var manifest_file := FileAccess.open(MANIFEST_PATH, FileAccess.READ)
    var manifest: Variant = JSON.parse_string(manifest_file.get_as_text())
    if not (manifest is Dictionary):
        push_error("Furnished Chemistry manifest is not valid JSON.")
        quit(1)
        return
    if int(manifest.get("unique_model_count", 0)) < 25 or int(manifest.get("placed_prop_count", 0)) < 60:
        push_error("Furnished Chemistry asset manifest is below the model/placement acceptance gate.")
        quit(1)
        return

    var packed := load(MODEL_PATH) as PackedScene
    if packed == null:
        push_error("Could not load generated furnished Chemistry GLB: " + MODEL_PATH)
        quit(1)
        return
    var model := packed.instantiate() as Node3D
    if model == null:
        push_error("Generated Chemistry GLB did not instantiate as Node3D.")
        quit(1)
        return
    model.name = "FurnishedReactionKineticsLabPreview"

    var stage := Node3D.new()
    stage.name = "FurnishedChemistryCaptureStage"
    root.add_child(stage)
    stage.add_child(model)
    _add_lighting(stage)

    for index in range(CAMERA_NAMES.size()):
        var camera := Camera3D.new()
        camera.name = CAMERA_NAMES[index]
        camera.position = CAMERA_POSITIONS[index]
        camera.fov = 62.0
        camera.near = 0.05
        camera.far = 60.0
        stage.add_child(camera)
        camera.look_at(CAMERA_TARGETS[index], Vector3.UP)
        camera.current = true
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw

        var image := root.get_texture().get_image()
        if image == null or image.is_empty():
            _failures += 1
            push_error("Empty image from " + CAMERA_NAMES[index])
            camera.queue_free()
            continue
        var average_luminance := _average_luminance(image)
        var non_background_samples := _count_non_background(image)
        print("CHEMISTRY_LAB_CAPTURE_CHECK ", CAMERA_NAMES[index],
            " average_luminance=", average_luminance,
            " foreground_samples=", non_background_samples)
        if average_luminance < 0.075 or non_background_samples < 100:
            _failures += 1
            push_error("Chemistry lab capture is blank or too dark: " + CAMERA_NAMES[index])
            camera.queue_free()
            continue

        var path := out_dir.path_join(CAMERA_FILES[index])
        var error := image.save_png(path)
        if error != OK:
            _failures += 1
            push_error("Could not save " + path + ": " + error_string(error))
        else:
            print("CHEMISTRY_LAB_SCREENSHOT ", path, " ", image.get_width(), "x", image.get_height())
        camera.queue_free()
        await process_frame

    stage.queue_free()
    await process_frame
    if _failures > 0:
        push_error("Furnished Chemistry capture failed: " + str(_failures))
        quit(1)
        return
    print("Furnished Chemistry lab capture: PASS (3 fixed Godot runtime cameras; ",
        manifest.get("unique_model_count"), " models / ", manifest.get("placed_prop_count"), " placements).")
    quit(0)


func _add_lighting(parent: Node3D) -> void:
    var world := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#DCEAF0")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#D5E4E9")
    environment.ambient_light_energy = 0.58
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.adjustment_enabled = true
    environment.adjustment_brightness = 1.0
    environment.adjustment_contrast = 1.04
    environment.adjustment_saturation = 1.03
    environment.glow_enabled = true
    environment.glow_intensity = 0.045
    world.environment = environment
    parent.add_child(world)

    var key := DirectionalLight3D.new()
    key.name = "ChemistrySoftboxKey"
    key.rotation_degrees = Vector3(-48.0, -24.0, 0.0)
    key.light_color = Color("#FFF3DF")
    key.light_energy = 0.78
    key.shadow_enabled = true
    parent.add_child(key)

    var fill := DirectionalLight3D.new()
    fill.name = "ChemistryCoolFill"
    fill.rotation_degrees = Vector3(-32.0, 145.0, 0.0)
    fill.light_color = Color("#D8F0FF")
    fill.light_energy = 0.28
    fill.shadow_enabled = false
    parent.add_child(fill)

    for index in range(4):
        var light := OmniLight3D.new()
        light.name = "BenchSoftFill_%02d" % index
        light.position = [
            Vector3(-3.6, 3.25, -2.6),
            Vector3(3.6, 3.25, -2.6),
            Vector3(-3.6, 3.25, 2.6),
            Vector3(3.6, 3.25, 2.6),
        ][index]
        light.light_color = Color("#E7F5FF") if index % 2 == 0 else Color("#FFE9D2")
        light.light_energy = 0.58
        light.omni_range = 7.0
        light.shadow_enabled = false
        parent.add_child(light)


func _average_luminance(image: Image) -> float:
    var sum := 0.0
    var samples := 0
    for y in range(0, image.get_height(), maxi(1, int(image.get_height() / 30))):
        for x in range(0, image.get_width(), maxi(1, int(image.get_width() / 40))):
            var color := image.get_pixel(x, y)
            sum += color.r * 0.2126 + color.g * 0.7152 + color.b * 0.0722
            samples += 1
    return sum / float(maxi(1, samples))


func _count_non_background(image: Image) -> int:
    var count := 0
    for y in range(0, image.get_height(), maxi(1, int(image.get_height() / 30))):
        for x in range(0, image.get_width(), maxi(1, int(image.get_width() / 40))):
            var color := image.get_pixel(x, y)
            if maxf(color.r, maxf(color.g, color.b)) > 0.18:
                count += 1
    return count
