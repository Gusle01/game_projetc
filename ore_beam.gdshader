shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec3 hue : source_color;
void vertex() {
	vec3 point = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * VERTEX.x;
	point.y += VERTEX.y + 0.55;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(point,1.0);
}
void fragment() {
	float x = abs(UV.x-0.5)*2.0;
	float a = pow(1.0-x,5.0)*smoothstep(0.0,0.65,UV.y);
	float spark = pow(1.0-abs(x-0.23),32.0)*smoothstep(0.1,1.0,UV.y);
	ALBEDO = hue;
	ALPHA = 0.37*a + 0.19*spark;
}
