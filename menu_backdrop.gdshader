shader_type canvas_item;
render_mode unshaded;
uniform float fade = 1.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec3 world = textureLod(screen_texture, SCREEN_UV, 3.6).rgb;
	vec2 offset = SCREEN_UV - vec2(0.5);
	float shade = 0.69 + 0.33 * dot(offset, offset);
	COLOR = vec4(mix(world, vec3(0.025,0.087,0.134),shade),fade);
}
