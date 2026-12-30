shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

uniform vec4 vapour_color : source_color = vec4(0.86, 0.30, 1.0, 0.34);
uniform float speed : hint_range(0.0, 3.0) = 0.65;

void fragment() {
    vec2 centered = UV - vec2(0.5);
    float r = length(centered) * 2.0;
    float angle = atan(centered.y, centered.x);
    float wisp = 0.5 + 0.5 * sin(angle * 3.0 + r * 6.5 - TIME * 2.4 * speed);
    float wisp2 = 0.5 + 0.5 * cos(UV.y * 12.0 - TIME * 1.9 * speed + UV.x * 5.0);
    float soft_edge = smoothstep(1.0, 0.18, r);
    float alpha = soft_edge * (0.35 + 0.65 * wisp * wisp2) * vapour_color.a;
    ALBEDO = vapour_color.rgb * (0.85 + 0.35 * wisp);
    ALPHA = clamp(alpha, 0.0, 0.65);
}
