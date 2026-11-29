shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float daylight : hint_range(0.0, 1.0) = 0.8;
uniform float amp = 1.0;
uniform vec2 offset = vec2(0.0, 0.0);
uniform vec4 shallow_color : source_color = vec4(0.12, 0.62, 0.72, 1.0);
uniform vec4 deep_color : source_color = vec4(0.025, 0.22, 0.36, 1.0);

varying vec2 wp;

float wave(vec2 p) {
    float a = sin(p.x * 0.13 + TIME * 1.1) * 0.12;
    float b = cos(p.y * 0.17 - TIME * 0.8) * 0.10;
    float c = sin((p.x + p.y) * 0.08 + TIME * 0.65) * 0.07;
    float d = sin(p.x * 0.45 + p.y * 0.31 + TIME * 1.9) * 0.03;
    return (a + b + c + d) * amp;
}

void vertex() {
    vec2 p = VERTEX.xz + offset;
    wp = p;
    VERTEX.y += wave(p);
}

void fragment() {
    float r1 = 0.5 + 0.5 * sin(wp.x * 1.3 + wp.y * 0.9 + TIME * 1.4);
    float r2 = 0.5 + 0.5 * sin(wp.x * 0.7 - wp.y * 1.7 - TIME * 1.1);
    vec3 water = mix(deep_color.rgb, shallow_color.rgb, r1 * r2 * 0.45 + 0.2);
    ALBEDO = water * mix(0.35, 1.0, daylight);
    ROUGHNESS = 0.22;
    METALLIC = 0.06;
}
