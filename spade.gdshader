shader_type spatial;
render_mode cull_disabled;

uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D arm : filter_linear_mipmap_anisotropic;
uniform sampler2D timber : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool steel;
uniform float buried = 0.0;
uniform vec3 insert_tint : source_color = vec3(0.0);
uniform int head_tier = 0;
uniform bool shaft = false;
uniform vec3 grasp = vec3(-2.0);
uniform float wear_level = 0.0;
uniform float mud = 0.0;
uniform float buildup = 0.0;
uniform vec3 residue : source_color = vec3(0.32,0.19,0.12);
varying vec3 local;

void vertex() {
	// Cup the shovel wings while preserving the central digging contact.
	if (!steel && !shaft && VERTEX.y>0.31) {
		float t = clamp((VERTEX.y-0.31)/0.105,0.0,1.0);
		float wing = t*t*(3.0-2.0*t);
		float x = VERTEX.x;
		vec2 slope = vec2(1.16*x*wing,0.58*x*x*6.0*t*(1.0-t)/0.105);
		VERTEX.z += 0.58*x*x*wing;
		NORMAL = normalize(vec3(NORMAL.xy-slope*NORMAL.z,NORMAL.z));
		TANGENT.z += dot(slope,TANGENT.xy);
		TANGENT = normalize(TANGENT);
		BINORMAL = normalize(cross(NORMAL,TANGENT))*sign(dot(cross(NORMAL,TANGENT),BINORMAL));
		// Roll a thicker shoulder into each side of the blade.
		VERTEX += NORMAL*0.0017*wing*smoothstep(0.108,0.14,abs(x));
	}
	local = VERTEX;
}

void fragment() {
	// The view model is drawn close to the eye. Mask just the embedded
	// portion of the cutting edge, keeping the actual terrain collider intact.
	float soil_line = 0.605-buried*0.110+0.008*sin(local.x*49.0);
	if (buried>0.0 && local.y>soil_line) { discard; }
	vec3 base = texture(color_map,UV).rgb;
	vec3 packed_map = texture(arm,UV).rgb;
	float grain = dot(base,vec3(0.3,0.6,0.1));
	float metal = smoothstep(0.13,0.23,local.y);
	float edge = smoothstep(0.53,0.59,local.y+0.92*local.x*local.x+grain*0.045);
	vec2 oak_uv = vec2(0.23+UV.x*0.085,0.12+UV.y*0.72);
	if (shaft) {
		edge = 0.0;
		vec3 oak = texture(timber,oak_uv).rgb;
		float polish = 1.0-smoothstep(0.05,0.17,abs(local.y-0.06));
		base = vec3(0.35,0.157,0.054)*(0.32+4.2*dot(oak,vec3(0.33,0.54,0.13)));
		float grip_zone = max(polish,1.0-smoothstep(0.035,0.108,abs(local.y-0.21)));
		float pore = texture(timber,oak_uv*vec2(5.7,1.8)).r;
		float grain_line = sin(UV.x*88.0+3.6*pore+sin(UV.y*14.0));
		base *= (1.0-0.20*grip_zone)*(0.94+0.13*grain_line+0.25*pore);
		base = mix(base,base*vec3(0.62,0.50,0.43),grip_zone*wear_level);
		float end = smoothstep(0.411,0.415,abs(local.y));
		float rings = sin(920.0*length(local.xz+vec2(0.012,0.004))+pore*4.0);
		base *= 1.0+end*(0.19*rings-0.11);
		float socket = smoothstep(0.226,0.269,local.y)*(1.0-end);
		base *= 1.0-0.46*socket;
		polish = grip_zone;
		packed_map = vec3(0.98,0.74-polish*0.31,0.0);
		metal = 0.0;
	} else if (steel) {
		edge = smoothstep(0.224,0.287,abs(local.x));
		metal = 1.0;
		vec3 brushed = vec3(0.55,0.68,0.75)*(0.18+grain*0.92);
		// Cross-grain oxide on the cheeks, lengthwise polishing on the bevel.
		float mill = texture(timber,local.xy*vec2(1.2,16.0)+local.z*0.71).g;
		float oxide = smoothstep(0.18,0.51,grain+0.22*mill)*(1.0-edge);
		base = mix(brushed*vec3(0.80,0.74,0.67),vec3(0.158,0.098,0.061),oxide*0.42);
		base = mix(base,vec3(0.42,0.45,0.46)*(0.63+0.56*mill),edge*0.74);
		packed_map.g = clamp(packed_map.g+0.23*oxide-0.19*edge,0.0,1.0);
		if (head_tier>0) {
			float bevel = smoothstep(0.17,0.24,abs(local.x));
			vec3 core = head_tier==1 ? vec3(0.33,0.19,0.085) : vec3(0.065,0.096,0.135);
			vec3 tip = head_tier==3 ? vec3(0.21,0.66,0.69) : vec3(0.47,0.53,0.56);
			base = mix(core,tip,bevel)*(0.72+grain*0.83);
			if (head_tier==3) base += bevel*vec3(0.34)*smoothstep(0.63,0.84,packed_map.g);
			edge *= 0.28;
		}
		if (insert_tint.g>0.0) {
			base = mix(base,insert_tint*(0.68+grain*0.53),smoothstep(0.16,0.23,abs(local.x)));
		}
	} else {
		float wing = smoothstep(0.31,0.38,local.y);
		float rim = smoothstep(0.135,0.144,abs(local.x))*wing;
		float grind = smoothstep(0.569,0.589,local.y+0.007*grain);
		edge = max(grind,rim*0.72);
		float press = smoothstep(0.37,0.46,local.y)*(1.0-smoothstep(0.51,0.58,local.y));
		float rib = abs(abs(local.x)-0.064);
		base *= (1.09-0.27*press*(1.0-smoothstep(0.002,0.012,rib)));
		base = mix(base,vec3(0.49,0.50,0.48)*(0.71+grain),edge*0.65);
		packed_map.g = mix(packed_map.g,0.31,edge);
	}
	float dirt = buildup*smoothstep(0.33,0.53,local.y+0.07*packed_map.g)*smoothstep(0.36,0.73,packed_map.g+0.21*grain);
	// Reuse the high frequency normal map for directional abrasion on forged steel.
	if (steel) {
		float grit = texture(arm,UV*vec2(2.0,9.0)).g;
		float score = smoothstep(0.56,0.85,grit)*(0.15+0.48*edge);
		base = mix(base,vec3(0.63,0.65,0.66),score);
		packed_map.g = mix(packed_map.g,0.31,score);
	}
	// A rubbed cutting edge remains brighter than the oxidised cheeks.
	float scratch = smoothstep(0.55,0.78,packed_map.g+0.23*grain);
	float abrasion = edge*(0.36+0.45*scratch);
	vec3 worn = mix(base,vec3(0.41,0.438,0.45),abrasion);
	if (steel) {
		float scale = smoothstep(0.34,0.73,packed_map.g)*(1.0-edge);
		worn *= mix(vec3(1.0),vec3(0.61,0.54,0.50),scale*0.78);
	}
	float smear = smoothstep(0.28,0.61,local.y+0.085*grain+0.026*sin(local.x*80.0));
	dirt = max(dirt,mud*buildup*smear)*(1.0-0.65*abrasion);
	// Scored metal and a polished handle survive washing until repair.
	float rubbed = shaft ? 1.0-smoothstep(0.04,0.21,abs(local.y-0.01)) : 0.25+edge*0.75;
	float cuts = smoothstep(0.67,0.88,texture(arm,UV*vec2(11.0,2.0)).g);
	float patina = wear_level*rubbed;
	worn *= 1.0-patina*(shaft ? 0.48 : 0.30);
	worn = mix(worn,shaft ? vec3(0.34,0.18,0.09) : vec3(0.59,0.58,0.53),patina*cuts);
	// Directional scoring follows the travel of the working edge.
	if (!shaft && wear_level>0.0) {
		vec2 travel = steel ? local.yx : local.xy;
		float lines = abs(sin(travel.x*174.0+travel.y*17.0+grain*1.7));
		float grooves = (1.0-smoothstep(0.018,0.16,lines))*smoothstep(0.25,0.72,grain+cuts*0.36);
		float pitting = smoothstep(0.51,0.84,texture(arm,UV*4.1).r+0.17*grain);
		float resolved = 1.0-smoothstep(0.002,0.011,fwidth(travel.x));
		float scuff = grooves*resolved*wear_level*(0.18+0.82*edge);
		dirt *= 1.0-0.84*scuff;
		float oxide = wear_level*pitting*(1.0-edge)*0.45;
		worn = mix(worn,vec3(0.146,0.065,0.025),oxide);
		packed_map.g = mix(packed_map.g,0.92,oxide);
		worn = mix(worn,vec3(0.72,0.74,0.77),scuff);
		packed_map.g *= 1.0-0.72*scuff;
	}
	float contact = buried*smoothstep(soil_line-0.055,soil_line,local.y);
	ALBEDO = mix(worn,residue*0.52,dirt*0.86)*(1.0-0.68*contact);
	AO = packed_map.r;
	if (!steel && (shaft || local.y<0.29)) {
		float y = shaft ? local.y+0.16 : local.y;
		float guide = abs(y-grasp.y);
		float rear = shaft ? abs(y-grasp.x) : length(vec2(y-grasp.x,local.x));
		float shade = (1.0-smoothstep(0.046,0.106,min(guide,rear)))*(0.35+0.24*grasp.z);
		ALBEDO *= 1.0-shade;
		AO *= 1.0-shade;
	}
	METALLIC = (1.0-dirt)*max(edge*0.68,steel ? metal*0.72 : (shaft ? 0.0 : packed_map.b*0.59));
	ROUGHNESS = clamp(packed_map.g*0.83+0.13+dirt*0.3-edge*0.08-(steel ? metal*0.11 : 0.0),0.46,0.96);
	ROUGHNESS = clamp(ROUGHNESS+patina*(shaft ? -0.17 : 0.16-0.25*cuts),0.25,0.99);
	float paste = mud*smoothstep(0.08,0.74,dirt+0.12*grain*buildup);
	ALBEDO *= 1.0-0.31*paste;
	ROUGHNESS = mix(ROUGHNESS,0.24,paste);
	NORMAL_MAP = shaft ? texture(fibres,oak_uv).rgb : texture(relief,UV).rgb;
	NORMAL_MAP_DEPTH = shaft ? 0.38 : (steel ? 0.64 : 0.92);
	float sheen = pow(max(0.0,dot(reflect(-VIEW,NORMAL),normalize(vec3(0.35,0.81,0.47)))),5.0);
	EMISSION = ALBEDO*(0.046+metal*0.036+sheen*0.08)*(1.0-0.6*dirt);
}
