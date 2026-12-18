shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 hue : source_color;
varying float fade;

void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	fade = smoothstep(0.38,1.0,-center.z);
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX,1.0);
}

void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	if (d>=1.0) discard;
	float strength = 0.65*fade*pow(1.0-d,2.6);
	ALBEDO = hue*strength;
	ALPHA = 1.0;
}
