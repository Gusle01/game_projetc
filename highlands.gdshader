shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying float slope;
void vertex() {
	pos = VERTEX;
	slope = NORMAL.y;
}
void fragment() {
	vec3 stone = texture(rock,vec2(pos.x+pos.z*0.56,pos.y+pos.z*0.24)*0.12).rgb;
	vec3 pine = vec3(0.046,0.087,0.046)*(0.53+stone.g*3.0);
	vec3 scree = stone*vec3(0.75,0.78,0.81);
	float snow = smoothstep(0.64,1.04,COLOR.g+0.4*(slope-0.6)+0.55*stone.r);
	vec3 terrain = mix(scree,pine,smoothstep(0.46,0.85,slope)*(1.0-COLOR.g));
	terrain = mix(terrain,vec3(0.61,0.69,0.74),snow);
	vec3 floor_color = texture(soil,pos.xz*0.31).rgb*vec3(0.34,0.49,0.23);
	terrain = mix(terrain,floor_color,(1.0-smoothstep(16.0,29.0,length(pos.xz)))*smoothstep(0.25,0.66,slope));
	ALBEDO = mix(terrain,vec3(0.18,0.25,0.32),COLOR.r*0.36);
	ROUGHNESS = 0.97;
}
