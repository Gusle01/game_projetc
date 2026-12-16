shader_type spatial;
render_mode cull_disabled;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash21(cell), hash21(cell+vec2(1,0)), w.x),
		mix(hash21(cell+vec2(0,1)), hash21(cell+vec2(1,1)), w.x), w.y);
}

void fragment() {
	vec2 p = world.xz + world.y * vec2(0.72,-1.21);
	float bed = noise2(p*1.4);
	float grain = noise2(p*14.0 + bed);
	float grit = hash21(floor(p*70.0));
	float grass = smoothstep(0.22,0.50,world.y);
	float rock = smoothstep(4.7,5.3,-world.y);
	float wave = world.y*9.0 + bed*2.6 + 0.3*grain + sin(world.z*0.7);
	float seam = smoothstep(0.82,1.0,sin(wave));
	vec3 base = mix(COLOR.rgb,mix(vec3(0.29,0.51,0.21),vec3(0.57,0.69,0.27),noise2(p*0.48)),grass);
	base *= 0.82 + bed*0.19 + grain*0.16 + (grit-0.5)*0.085;
	base += grass * vec3(0.07,0.042,0.0) * smoothstep(0.3,0.8,bed);
	base *= 1.0 + seam * (0.09+rock*0.15) * (1.0-grass);
	ALBEDO = base;
	ROUGHNESS = 0.94;
}
