shader_type spatial;

uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform bool vertical = false;
uniform bool plaster = false;
uniform bool polished = false;
varying vec3 pos;
varying vec3 face;

void vertex() {
	pos = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz - vec3(60.0,0.0,0.0);
	face = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	// Box faces share one room-space grain, including the floor at the door.
	vec3 n = normalize(face);
	vec3 u = abs(n.x) > 0.5 ? vec3(0,0,-sign(n.x)) : vec3(sign(n.z),0,0);
	if (abs(n.y)>0.5) u = vec3(1,0,0);
	vec3 v = cross(n,u);
	if (vertical) { u = v; v = cross(n,u); }
	vec2 uv = vec2(dot(pos,u),-dot(pos,v));
	vec4 grit = texture(noise_map,uv*0.48);
	float foot = smoothstep(0.0,0.5,pos.y);
	float damp = (1.0-foot)*(1.0-abs(n.y));
	float cavity = smoothstep(0.0,0.35,min(6.0-abs(pos.z),7.0-abs(pos.x)));
	if (plaster) {
		vec4 chips = texture(noise_map,uv*2.6);
		float relief = 0.65*grit.g+0.35*chips.r;
		float scuff = smoothstep(0.6,0.76,relief+0.13*damp+grit.a*0.13);
		ALBEDO = mix(tint*(0.43+relief),vec3(0.24,0.18,0.12),scuff*0.58);
		ALBEDO *= 1.0-0.43*damp-0.24*grit.a;
		ROUGHNESS = 0.75+0.18*chips.g;
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*(u*(chips.r-0.5)+v*(chips.g-0.5))*0.38);
	} else {
		vec2 st = uv * (vertical ? vec2(0.29,0.17) : vec2(0.26,0.32));
		vec3 albedo = texture(planks,st).rgb;
		vec3 surface = texture(orm,st).rgb;
		vec2 bump = texture(grain,st).rg*2.0-1.0;
		vec3 slope = mat3(VIEW_MATRIX)*(u*bump.x+v*bump.y);
		NORMAL = normalize(NORMAL+slope*(polished ? 0.53 : 0.86));
		ALBEDO = albedo*tint*1.68*(0.8+grit.g*0.4);
		ROUGHNESS = clamp(surface.g*(polished ? 0.56 : 0.92),0.25,0.95);
		AO = surface.r;
	}
	if (abs(n.y)>0.5) ALBEDO *= 0.52+0.48*cavity;
}
