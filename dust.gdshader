shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float lamp_power = 0.0;
varying float fade;
void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float radius = length(center.xy)/max(0.01,-center.z);
	float lit = 1.0-smoothstep(0.23,0.75,radius);
	fade = smoothstep(0.65,1.85,-center.z) * (0.09+0.87*lit*lamp_power);
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX*size,1.0);
}
void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * fade * (1.0-smoothstep(0.08,1.0,d))*0.72;
}
