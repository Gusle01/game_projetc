shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 shaft_tint : source_color = vec4(1.0);
uniform float lamp_power = 0.0;
uniform vec2 scatter = vec2(1.0,0.64);
varying float fade;
void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float radius = length(center.xy)/max(0.01,-center.z);
	float lit = 1.0-smoothstep(0.22*scatter.y,scatter.y,radius);
	fade = smoothstep(0.65,1.85,-center.z) * (0.032+1.3*scatter.x*lit*lamp_power)/(1.0+0.043*center.z*center.z);
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX*size,1.0);
}
void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	float glint = pow(max(0.0,1.0-d*2.2),3.0);
	ALBEDO = COLOR.rgb*shaft_tint.rgb*(1.0+1.4*glint);
	ALPHA = COLOR.a * fade * (1.0-smoothstep(0.08,1.0,d))*0.72;
}
