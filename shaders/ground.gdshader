shader_type spatial;
render_mode cull_back;
uniform vec2 hole_center = vec2(0.0);
uniform float hole_radius = 0.6;
uniform sampler2D floor_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform float floor_repeat_period : hint_range(0.1, 100.0) = 5.0;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float d = distance(world_position.xz, hole_center);
	if (d < hole_radius) { discard; }
	vec3 base = texture(floor_albedo, world_position.xz / max(floor_repeat_period, 0.1)).rgb;
	float edge = 1.0 - smoothstep(hole_radius, hole_radius + 0.14, d);
	ALBEDO = mix(base, vec3(0.08, 0.13, 0.12), edge * 0.9);
	ROUGHNESS = 1.0;
}
