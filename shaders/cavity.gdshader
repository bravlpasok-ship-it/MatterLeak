shader_type spatial;
render_mode unshaded, cull_disabled;
varying float depth;
void vertex() { depth = VERTEX.y; }
void fragment() {
	float light = pow(clamp((depth + 6.0) / 6.0, 0.0, 1.0), 10.0);
	ALBEDO = mix(vec3(0.006, 0.009, 0.014), vec3(0.10, 0.14, 0.13), light);
}
