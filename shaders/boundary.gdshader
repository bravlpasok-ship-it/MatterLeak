shader_type spatial;
render_mode cull_back;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
 // Exterior skirts conceal the cavity; inward faces must not intrude into it.
 if (world_position.y < 0.0 && dot(world_normal.xz, world_position.xz) < 0.0) { discard; }
 ALBEDO = vec3(0.572549, 0.721569, 0.627451);
}
