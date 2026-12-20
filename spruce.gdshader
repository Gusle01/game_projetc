shader_type spatial;
render_mode cull_disabled;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap;

void fragment() {
	vec4 grain = texture(detail_map,UV*0.36);
	// Taper each half-bough into smaller sprays. Smooth the cutout at distance.
	float spread = abs(UV.x);
	float needles = sin(66.0*UV.y - 27.0*spread + 5.0*grain.g);
	float gaps = spread + 0.21*needles + 0.46*(grain.b-0.5);
	float far_fade = smoothstep(8.0,30.0,length(VERTEX));
	ALPHA = 1.0 - smoothstep(0.54,0.86,gaps+0.24*far_fade);
	ALPHA_SCISSOR_THRESHOLD = 0.49;
	ALBEDO = COLOR.rgb*(0.67+grain.g*0.8+0.12*needles);
	ROUGHNESS = 0.94;
}
