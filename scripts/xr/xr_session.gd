extends RefCounted
class_name RigorXRSession

var _interface: XRInterface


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


func stop(viewport: Viewport) -> void:
    viewport.use_xr = false
    if _interface != null and _interface.is_initialized():
        _interface.uninitialize()
    _interface = null
    DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)


func is_active() -> bool:
    return _interface != null and _interface.is_initialized()
