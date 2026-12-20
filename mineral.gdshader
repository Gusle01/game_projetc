shader_type spatial;

// Broad facet reflections follow the viewer without animated flashes.
uniform vec3 tint : source_color;
uniform sampler2D geology : repeat_enable, filter_linear_mipmap;
uniform float grade = 0.0;
uniform bool copper = false;
uniform bool coin = false;
uniform bool rough_ore = false;
uniform bool crystal = false;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = reflect(-VIEW, n);
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	float band = dot(r, normalize(vec3(0.38, 0.86, -0.24)));
	float stripe = 1.0 - smoothstep(0.03, 0.19, abs(band - 0.36));
	float facet = 0.5 + 0.5*dot(n,normalize(vec3(-0.6,0.7,0.3)));
	float height = smoothstep(-0.22,0.25,local.y);
	vec3 body = tint * (0.40 + 0.37*facet + 0.23*height);
	vec3 lustre = mix(tint,vec3(1.0),crystal ? 0.61 : 0.34);
	vec2 sample_at = local.xy + local.z*vec2(-0.71,0.63);
	vec4 grain = texture(geology,sample_at*1.75);
	float fleck = smoothstep(0.39,0.61,grain.g+0.25*(grain.b-0.5));
	if (rough_ore) {
		vec4 grit = texture(geology, sample_at*6.3);
		float seam = abs(sin(23.0*local.y+local.x*11.0-local.z*8.0+grain.r*5.0+grit.g));
		float field = grain.g+0.3*(grit.r-0.5)+0.12*(grain.b-0.5)+0.24*(0.6-seam)+grade*0.034;
		fleck = smoothstep(0.47,0.55,field);
		vec3 host = vec3(0.125,0.115,0.106)*(0.22+grain.r+0.54*grit.r);
		if (copper) host = mix(host,vec3(0.04,0.26,0.19),smoothstep(0.37,0.50,field)*0.78);
		body = mix(host,body*(0.44+1.28*grit.r),fleck)*(1.0-grain.a*0.44);
		lustre *= 0.10+0.9*fleck;
		AO = 1.0-0.52*grain.a;
		NORMAL = normalize(n+vec3(dFdx(field),dFdy(field),0.0)*0.55);
	} else if (crystal) {
		float plane = local.y+0.28*local.x+0.018*grain.g;
		float cloud = smoothstep(0.50,0.69,grain.r+0.12*grain.a);
		float line = pow(0.5+0.5*sin(plane*146.0),10.0);
		body *= 0.68+0.53*height+0.2*grain.b;
		body = mix(body,lustre,0.24*cloud+0.11*line);
		body = mix(vec3(0.12,0.11,0.10)*(0.46+grain.r),body,smoothstep(-0.25,-0.1,plane+0.14*(grain.g-0.5)+0.025*grade));
		lustre *= 0.64+height*0.52;
	} else {
		body *= 0.84+0.28*grain.g-0.12*grain.a;
	}
	if (coin && abs(local.y)>0.034) {
		vec2 face = local.xz;
		float d = length(face);
		float rim_line = 1.0-smoothstep(0.002,0.009,abs(d-0.184));
		float beading = smoothstep(0.24,0.8,cos(atan(face.y,face.x+0.00001)*32.0));
		float border = beading*(1.0-smoothstep(0.002,0.011,abs(d-0.208)));
		float stamp = abs(face.x)+0.69*abs(face.y);
		float seal = 1.0-smoothstep(0.004,0.013,abs(stamp-0.082));
		body *= 0.66+0.38*grain.g+0.19*grain.b+0.55*border-0.53*rim_line-0.46*seal;
	}
	ALBEDO = body;
	ROUGHNESS = crystal ? 0.17+0.16*grain.g : (rough_ore ? 0.89-0.62*fleck : 0.38);
	METALLIC = crystal ? 0.15 : (rough_ore ? 0.71*fleck : 0.57);
	EMISSION = body * (crystal ? 0.19 : 0.075)
		+ lustre * (0.14*stripe + 0.16*rim + 0.035*height);
}
