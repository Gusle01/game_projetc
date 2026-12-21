shader_type spatial;
render_mode cull_disabled,world_vertex_coords;
uniform float wind_time = 0.0;
varying vec3 tint;
void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	float gust = sin(wind_time*1.85-dot(root,vec2(0.97,0.53)));
	float ripple = sin(wind_time*3.6-root.y*4.3+root.x);
	VERTEX.xz += VERTEX.y > 0.485 ? (VERTEX.y-0.485)*UV.y*vec2(0.21*gust+0.064*ripple,0.1*gust) : vec2(0.0);
	float straw = smoothstep(0.61,1.0,COLOR.r+0.2*sin(root.x+root.y*2.1));
	tint = mix(vec3(0.085,0.181,0.026),vec3(0.32,0.28,0.075),straw);
}
void fragment() {
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	ALBEDO = tint*(0.16+UV.y*0.96);
	ROUGHNESS = 0.86;
}
