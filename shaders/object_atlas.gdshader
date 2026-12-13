shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform bool batched = false;
uniform int geometry_type = 0;
uniform vec4 tile_rect;
uniform vec4 tile_bounds[32];
uniform vec4 cap_rect;
uniform vec4 cap_bounds[32];
uniform bool mirror_sphere_longitude = true;
varying vec4 selected_rect;
varying vec4 selected_cap;
varying vec3 local_position;
varying vec3 local_normal;
varying float vertical_repeats;

void vertex() {
	selected_rect = batched ? tile_bounds[int(round(INSTANCE_CUSTOM.r))] : tile_rect;
	selected_cap = batched ? cap_bounds[int(round(INSTANCE_CUSTOM.r))] : cap_rect;
	local_position = VERTEX;
	local_normal = NORMAL;
	// Integer repeats retain proportions on tall pillars, also while rotating/falling.
	vertical_repeats = max(1.0, round(length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz))));
}

void fragment() {
	vec2 uv = UV;
	vec4 rect = selected_rect;
	if (geometry_type == 0) {
		vec3 n = abs(local_normal);
		if (n.y > 0.5) {
			uv = local_position.xz + 0.5;
		} else {
			uv = vec2(n.x > 0.5 ? local_position.z : local_position.x, 0.5 - local_position.y);
			uv.x += 0.5;
			uv.y *= vertical_repeats;
		}
	} else if (geometry_type == 1) {
		// Mirrored longitude makes the painted-metal seam continuous without extra samples.
		if (mirror_sphere_longitude) { uv.x = abs(2.0 * uv.x - 1.0); }
	} else {
		if (abs(local_normal.y) > 0.5) {
			uv = local_position.xz + 0.5;
			rect = selected_cap;
		} else {
			uv = vec2(atan(local_position.x, local_position.z) / 6.2831853 + 0.5, 0.5 - local_position.y);
		}
	}
	// Compute derivatives before wrapping. Limit to mip 3: supplied eight-pixel
	// padding cannot isolate unrelated cells in coarser whole-atlas mip levels.
	vec2 dx = dFdx(uv) * 240.0;
	vec2 dy = dFdy(uv) * 240.0;
	float lod = clamp(0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1.0)), 0.0, 3.0);
	uv = clamp(uv, vec2(0.0), vec2(1.0));
	if (geometry_type == 0 && abs(local_normal.y) < 0.5 && vertical_repeats > 1.0) {
		uv.y = fract((0.5 - local_position.y) * vertical_repeats);
	}
	ALBEDO = textureLod(atlas, mix(rect.xy, rect.zw, uv), lod).rgb;
	ROUGHNESS = 0.88;
}
