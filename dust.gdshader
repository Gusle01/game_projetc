shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
varying float fade;
void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	fade = smoothstep(0.65,1.85,-center.z);
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX*size,1.0);
}
void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * fade * (1.0-smoothstep(0.08,1.0,d))*0.72;
}
