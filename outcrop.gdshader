shader_type spatial;

uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
varying vec3 face;

void vertex(){
	pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = MODEL_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec3 n = normalize(face);
	vec3 w = pow(abs(n),vec3(4.0));
	w /= max(0.001,w.x+w.y+w.z);
	vec3 p = pos*0.38;
	vec3 rock = texture(cliff,p.zy).rgb*w.x+texture(cliff,p.xz).rgb*w.y+texture(cliff,p.xy).rgb*w.z;
	vec4 a = texture(surface,p.zy);
	vec4 b = texture(surface,p.xz);
	vec4 c = texture(surface,p.xy);
	vec4 wall = a*w.x+b*w.y+c*w.z;
	vec3 slope = vec3(0.0,0.5-a.y,a.x-0.5)*w.x+vec3(b.x-0.5,0,0.5-b.y)*w.y+vec3(c.x-0.5,0.5-c.y,0)*w.z;
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*(slope-n*dot(slope,n))*1.5);
	vec4 patchiness = texture(noise_map,p.xz+p.y*vec2(0.64,0.48));
	float moss = smoothstep(0.48,0.79,patchiness.g+0.22*n.y-0.04*max(0.,pos.y-1.));
	float foot = smoothstep(0.42,1.05,pos.y);
	ALBEDO = rock*mix(vec3(0.83,0.94,0.98),vec3(0.52,0.81,0.35),moss)*(0.48+0.52*foot);
	ROUGHNESS = clamp(wall.a+0.14*moss,0.38,1.0);
	AO = wall.b;
}
