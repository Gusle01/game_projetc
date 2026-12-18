shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float flicker = 0.0;
void vertex() {
	vec3 point = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz*VERTEX.x;
	point.y += VERTEX.y*length(MODEL_MATRIX[1].xyz);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.0);
}
void fragment() {
	float h = 1.0-UV.y;
	float x = UV.x-0.5+0.11*h*sin(h*7.4-flicker)+0.04*sin(h*13.0-flicker*1.8);
	float body = abs(x)*(1.7+1.9*h)+pow(h,1.75);
	float tongue = abs(x-0.22)*6.5 + pow(h+0.29,1.8);
	float flame = min(body,tongue);
	ALBEDO = mix(vec3(1.0,0.99,0.71),vec3(1.0,0.32,0.03),smoothstep(0.25,0.93,flame));
	ALPHA = (1.0-smoothstep(0.64,0.96,flame))*smoothstep(0.0,0.14,h);
}
