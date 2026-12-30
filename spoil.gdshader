shader_type spatial;
render_mode cull_disabled;

uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
instance uniform float moisture = 0.0;
instance uniform float stones = 0.0;
instance uniform float density = 2.0;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local = VERTEX;
	axis = NORMAL;
}

void fragment(){
	vec3 w = abs(axis);
	w *= w;
	w *= w;
	w /= max(0.001,dot(w,vec3(1.0)));
	vec3 p = local*density;
	vec3 bed = texture(sand,p.zy).rgb*w.x + texture(sand,p.xz).rgb*w.y + texture(sand,p.xy).rgb*w.z;
	vec4 a = texture(relief,p.zy);
	vec4 b = texture(relief,p.xz);
	vec4 c = texture(relief,p.xy);
	vec4 detail = a*w.x+b*w.y+c*w.z;
	vec3 slope = vec3(0.0,a.y-0.5,a.x-0.5)*w.x+vec3(b.x-0.5,0.0,b.y-0.5)*w.y+vec3(c.x-0.5,c.y-0.5,0.0)*w.z;
	vec2 uv = vec2(p.x+p.z*0.46,p.y+p.z*0.83);
	vec4 grit = texture(grain,uv*2.7);
	float stone = max(stones*0.78,COLOR.b);
	float wet = moisture*(1.0-stone);
	vec3 soil = bed*vec3(0.86,0.52,0.31)*(0.52+0.89*grit.g);
	float slate = dot(texture(rock,uv*0.55).rgb,vec3(0.3,0.59,0.11));
	vec3 gravel = vec3(0.86,0.93,1.02)*(0.046+slate*1.35)*(0.55+grit.r);
	ALBEDO = mix(soil,gravel,stone)*COLOR.r*(1.0-0.48*wet);
	ROUGHNESS = clamp(detail.a*0.42+0.57-wet*(0.32+0.19*grit.r),0.23,1.0);
	AO = clamp(detail.b*(0.62+grit.a*0.53),0.23,1.0);
	vec3 perturb = mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*slope;
	NORMAL = normalize(NORMAL+1.7*(perturb-NORMAL*dot(perturb,NORMAL))/max(1.0,length(perturb)*1.65));
}
