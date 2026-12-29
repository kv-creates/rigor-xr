extends Control
class_name RigorOrbitalGlow

## Draws a subtle, luminous warm-gold orbital arc and faint planet rim glow
## behind the upper-right area of the dashboard hero (resolution-independent).


func _draw() -> void:
    var w := size.x
    var h := size.y
    if w < 100.0 or h < 100.0:
        return

    # Soft sweeping orbital arc from bottom-center-right up toward upper-right edge
    var p0 := Vector2(w * 0.44, h * 0.44)
    var p1 := Vector2(w * 0.62, h * 0.21)
    var p2 := Vector2(w * 0.80, h * 0.08)
    var p3 := Vector2(w * 1.03, -h * 0.03)

    var steps := 96
    var pts := PackedVector2Array()
    pts.resize(steps + 1)
    for i in range(steps + 1):
        var t := float(i) / float(steps)
        var omt := 1.0 - t
        pts[i] = (
            p0 * (omt * omt * omt)
            + p1 * (3.0 * omt * omt * t)
            + p2 * (3.0 * omt * t * t)
            + p3 * (t * t * t)
        )

    # Layered soft halo -> mid amber -> luminous gold core -> bright specular crest
    var halo_layers := [
        {"width": 38.0, "color": Color(0.90, 0.70, 0.36, 0.045)},
        {"width": 20.0, "color": Color(0.94, 0.75, 0.40, 0.085)},
        {"width": 9.0,  "color": Color(0.98, 0.82, 0.52, 0.19)},
        {"width": 3.6,  "color": Color(1.00, 0.89, 0.64, 0.52)},
        {"width": 1.6,  "color": Color(1.00, 0.96, 0.84, 0.92)},
    ]
    for layer in halo_layers:
        draw_polyline(pts, layer.color, float(layer.width), true)

    # Soft, seamless luminous crest glow just right of "Replicate."
    var crest := Vector2(w * 0.74, h * 0.125)
    for r_i in range(18):
        var t := float(r_i) / 17.0
        var radius := 6.0 + t * 110.0
        var alpha := 0.028 * pow(1.0 - t, 1.8)
        draw_circle(crest, radius, Color(1.0, 0.85, 0.56, alpha))
