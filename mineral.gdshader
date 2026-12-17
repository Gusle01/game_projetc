shader_type spatial;

// Broad facet reflections follow the viewer without animated flashes.
uniform vec3 tint : source_color;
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
	ALBEDO = body;
	ROUGHNESS = crystal ? 0.28 : 0.32;
	METALLIC = crystal ? 0.15 : 0.57;
	EMISSION = body * (crystal ? 0.52 : 0.26)
		+ lustre * (0.27*stripe + 0.26*rim + 0.09*height);
}
