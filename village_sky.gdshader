shader_type sky;

uniform float daylight = 1.0;
uniform float dusk = 0.0;
uniform float cloud = 0.0;
uniform vec3 disc;
uniform vec3 moon;

float random_cell(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031,0.11369,0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x+q.y)*q.z);
}

float cloud_layer(vec2 p){
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0),vec2(1.0),fract(p));
	return mix(mix(random_cell(i),random_cell(i+vec2(1,0)),f.x),
		mix(random_cell(i+vec2(0,1)),random_cell(i+vec2(1,1)),f.x),f.y);
}

void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y,0.0);
	vec3 horizon = mix(vec3(0.19,0.24,0.46),vec3(0.86,0.95,1.0),daylight);
	vec3 high = mix(vec3(0.032,0.052,0.19),vec3(0.13,0.46,0.82),daylight);
	horizon = mix(horizon,vec3(1.0,0.57,0.29),dusk);
	high = mix(high,vec3(0.29,0.22,0.51),dusk);
	vec3 sky_color = mix(horizon,high,smoothstep(0.0,0.87,h+0.12));
	sky_color += vec3(0.17,0.035,0.09)*dusk*exp(-abs(h-0.41)*7.0);
	// Stereographic projection keeps the stars continuous around the horizon.
	if (daylight<0.99 && h>0.04) {
		vec2 uv = d.xz/(1.0+h)*77.0;
		vec2 cell = floor(uv);
		float seed = random_cell(cell);
		vec2 delta = fract(uv)-0.18-0.64*vec2(random_cell(cell+2.0),random_cell(cell-7.0));
		float star = 1.0-smoothstep(0.0,0.075+0.075*seed,length(delta));
		sky_color += vec3(1.0,0.95,0.78)*star*step(0.85,seed)*pow(1.0-daylight,2.5)*smoothstep(0.04,0.25,h);
	}
	float sun_dist = length(d-disc);
	float moon_dist = length(d-moon);
	sky_color += vec3(0.52,0.29,0.084)*exp(-sun_dist*5.0)*max(daylight,dusk);
	sky_color = mix(sky_color,vec3(1.0,0.96,0.69),1.0-smoothstep(0.069,0.072,sun_dist));
	sky_color += vec3(0.18,0.25,0.44)*exp(-moon_dist*8.0);
	float shade = smoothstep(0.043,0.046,length(d-normalize(moon+vec3(0.026,0.021,0.0))));
	sky_color = mix(sky_color,vec3(0.99,0.96,0.81),shade*(1.0-smoothstep(0.055,0.058,moon_dist)));

	vec2 plane = d.xz/(h+0.115)*2.7;
	float cover = cloud_layer(plane)*0.56 + cloud_layer(plane*2.3)*0.27 + cloud_layer(plane*5.4)*0.12 + cloud_layer(plane*11.8)*0.05;
	vec3 bank = mix(vec3(0.46,0.56,0.68),vec3(1.0,0.98,0.92),smoothstep(0.47,0.74,cover));
	sky_color = mix(sky_color,bank,daylight*smoothstep(0.03,0.27,h)*smoothstep(0.49,0.67,cover));
	vec3 weather_sky = mix(sky_color,mix(vec3(0.29,0.37,0.51),vec3(0.70,0.78,0.82),1.0-h)*(0.39+daylight*0.61),cloud*0.92);
	// A deep shaft can extend beyond the camera far plane.
	COLOR = mix(weather_sky,vec3(0.016,0.021,0.036),smoothstep(0.4,0.8,-d.y));
}
