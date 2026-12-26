shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform bool alloy;
varying vec3 p;
void vertex(){
	p = VERTEX + MODEL_MATRIX[3].xyz;
}
void fragment(){
	vec2 q = p.xy + p.z*vec2(0.47,-0.87);
	vec4 bed = texture(grain,q*0.88);
	vec4 fine = texture(grain,q*7.8);
	float pit = smoothstep(0.51,0.79,bed.a+fine.g*0.35);
	float patina = smoothstep(0.40,0.77,bed.g+fine.r*0.25);
	vec3 base = tint*(0.54+bed.r*0.8+fine.g*0.28);
	if (alloy) {
		base = mix(base,vec3(0.082,0.09,0.061),0.61*patina);
		METALLIC = 0.78-0.49*patina;
		ROUGHNESS = 0.37+0.32*patina;
	} else {
		ROUGHNESS = 0.72+0.23*bed.b;
	}
	ALBEDO = base*(1.0-0.48*pit);
	AO = 1.0-0.42*pit;
	float h = fine.g*0.19+bed.r*0.47-pit*0.33;
	NORMAL = normalize(NORMAL+clamp(vec3(-dFdx(h),dFdy(h),0.0),vec3(-0.21),vec3(0.21)));
}
