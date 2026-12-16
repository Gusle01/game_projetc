shader_type spatial;
render_mode cull_disabled;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	VERTEX.x *= 0.11 + UV.y;
	VERTEX.x += (1.0-UV.y)*(0.09+0.065*sin(TIME*1.75+p.x*2.0+p.z));
}
void fragment() {
	ALBEDO = mix(vec3(0.68,0.82,0.26),vec3(0.21,0.45,0.13),UV.y);
}
