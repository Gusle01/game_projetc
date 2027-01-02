shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float heat = 0.0;
uniform float silt = 0.0;
uniform bool liquid_metal = false;
uniform bool hearth = false;
uniform bool window = false;
uniform vec3 alloy : source_color = vec3(0.82,0.41,0.21);
varying vec3 local;

void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 p = window ? vec2(local.x,-local.z) : local.xy+vec2(0.41,0.71)*local.z;
	vec2 flow = vec2(0.04*clock,0.35*clock);
	float n = texture(grain,p*2.2+flow).r;
	float grit = texture(grain,p*5.4-flow*0.87).g;
	float eddy = texture(grain,p*1.35+vec2(n,grit)*0.19+flow).r;
	if (liquid_metal) {
		float skin = smoothstep(0.26,0.79,eddy*0.7+grit*0.3);
		float ember = heat;
		if (hearth) {
			float level = 0.07+eddy*0.16+n*0.055;
			ember *= 0.16+0.84*(1.0-smoothstep(level-0.17,level+0.05,p.y));
		}
		vec3 hot = mix(vec3(1.0,0.026,0.002),vec3(1.0,0.39,0.035),skin);
		ALBEDO = mix(alloy*(0.36+0.52*n),hot*0.27,ember);
		EMISSION = hot*ember*(0.45+1.64*skin);
		METALLIC = 0.76*(1.0-ember);
		ROUGHNESS = 0.29+0.18*grit;
	} else {
		float wave = p.y-0.018*sin(p.x*24.0+clock*7.0)-0.045*(eddy-0.5);
		vec3 muddy = mix(vec3(0.018,0.22,0.27),vec3(0.19,0.074,0.019),silt);
		vec3 water = muddy*(0.45+1.15*eddy);
		float froth = smoothstep(0.62,0.76,n*0.45+grit*0.55);
		if (window) {
			water = mix(water,vec3(0.006,0.024,0.032),smoothstep(-0.004,0.003,wave));
			froth += 0.52*(1.0-smoothstep(0.0,0.018,abs(wave)))*n;
		}
		ALBEDO = water+vec3(0.54,0.77,0.81)*froth;
		ROUGHNESS = 0.14+0.12*grit;
		EMISSION = ALBEDO*0.24;
	}
}
