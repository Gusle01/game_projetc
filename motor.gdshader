shader_type spatial;
uniform float wear_level = 0.0;
uniform float mud = 0.0;
uniform float buildup = 0.0;
uniform vec3 residue : source_color = vec3(0.0);
uniform sampler2D paint : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
varying vec3 local;

void vertex() {
	local = VERTEX;
}
void fragment() {
	vec2 uv = UV*vec2(0.84,0.73);
	vec3 chips = texture(paint,uv).rgb;
	vec3 packed_map = texture(arm,uv).rgb;
	float value = dot(chips,vec3(0.3,0.56,0.14));
	float wear = smoothstep(0.1,0.22,packed_map.b + 1.7*abs(value-0.08)+0.58*(1.0-packed_map.r));
	wear = mix(wear*0.57,1.0,wear_level*smoothstep(0.26,0.72,packed_map.g+0.2*wear));
	float brightness = clamp(0.66+4.8*(value-0.08),0.18,1.05);
	vec3 enamel = mix(tint*brightness,vec3(0.085)+chips*0.42,wear);
	// A worn diagonal safety stripe wraps the gearbox.
	float band = abs(local.y+0.113);
	float hashmark = step(0.5,fract(atan(local.x,local.z)*3.82+local.y*25.0));
	if (band<0.020) {
		enamel = mix(enamel,mix(vec3(0.025),vec3(0.88,0.52,0.095),hashmark),0.91-0.7*wear);
	}
	// Grease collects at the casing joints and in the grooves of the grip.
	float joint = 1.0-smoothstep(0.001,0.004,abs(abs(local.y)-0.081));
	float ribs = smoothstep(0.64,0.98,cos(atan(local.x,local.z)*36.0));
	float grip = smoothstep(0.135,0.148,abs(local.y))*ribs;
	// Machined seams under the end rings and the shadow of the cooling grille.
	float lip = min(abs(local.y-0.105),abs(local.y+0.134));
	float channel = 1.0-smoothstep(0.001,0.0035,abs(lip-0.007));
	float shade = 1.0-smoothstep(0.0,0.021,lip);
	enamel *= 1.0-0.34*shade-0.37*channel;
	AO = clamp(packed_map.r-0.27*shade-0.34*joint,0.16,1.0);
	ALBEDO = enamel*(0.89-0.55*joint-0.42*grip);
	METALLIC = mix(0.19,0.78,wear);
	ROUGHNESS = clamp(packed_map.g*0.81+0.15,0.35,0.95);
	// Short diagonal cuts expose steel under worn enamel. Fade subpixel lines.
	float line = local.y+0.32*local.x-0.18*local.z;
	float width = max(0.00015,fwidth(line));
	float cut = abs(fract(line*64.0)-0.5)/64.0;
	float score = (1.0-smoothstep(0.00025,0.00055+width,cut))*min(1.0,0.0007/width);
	score *= wear_level*smoothstep(0.37,0.71,packed_map.g+0.21*chips.r)*(1.0-grip);
	ALBEDO = mix(ALBEDO,vec3(0.54,0.56,0.59),score);
	METALLIC = mix(METALLIC,0.91,score);
	ROUGHNESS = mix(ROUGHNESS,0.29,score);
	float grit = buildup*smoothstep(0.33,0.76,packed_map.g+0.38*(1.0-packed_map.r))*0.71;
	float trapped = clamp(joint+grip+0.32*(1.0-packed_map.r),0.0,1.0);
	grit = max(grit,buildup*trapped*0.93);
	ALBEDO = mix(ALBEDO,residue*(0.76+0.36*trapped),grit);
	float slurry = mud*smoothstep(0.21,0.78,grit+0.32*trapped);
	ALBEDO *= 1.0-0.39*slurry;
	ROUGHNESS = mix(mix(ROUGHNESS,0.96,grit),0.23,slurry);
	METALLIC *= 1.0-grit;
	NORMAL_MAP = texture(bump,uv).rgb;
	NORMAL_MAP_DEPTH = 0.63;
	EMISSION = ALBEDO*0.09;
}
