shader_type spatial;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform int grain_axis;
varying vec3 local;
void vertex(){
	local = VERTEX;
}
void fragment(){
	vec3 wood = grain_axis==0 ? local.yzx : (grain_axis==1 ? local.xzy : local.xyz);
	float lengthwise = wood.z;
	vec2 across = wood.xy;
	vec2 q = vec2(across.x+across.y*0.81,lengthwise);
	float knot = texture(grain_map,q*vec2(0.98,0.63)).r;
	float rings = length(across+vec2(0.07,-0.11))*427.0+2.9*knot+sin(5.0*lengthwise);
	vec4 grain = texture(grain_map,q*vec2(4.2,0.23)+0.015*knot);
	float fibre = sin(rings)*0.08+0.95*grain.g+0.17*grain.b;
	float old = smoothstep(0.04,0.64,knot);
	ALBEDO = tint * (0.23+fibre) * mix(vec3(0.66,0.58,0.51),vec3(0.9,0.89,0.79),old);
	ROUGHNESS = 0.88;
}
