shader_type canvas_item;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;

void fragment() {
	vec2 p = UV-0.5;
	float d = length(p);
	vec2 span = vec2(dFdx(SCREEN_UV.x)/dFdx(UV.x),dFdy(SCREEN_UV.y)/dFdy(UV.y));
	vec3 rock = textureLod(scene,SCREEN_UV-p*span*(0.5+0.13*d*d),0.0).rgb;
	float shine = 0.5+0.5*dot(normalize(p+0.00001),vec2(-0.6,-0.8));
	vec3 brass = mix(vec3(0.25,0.17,0.11),vec3(1.0,0.86,0.57),shine);
	vec3 rim = mix(vec3(0.055,0.065,0.07),brass,smoothstep(0.466,0.473,d)*(1.0-smoothstep(0.481,0.49,d)));
	rock *= 1.0-0.26*smoothstep(0.37,0.46,d);
	rock += vec3(0.13,0.18,0.2)*pow(shine,9.0)*smoothstep(0.32,0.46,d);
	COLOR = vec4(mix(rock,rim,smoothstep(0.454,0.46,d)),1.0-smoothstep(0.49,0.50,d));
}
