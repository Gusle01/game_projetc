shader_type sky;

uniform float daylight = 1.0;
uniform float dusk = 0.0;
uniform float cloud = 0.0;
uniform float drift = 0.0;
uniform bool reduced = false;
uniform vec3 disc;
uniform sampler2D cloud_map : repeat_enable, filter_linear_mipmap;

float random_cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.11369,0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x+q.y)*q.z);
}

float field(vec2 uv, float lod) {
	return textureLod(cloud_map,uv,lod).r;
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.0);
	float sun_dist = length(d-disc);
	float solar = smoothstep(-0.08,0.055,disc.y);
	float horizon_sun = exp(-sun_dist*1.8);
	float clear = 1.0-cloud;
	float gold = dusk*clear;
	vec3 horizon = mix(vec3(0.045,0.075,0.16),vec3(0.68,0.86,1.03),daylight);
	vec3 zenith = mix(vec3(0.006,0.012,0.048),vec3(0.032,0.165,0.43),daylight);
	horizon = mix(horizon,vec3(1.05,0.36,0.128)*(0.75+2.3*horizon_sun),gold);
	zenith = mix(zenith,vec3(0.078,0.096,0.25),gold*0.82);
	vec3 air = mix(horizon,zenith,1.0-exp(-3.15*h));
	air += vec3(0.51,0.112,0.061)*gold*exp(-abs(h-0.28)*5.0);
	vec3 sun_color = mix(vec3(1.0,0.92,0.74),vec3(1.0,0.31,0.066),gold);
	float halo = 0.37*exp(-sun_dist*3.5)+1.2*exp(-sun_dist*14.0);
	air += sun_color*halo*solar*clear;
	vec3 sky_color = air;
	if (daylight<0.99 && h>0.015) {
		vec2 uv = d.xz/(1.0+h)*104.0;
		vec2 cell = floor(uv);
		float seed = random_cell(cell);
		vec2 delta = fract(uv)-0.18-0.64*vec2(random_cell(cell+2.0),random_cell(cell-7.0));
		float star = 1.0-smoothstep(0.0,0.065+0.07*seed,length(delta));
		sky_color += vec3(0.94,0.96,1.0)*star*step(0.91,seed)*pow(1.0-daylight,2.5)*smoothstep(0.04,0.3,h);
		float moon_dist = length(d+disc);
		float shadow = length(d-normalize(-disc+vec3(0.021,0.009,0.0)));
		float moon = (1.0-smoothstep(0.022,0.025,moon_dist))*smoothstep(0.021,0.024,shadow);
		sky_color += vec3(0.42,0.59,0.94)*(0.36*exp(-moon_dist*9.0)+moon*2.4);
	}

	// Two cloud decks. Sample toward the light for shaded bases and silver edges.
	float lod = 2.0*(1.0-smoothstep(0.02,0.32,h));
	vec2 uv = d.xz/(h+0.14)*0.154+vec2(0.174,0.61);
	vec2 wind = vec2(0.0032,0.0016)*drift;
	vec2 p = uv+wind;
	float shape = field(p,lod);
	float detail = field(p*3.81-wind*0.37,lod+0.6);
	float density = shape*0.74+detail*0.26+cloud*0.28;
	float bank = smoothstep(0.487,0.635,density)*smoothstep(0.01,0.16,h);
	float shade = field(p+disc.xz*0.022,lod+0.6);
	float lit = clamp(0.39+1.34*(shape-shade)+1.92*(0.62-density)+0.31*(detail-0.5),0.0,1.0);
	vec3 base = mix(vec3(0.023,0.033,0.075),vec3(0.24,0.32,0.47),daylight);
	vec3 bright = mix(vec3(0.072,0.105,0.18),vec3(1.10,1.065,1.01),daylight);
	base = mix(base,vec3(0.21,0.12,0.19),gold);
	bright = mix(bright,vec3(1.38,0.47,0.135)*(0.59+1.8*horizon_sun),gold);
	vec3 vapor = mix(base,bright,lit);
	if (!reduced) {
		float wisps = field(uv*vec2(1.35,4.2)+wind*0.42,lod);
		sky_color = mix(sky_color,bright,0.18*smoothstep(0.5,0.81,wisps)*smoothstep(0.04,0.47,h));
		float feather = field(p*8.6+wind*0.23,lod+0.7);
		vapor *= 0.81+0.38*feather;
		vapor += sun_color*(1.0-bank)*exp(-sun_dist*4.0)*solar*1.34;
	}
	vec3 storm = mix(vec3(0.032,0.046,0.086),vec3(0.235,0.29,0.37),daylight);
	vapor = mix(vapor,storm*(0.61+lit+0.42*detail),cloud);
	sky_color = mix(sky_color,storm*(1.48-0.69*h),cloud);
	sky_color = mix(sky_color,vapor,bank*0.96);
	sky_color += sun_color*solar*clear*(1.0-0.97*bank)*((1.0-smoothstep(0.014,0.017,sun_dist))*11.0+2.4*exp(-sun_dist*43.0));
	COLOR = mix(sky_color,vec3(0.016,0.021,0.036),smoothstep(0.4,0.8,-d.y));
}
