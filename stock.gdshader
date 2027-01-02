shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;
void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 uv = pos.xy + pos.z*vec2(0.57,-0.8);
	vec4 patina = texture(grain,uv*2.6);
	float metal = COLOR.a;
	ALBEDO = COLOR.rgb*(0.81+0.38*patina.r+0.12*patina.g-0.10*patina.a);
	ROUGHNESS = 0.73-0.42*metal+0.16*patina.a;
	METALLIC = 0.52*metal;
}
