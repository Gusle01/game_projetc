shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grain(vec3 cell) {
	vec3 p = fract(cell * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

void fragment() {
	float speck = grain(floor(world * 19.0));
	float patch = grain(floor(world * 5.0));
	float layer = sin(world.y * 11.0 + 1.7 * sin(world.x + 0.7 * world.z));
	float strata = smoothstep(0.75, 1.0, layer) * step(world.y, -0.2);
	ALBEDO = COLOR.rgb * (0.91 + speck * 0.09 + patch * 0.08 + 0.17 * strata);
	ROUGHNESS = 0.92;
}
