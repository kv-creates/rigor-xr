shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

uniform vec4 color_deep : source_color = vec4(0.26, 0.06, 0.66, 1.0);
uniform vec4 color_swirl : source_color = vec4(0.76, 0.20, 0.96, 1.0);
uniform vec4 foam_color : source_color = vec4(0.95, 0.88, 1.0, 1.0);
uniform float fill_level : hint_range(0.0, 1.0) = 0.62;
uniform float container_bottom : hint_range(-1.0, 1.0) = -0.10;
uniform float container_height : hint_range(0.05, 1.0) = 0.22;
uniform vec2 slosh_tilt = vec2(0.0, 0.0);
uniform float swirl_speed : hint_range(0.0, 4.0) = 0.85;
uniform float reaction_intensity : hint_range(0.0, 1.0) = 0.5;
uniform float glow_strength : hint_range(0.0, 2.5) = 0.55;
uniform float bubble_amount : hint_range(0.0, 1.0) = 0.55;

varying vec3 local_pos;

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

float vnoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    float t = TIME * swirl_speed;
    vec2 uv_a = vec2(local_pos.x * 16.0 + local_pos.z * 11.0, local_pos.y * 19.0);
    float n1 = vnoise(uv_a + vec2(t * 0.42, -t * 0.58));
    float n2 = vnoise(uv_a * 1.65 - vec2(t * 0.62, t * 0.34) + vec2(n1 * 1.8));
    float swirl = smoothstep(0.24, 0.82, 0.58 * n1 + 0.42 * n2);

    float bn = vnoise(vec2(local_pos.x * 22.0 + local_pos.z * 19.0, local_pos.y * 28.0 - t * 2.2));
    float bubbles = smoothstep(0.84 - bubble_amount * 0.08, 0.93, bn) * (0.45 + 0.55 * reaction_intensity);

    float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
    float rim = pow(1.0 - ndotv, 2.4);

    float top_glow = smoothstep(0.04, 0.12, local_pos.y);
    vec3 base_col = mix(color_deep.rgb, color_swirl.rgb, swirl);
    base_col = mix(base_col, foam_color.rgb, clamp(bubbles * 0.65 + top_glow * 0.28 + rim * 0.18, 0.0, 0.82));

    ALBEDO = base_col;
    EMISSION = base_col * glow_strength * (0.55 + 0.45 * swirl + 0.28 * rim + 0.25 * reaction_intensity);
    METALLIC = 0.02;
    ROUGHNESS = 0.12;
    SPECULAR = 0.80;
    ALPHA = 0.96;
}
