shader_type spatial;
render_mode cull_disabled;
uniform float time_step = 0.0;
uniform float silt = 0.0;

void fragment() {
	vec2 p = (UV-0.5)*vec2(1.0,1.2);
	float d = length(p);
	float t = time_step;
	float swirl = atan(p.y,p.x+0.0001)+d*8.0-t*13.0;
	float muddiness = (0.78+0.19*sin(4.0*swirl)+0.1*cos(73.0*d+swirl))
		*(1.0-smoothstep(0.04,0.23+0.47*silt,d))*silt;
	float ripples = sin(70.0*d-110.0*t+sin(4.0*swirl))*exp(-2.0*d);
	float wave = ripples*smoothstep(0.18,0.25,t)*(1.0-smoothstep(0.5,0.79,t));
	NORMAL = normalize(NORMAL+vec3(p.x,0.0,p.y)*wave*0.86);
	ALBEDO = mix(vec3(0.024,0.166,0.22),vec3(0.32,0.134,0.038),muddiness);
	ROUGHNESS = 0.12+0.21*muddiness;
	EMISSION = vec3(0.19,0.37,0.39)*max(wave,0.0);
	ALPHA = 0.59+0.37*muddiness;
}
