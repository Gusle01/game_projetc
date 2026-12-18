shader_type spatial;
render_mode unshaded, cull_disabled;
uniform bool quiet = false;
uniform bool hot = false;
void fragment(){
	float t = quiet ? 0.0 : TIME * (hot ? 0.24 : 0.88);
	float x = UV.x + 0.013 * sin(UV.y*17.0-t*15.0);
	float y = UV.y - t;
	float ribbons = sin(x*31.0+sin(y*5.0)) + 0.42*cos(x*80.0-y*4.0);
	float streak = smoothstep(0.5,1.3,ribbons + 0.35*sin(y*27.0+x*8.0));
	float foam = smoothstep(0.85,1.0,UV.y+0.05*sin(x*27.0+t*10.0));
	vec3 base = hot ? vec3(0.84,0.08,0.01) : vec3(0.015,0.32,0.59);
	vec3 bright = hot ? vec3(1.0,0.74,0.12) : vec3(0.68,0.98,1.0);
	ALBEDO = mix(base,bright,clamp(0.29+0.14*ribbons+streak*0.43+foam,0.0,1.0));
}
