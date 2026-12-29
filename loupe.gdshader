shader_type canvas_item;
uniform vec2 lens = vec2(0.5);
uniform float aspect = 1.6;
uniform bool active = false;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (active) {
		vec2 d = UV-lens;
		float r = length(d*vec2(aspect,1.0));
		float rim = smoothstep(0.181,0.187,r)*(1.0-smoothstep(0.196,0.202,r));
		vec4 detail = texture(TEXTURE,lens+d*(0.41+0.07*smoothstep(0.145,0.185,r)));
		detail.rgb += vec3(0.055,0.084,0.095)*smoothstep(0.1,0.19,r);
		base = mix(base,detail,1.0-smoothstep(0.184,0.19,r));
		base = mix(base,vec4(0.95,0.77,0.47,1.0),rim);
	}
	COLOR = base;
}
