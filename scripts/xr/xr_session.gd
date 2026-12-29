extends RefCounted
class_name RigorXRSession

var _interface: XRInterface
var _previous_blend_mode := XRInterface.XR_ENV_BLEND_MODE_OPAQUE


func start(viewport: Viewport) -> Dictionary:
    _interface = XRServer.find_interface("OpenXR")
    if _interface == null:
        return {
            "ok": false,
            "message": "OpenXR interface not found. Enable OpenXR in Project Settings and install the target device support."
        }

    if not _interface.is_initialized():
        if not _interface.initialize():
            _interface = null
            return {
                "ok": false,
                "message": "OpenXR could not initialise. Check the headset runtime, device connection, and Android export configuration."
            }

    viewport.use_xr = true
    if not viewport.use_xr:
        _interface.uninitialize()
        _interface = null
        return {
            "ok": false,
            "message": "The main viewport did not accept XR rendering."
        }

    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    return {"ok": true, "message": "OpenXR session started."}


func enable_passthrough(viewport: Viewport) -> Dictionary:
    if not is_active():
        return {"ok": false, "message": "Enter headset mode before enabling passthrough."}

    var supported_modes: Array = _interface.get_supported_environment_blend_modes()
    var selected_mode := -1
    if XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND in supported_modes:
        selected_mode = XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
    elif XRInterface.XR_ENV_BLEND_MODE_ADDITIVE in supported_modes:
        selected_mode = XRInterface.XR_ENV_BLEND_MODE_ADDITIVE

    if selected_mode < 0:
        return {
            "ok": false,
            "message": "This OpenXR runtime supports opaque rendering only. A headset passthrough extension and alpha/additive blend mode are required."
        }

    _previous_blend_mode = _interface.environment_blend_mode
    if not _interface.set_environment_blend_mode(selected_mode):
        return {"ok": false, "message": "The OpenXR runtime rejected the requested passthrough blend mode."}

    var needs_transparent_background := selected_mode == XRInterface.XR_ENV_BLEND_MODE_ALPHA_BLEND
    viewport.transparent_bg = needs_transparent_background
    return {
        "ok": true,
        "blend_mode": selected_mode,
        "transparent_background": needs_transparent_background,
        "message": "OpenXR passthrough blend mode enabled."
    }


func disable_passthrough(viewport: Viewport) -> void:
    if _interface != null and _interface.is_initialized():
        _interface.set_environment_blend_mode(XRInterface.XR_ENV_BLEND_MODE_OPAQUE)
    viewport.transparent_bg = false


func stop(viewport: Viewport) -> void:
    if _interface != null and _interface.is_initialized():
        _interface.set_environment_blend_mode(XRInterface.XR_ENV_BLEND_MODE_OPAQUE)
    viewport.transparent_bg = false
    viewport.use_xr = false
    if _interface != null and _interface.is_initialized():
        _interface.uninitialize()
    _interface = null
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func is_active() -> bool:
    return _interface != null and _interface.is_initialized()
