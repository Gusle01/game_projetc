shader_type spatial;

// The lodge is a separate interior. Project two layers of distant hills
// through the pane with view-dependent parallax, without another viewport.
uniform vec3 sky_color : source_color;
uniform float daylight;
uniform float rain;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 pos;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}

float treeline(float x, float h) {
	float index = floor(x);
	float size = 0.35+0.65*fract(sin(index*121.71)*472.3);
	float f = h/size;
	float reach = (1.0-f)*(0.34+0.12*fract(f*5.5));
	return (1.0-smoothstep(reach-0.05,reach+0.05,abs(fract(x)-0.5)))*(1.0-smoothstep(0.94,1.0,f));
}

void fragment() {
	vec3 ray = mat3(INV_VIEW_MATRIX)*(-VIEW);
	vec2 uv = pos.zy;
	vec4 glass = texture(grain,uv*0.63);
	float x = ray.z+pos.z*0.025+0.011*glass.g;
	float y = ray.y+0.05*(pos.y-2.3)+0.009*glass.g;
	float hill = 0.106*sin(x*8.0)+0.049*sin(x*18.0)+0.046*texture(grain,vec2(x*1.6,0.2)).r;
	vec3 skyline = mix(sky_color*1.7,sky_color*0.68,smoothstep(0.04,0.57,y));
	skyline *= 1.0-0.4*(1.0-smoothstep(hill-0.025,hill+0.01,y));
	float near_x = x+0.077*pos.z;
	float crest = 0.07*sin(near_x*6.0)-0.13;
	float forest = max(1.0-smoothstep(crest-0.01,crest+0.01,y),treeline(near_x*14.0,(y-crest)*3.3));
	skyline = mix(skyline,sky_color*vec3(0.19,0.34,0.28),forest*(0.88-0.34*rain));
	float streak = texture(grain,uv*vec2(3.2,0.14)).g;
	float haze = 0.13*glass.r+rain*(0.08+0.42*streak);
	EMISSION = mix(skyline,sky_color,haze)*(0.52+0.59*daylight);
	ALBEDO = vec3(0.055,0.081,0.093);
	ROUGHNESS = 0.22+0.27*glass.g;
}
