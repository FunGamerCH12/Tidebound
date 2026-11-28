shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform float daylight : hint_range(0.0, 1.0) = 0.8;
uniform vec4 shallow_color : source_color = vec4(0.12, 0.62, 0.72, 1.0);
uniform vec4 deep_color : source_color = vec4(0.025, 0.22, 0.36, 1.0);

void vertex() {
    float wave_a = sin(VERTEX.x * 0.13 + TIME * 1.1) * 0.12;
    float wave_b = cos(VERTEX.z * 0.17 - TIME * 0.8) * 0.10;
    float wave_c = sin((VERTEX.x + VERTEX.z) * 0.08 + TIME * 0.65) * 0.07;
    VERTEX.y += wave_a + wave_b + wave_c;
}

void fragment() {
    float ripple = 0.5 + 0.5 * sin(UV.x * 55.0 + UV.y * 38.0 + TIME * 1.4);
    vec3 water = mix(deep_color.rgb, shallow_color.rgb, ripple * 0.35 + 0.25);
    ALBEDO = water * mix(0.58, 1.0, daylight);
    ROUGHNESS = 0.22;
    METALLIC = 0.06;
}
