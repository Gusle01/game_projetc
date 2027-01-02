shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform bool still = false;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}
void fragment(){
	float t = still ? 0.0 : TIME;
	vec2 p = world.xz;
	float wave = sin(14.0*p.x + t*1.8 + 2.0*sin(p.y*5.0+t));
	float crosswave = cos(18.0*p.y - t*2.1 + sin(p.x*8.0));
	float r = length(UV-0.5)*2.0+0.026*wave+0.017*crosswave;
	float foam = smoothstep(0.82,0.94,r)*(0.4+0.27*(wave+crosswave));
	NORMAL = normalize(mat3(VIEW_MATRIX)*vec3(wave*0.055,1.0,crosswave*0.063));
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	ALBEDO = vec3(0.032,0.17,0.20)+vec3(0.28,0.4,0.41)*max(0.0,foam);
	EMISSION = vec3(0.06,0.16,0.21)*(0.22+rim+0.24*max(0.0,wave*crosswave));
	ROUGHNESS = 0.17;
	ALPHA = (0.54+0.29*rim)*(1.0-smoothstep(0.9,1.0,r));
}
