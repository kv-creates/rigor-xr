extends SceneTree

const SHELL_SCENE := preload("res://scenes/lab/reaction_kinetics_room_shell.tscn")
const CAMERA_NAMES := [
    "CAM_A_EntryWide",
    "CAM_B_HeroBench",
    "CAM_C_OppositeCorner",
]
const FILE_NAMES := [
    "reaction-shell-cam-a-entry-wide",
    "reaction-shell-cam-b-hero-bench",
    "reaction-shell-cam-c-opposite-corner",
]

var _failures := 0
var _output_dir := ""


func _initialize() -> void:
    call_deferred("_capture_stage")


func _capture_stage() -> void:
    root.size = Vector2i(1600, 1000)
    _output_dir = ProjectSettings.globalize_path("res://artifacts/reaction-kinetics-stage-1")
    DirAccess.make_dir_recursive_absolute(_output_dir)

    var shell := SHELL_SCENE.instantiate() as Node3D
    if shell == null:
        push_error("Reaction Kinetics shell scene could not be instantiated.")
        quit(1)
        return
    root.add_child(shell)
    await process_frame
    await process_frame

    for index in range(CAMERA_NAMES.size()):
        var camera := shell.get_node_or_null(NodePath(CAMERA_NAMES[index])) as Camera3D
        if camera == null:
            _failures += 1
            push_error("Missing shell capture camera: " + CAMERA_NAMES[index])
            continue
        camera.current = true
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        if image == null or image.is_empty():
            _failures += 1
            push_error("Empty rendered frame for " + CAMERA_NAMES[index])
            continue
        # A successful PNG write is not enough: fail if the game produced
        # a blank / black render so this artifact cannot be mistaken for proof.
        var luminance_sum := 0.0
        var lit_samples := 0
        var sample_step_x := maxi(1, int(image.get_width() / 24))
        var sample_step_y := maxi(1, int(image.get_height() / 16))
        for y in range(0, image.get_height(), sample_step_y):
            for x in range(0, image.get_width(), sample_step_x):
                var pixel := image.get_pixel(x, y)
                var luminance := pixel.r * 0.2126 + pixel.g * 0.7152 + pixel.b * 0.0722
                luminance_sum += luminance
                if luminance > 0.10:
                    lit_samples += 1
        var total_samples := maxi(1, int(ceil(float(image.get_width()) / sample_step_x)) * int(ceil(float(image.get_height()) / sample_step_y)))
        var average_luminance := luminance_sum / float(total_samples)
        print("CAMERA_RENDER_CHECK ", CAMERA_NAMES[index], " average_luminance=", average_luminance, " lit_samples=", lit_samples, "/", total_samples)
        if average_luminance < 0.045 or lit_samples < 40:
            _failures += 1
            push_error("Rendered frame is effectively blank for " + CAMERA_NAMES[index])
            continue

        var output_path := _output_dir.path_join(FILE_NAMES[index] + ".png")
        var error := image.save_png(output_path)
        if error != OK:
            _failures += 1
            push_error("Could not save " + output_path + ": " + error_string(error))
        else:
            print("REACTION_SHELL_SCREENSHOT ", output_path, " ", image.get_width(), "x", image.get_height())

    shell.queue_free()
    await process_frame
    if _failures > 0:
        push_error("Reaction Kinetics Stage 1 capture failed: " + str(_failures))
        quit(1)
        return
    print("Reaction Kinetics Stage 1 capture: PASS (three fixed Godot runtime cameras).")
    quit(0)
