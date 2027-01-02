shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

void vertex() {
	VERTEX.xy *= length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = abs(UV - vec2(0.5))*2.0;
	float rays = clamp(1.0-8.0*p.x*p.y-length(p),0.0,1.0);
	ALBEDO = vec3(1.0,0.91,0.60);
	ALPHA = 0.64*rays*rays;
}
