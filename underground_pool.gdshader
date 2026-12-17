shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool quiet = false;
uniform bool hot = false;
void vertex(){
	VERTEX.y += 0.025 * sin(VERTEX.x * 6.0 + (quiet ? 0.0 : TIME) * 1.6) * cos(VERTEX.z * 5.0 - (quiet ? 0.0 : TIME));
}
void fragment(){
	vec2 p = UV * vec2(6.0,12.0);
	float t = quiet ? 0.0 : TIME * 0.8;
	float f = sin(p.x * 1.8 + sin(p.y * 2.5 + t)) + cos(p.y * 2.6 - t + cos(p.x + t));
	float glow = smoothstep(0.72,1.0,cos(f*3.1+t));
	vec3 low = hot ? vec3(0.68,0.09,0.025) : vec3(0.015,0.24,0.41);
	vec3 high = hot ? vec3(1.0,0.49,0.035) : vec3(0.02,0.73,0.84);
	vec3 edge = hot ? vec3(1.0,0.88,0.36) : vec3(0.62,0.98,1.0);
	ALBEDO = mix(mix(low,high,0.5+f*0.24),edge,glow*0.74);
}
