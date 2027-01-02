shader_type spatial;
render_mode cull_disabled;

void fragment() {
	vec2 cell = UV * vec2(24.0, 21.0);
	vec2 d = abs(fract(cell)-0.5);
	float wire = min(d.x,d.y);
	if (wire>0.087) discard;
	float twist = cos(3.14159*floor(cell.x))*cos(3.14159*floor(cell.y));
	float relief = (d.x<d.y ? twist : -twist);
	ALBEDO = vec3(0.41,0.49,0.51)*(1.12-5.0*wire+0.15*relief);
	METALLIC = 0.74;
	ROUGHNESS = 0.34;
}
