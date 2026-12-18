shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
uniform vec3 aim;
uniform float blast_radius = 0.0;
uniform float fracture = 0.0;
uniform float lamp_power = 0.0;
uniform int source_count = 0;
uniform vec4 sources[3];

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash21(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash21(cell), hash21(cell+vec2(1,0)), w.x),
		mix(hash21(cell+vec2(0,1)), hash21(cell+vec2(1,1)), w.x), w.y);
}

void fragment() {
	vec2 p = world.xz + world.y * vec2(0.72,-1.21);
	float bed = noise2(p*1.4);
	float grain = noise2(p*14.0 + bed);
	float grit = hash21(floor(p*70.0));
	float grass = smoothstep(0.22,0.50,world.y);
	float rock = smoothstep(4.7,5.3,-world.y);
	float wave = world.y*9.0 + bed*2.6 + 0.3*grain + sin(world.z*0.7);
	float seam = smoothstep(0.82,1.0,sin(wave));
	vec3 base = mix(COLOR.rgb,mix(vec3(0.29,0.51,0.21),vec3(0.57,0.69,0.27),noise2(p*0.48)),grass);
	base *= 0.82 + bed*0.19 + grain*0.16 + (grit-0.5)*0.085;
	base += grass * vec3(0.07,0.042,0.0) * smoothstep(0.3,0.8,bed);
	base *= 1.0 + seam * (0.09+rock*0.15) * (1.0-grass);
	// Broken strata with a narrow sunlit lip. Attenuate fine detail in the distance.
	float near_wall = (1.0-grass)*(1.0-smoothstep(3.0,10.0,length(VERTEX)));
	float relief = 0.0;
	if (near_wall > 0.0) {
		float fault = noise2(p*3.7 + bed*1.35);
		float vein = abs(fault-0.49 + (grain-0.5)*0.075);
		float cut = (1.0-smoothstep(0.008,0.041,vein))*smoothstep(0.37,0.72,bed);
		float lip = 1.0-smoothstep(0.0,0.026,abs(vein-0.047));
		base *= 1.0+near_wall*(0.22*(fault-0.5)+rock*(0.085*lip-0.25*cut));
		relief = near_wall*(0.011*fault+0.003*grain+rock*(0.005*seam-0.0025*cut));
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float determinant = dot(dx,r1);
	vec3 slope = r1*dFdx(relief)+r2*dFdy(relief);
	NORMAL = normalize(NORMAL-sign(determinant)*slope/max(abs(determinant),0.000001));
	if (blast_radius > 0.0) {
		float d = distance(world, aim);
		float edge = 1.0 - smoothstep(0.025, 0.09, abs(d-blast_radius));
		float zone = 1.0 - smoothstep(blast_radius-0.05, blast_radius, d);
		float bands = step(0.87, fract((world.x+world.z-world.y)*2.3));
		base = mix(base,vec3(0.96,0.32,0.05),zone*(0.24+0.16*bands));
		EMISSION = vec3(1.0,0.51,0.08)*(edge+zone*0.09);
	}
	if (fracture > 0.0) {
		vec3 offset = world-aim;
		float d = length(offset);
		vec2 uv = offset.xz + offset.y*vec2(0.72,-1.21);
		float angle = atan(uv.y,uv.x+0.00001);
		float fissure = abs(sin(3.0*angle + 0.95*noise2(uv*17.0) + sin(angle*5.0)*0.7));
		float extent = fracture*(0.46+0.25*noise2(uv*4.0));
		base *= 1.0 - 0.84*(1.0-smoothstep(0.008,0.027,fissure*d))*(1.0-smoothstep(extent*0.6,extent,d));
	}
	// A soft central hotspot keeps rock faces readable in the compatibility renderer.
	if (lamp_power>0.0) {
		float cone = 0.65*smoothstep(0.72,0.98,VIEW.z)+0.35*smoothstep(0.94,1.0,VIEW.z);
		float reach = 1.0-smoothstep(2.0,10.0,length(VERTEX));
		float diffuse = max(0.0,dot(NORMAL,VIEW));
		EMISSION += (base*vec3(0.48,0.40,0.32)+vec3(0.036,0.026,0.016))*cone*reach*lamp_power*(0.35+0.65*diffuse);
	}
	// Soft reflected light on nearby stone. A negative radius denotes a cool electric lamp.
	for (int i = 0; i < source_count; i++) {
		vec3 delta = sources[i].xyz - world;
		float radius = abs(sources[i].w);
		float range_fade = 1.0 - smoothstep(0.0, radius * 0.8, length(delta));
		float facing = max(0.0, dot(NORMAL, normalize(mat3(VIEW_MATRIX) * delta)));
		vec3 hue = sources[i].w < 0.0 ? vec3(0.29,0.76,0.96) : vec3(1.0,0.44,0.13);
		EMISSION += (base * 0.75 + vec3(0.055)) * hue * range_fade * (0.25+facing);
	}
	ALBEDO = base;
	ROUGHNESS = 0.94 - rock*near_wall*(0.14+0.12*seam);
}
