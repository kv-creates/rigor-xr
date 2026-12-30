shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

uniform vec4 tint_color : source_color = vec4(0.86, 0.94, 1.0, 0.14);
uniform vec4 fresnel_color : source_color = vec4(0.92, 0.97, 1.0, 0.85);
uniform float fresnel_power : hint_range(1.0, 6.0) = 2.6;
uniform float roughness_val : hint_range(0.0, 0.4) = 0.04;
uniform float rim_boost : hint_range(0.0, 2.0) = 0.85;
uniform float specular_val : hint_range(0.0, 1.0) = 0.9;

void fragment() {
    float ndotv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
    float fresnel = pow(1.0 - ndotv, fresnel_power);
    vec3 col = mix(tint_color.rgb, fresnel_color.rgb, clamp(fresnel * 1.15, 0.0, 1.0));
    float alpha = clamp(tint_color.a + fresnel * fresnel_color.a * rim_boost, 0.08, 0.88);
    ALBEDO = col;
    EMISSION = fresnel_color.rgb * fresnel * 0.28;
    METALLIC = 0.08;
    ROUGHNESS = roughness_val;
    SPECULAR = specular_val;
    ALPHA = alpha;
}
