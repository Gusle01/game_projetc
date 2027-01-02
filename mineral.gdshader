shader_type spatial;

// Broad facet reflections follow the viewer without animated flashes.
uniform vec3 tint : source_color;
uniform sampler2D geology : repeat_enable, filter_linear_mipmap;
uniform float purity = -1.0;
uniform bool split_face = false;
uniform bool rejected = false;
uniform float crack = 0.0;
uniform float water = 0.0;
uniform float cleaned = 0.0;
uniform float polish = 0.0;
// Used only by the fixed-camera workbench. The live mask stays off shared materials.
uniform int work_stage = -1;
uniform sampler2D strokes : filter_linear, repeat_disable;
instance uniform float target_light = 0.0;
instance uniform float brushed = -1.0;
uniform float glow = 0.0;
uniform float grade = 0.0;
uniform bool copper = false;
uniform int ore_id = -1;
uniform bool coin = false;
uniform bool rough_ore = false;
uniform bool crystal = false;
instance uniform float matrix_cover = 0.0;
instance uniform float damage = 0.0;
instance uniform vec4 ore_hit = vec4(0.0);
instance uniform vec3 ore_normal = vec3(0.0,1.0,0.0);
varying vec3 rock_position;
varying vec3 local;
varying vec3 eye_local;
varying vec2 facet_uv;

void vertex() {
	rock_position = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	local = VERTEX;
	// Choose a stable projection per flat face. Oblique facets otherwise
	// stretch tiny inclusions into long lines when the stone is rotated.
	vec3 face_axis = abs(NORMAL);
	facet_uv = face_axis.x>face_axis.y && face_axis.x>face_axis.z ? VERTEX.zy :
		(face_axis.y>face_axis.z ? VERTEX.xz : VERTEX.xy);
	eye_local = transpose(mat3(MODELVIEW_MATRIX)) * -(MODELVIEW_MATRIX*vec4(VERTEX,1.0)).xyz;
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
	if (crystal || rough_ore) sample_at = facet_uv;
	vec4 grain = texture(geology,sample_at*1.75);
	float fleck = smoothstep(0.39,0.61,grain.g+0.25*(grain.b-0.5));
	if (rough_ore) {
		vec4 grit = texture(geology, sample_at*6.3);
		float seam = abs(sin(23.0*local.y+local.x*11.0-local.z*8.0+grain.r*5.0+grit.g));
		float field = grain.g+0.3*(grit.r-0.5)+0.12*(grain.b-0.5)+0.24*(0.6-seam)+grade*0.034;
		float cutoff = purity<0.0 ? 0.51 : mix(0.59,0.29,purity);
		fleck = smoothstep(cutoff-0.04,cutoff+0.04,field);
		vec3 host = vec3(0.125,0.115,0.106)*(0.22+grain.r+0.54*grit.r);
		if (copper) host = mix(host,vec3(0.04,0.26,0.19),smoothstep(0.37,0.50,field)*0.78);
		body = mix(host,body*(0.44+1.28*grit.r),fleck)*(1.0-grain.a*0.44);
		// Fine metallic grains follow the fracture, embedded in dull host rock.
		float scatter = smoothstep(0.51,0.76,grit.b+grain.g*0.14);
		float rind = smoothstep(0.38,0.58,grain.a+grit.a*0.3);
		body *= 1.0-0.34*rind*(1.0-fleck);
		body += tint*fleck*scatter*0.21;
		lustre *= (0.10+0.9*fleck)*(0.83+0.36*scatter);
		AO = 1.0-0.52*grain.a;
		float ridge = field+0.28*fleck+0.11*scatter-0.19*rind;
		vec3 slope = vec3(-dFdx(ridge),dFdy(ridge),0.0);
		NORMAL = normalize(n+clamp(slope,vec3(-0.32),vec3(0.32)));
		lustre *= 0.76+0.43*max(0.0,dot(NORMAL,VIEW));
	} else if (crystal) {
		float plane = local.y+0.28*local.x+0.018*grain.g;
		float cloud = smoothstep(0.50,0.69,grain.r+0.12*grain.a);
		float line = pow(0.5+0.5*sin(plane*146.0),10.0);
		body *= 0.68+0.53*height+0.2*grain.b;
		body = mix(body,lustre,0.24*cloud+0.11*line);
		body = mix(vec3(0.12,0.11,0.10)*(0.46+grain.r),body,smoothstep(-0.25,-0.1,plane+0.14*(grain.g-0.5)+0.025*grade));
		// Iron-stained fractures stay visible under a headlamp.
		float fracture = smoothstep(0.42,0.70,grain.a+0.21*grain.g);
		body *= (0.42+0.19*grain.r)*(1.0-0.58*fracture);
		lustre *= 0.29+height*0.23;
		// Growth zones are fixed in the stone. Filter fine planes at distance.
		float growth = plane*111.0+local.z*23.0;
		float resolve = 1.0-smoothstep(0.7,2.8,fwidth(growth));
		float zone = 0.5+0.5*cos(growth);
		float silk = resolve*zone*zone*zone;
		if (ore_id==4) {
			body = mix(body,tint*(0.15+0.43*grain.r),0.39);
			lustre *= 0.54;
		} else if (ore_id==2 || ore_id==5 || ore_id==13) {
			body *= 0.81+0.23*height+0.14*silk;
			body += lustre*(0.13*silk+0.19*cloud)*(1.0-fracture);
			if (ore_id==5) body *= mix(vec3(1.2,1.15,1.1),vec3(0.93,0.71,1.16),height);
		} else if (ore_id==53) {
			float cleavage = abs(local.x+local.z*0.75+local.y*0.46+0.025*(grain.r-0.5));
			float feather = (1.0-smoothstep(0.002,0.014,cleavage))*resolve;
			body *= 0.63+0.34*facet;
			body += vec3(0.095,0.145,0.18)*feather;
		} else {
			body *= 0.87+0.14*silk+0.16*facet;
		}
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
	float rubbed = 0.0;
	if (work_stage >= 0) rubbed = texture(strokes, SCREEN_UV).r;
	float washed = work_stage == 0 ? rubbed : cleaned;
	float buff = work_stage == 1 ? rubbed : polish;
	float wet = work_stage == 0 ? rubbed * water : water;
	float clay = 0.0;
	if (purity>=0.0) {
		vec4 grit = texture(geology,sample_at*8.7);
		float pocket = grain.r*0.57+grain.g*0.24+grit.b*0.19+grain.a*0.19;
		float clear_coat = max(washed,brushed);
		float threshold = 0.48+purity*0.15+clear_coat*0.28+height*0.074;
		clay = smoothstep(threshold-0.05,threshold+0.04,pocket)*(1.0-clear_coat);
		vec3 earth = mix(vec3(0.069,0.034,0.017),vec3(0.36,0.24,0.14),grit.g);
		body = mix(body*(0.85+0.19*purity+0.16*clear_coat),earth*(0.5+grain.r),clay);
		lustre *= (1.0-clay)*(0.78+0.53*purity);
		if (crystal) {
			// Deeper inclusions shift relative to the surface as the specimen turns.
			vec3 eye = normalize(eye_local);
			vec4 core = texture(geology,3.3*(sample_at+0.047*eye.xy));
			float inclusion = smoothstep(0.56,0.74,core.g+0.18*core.a)*(1.0-purity);
			float scatter = smoothstep(0.32,0.72,core.b)*(1.0-clay);
			body += tint*(0.34*scatter+0.24*rim);
			lustre += vec3(0.29,0.37,0.42)*scatter;
			body = mix(body,vec3(0.062,0.051,0.038),inclusion);
			body += tint*pow(facet,4.0)*0.22*purity;
		}
	}
	if (ore_id==50) {
		body = mix(body,vec3(0.55,0.57,0.51),smoothstep(0.61,0.75,grain.g)*fleck*0.68);
	} else if (ore_id==51 || ore_id==52) {
		float banding = (ore_id==51 ? local.y+local.z*0.17 : local.x-local.z*0.38);
		float stria = smoothstep(0.28,0.88,sin(banding*144.0+grain.g*4.1));
		body *= 0.65+0.58*stria;
	} else if (ore_id==53) {
		body += vec3(0.08,0.17,0.24)*(rim+stripe*0.47)*(1.0-clay);
		lustre += vec3(0.32,0.54,0.69)*(1.0-clay);
	}
	// Satin cleavage and fine chips in the exposed metal, attenuated at distance.
	float fresh = (1.0-clay)*(1.0-smoothstep(1.0,4.0,length(VERTEX)));
	float chips = smoothstep(0.56,0.78,grain.b+0.16*grain.a);
	float edge = (1.0-smoothstep(0.0,0.09,abs(grain.r-0.53)))*fresh;
	if (rough_ore) {
		body *= 1.0-0.28*chips*fresh;
		lustre += edge*fleck*vec3(0.39,0.37,0.31);
	} else if (crystal) {
		body = mix(body,body*0.63+vec3(0.14,0.17,0.19),edge*0.58);
		lustre += fresh*rim*vec3(0.26,0.38,0.45);
	}
	if (purity>=0.0 && fresh>0.0) {
		float fault = abs(local.x+0.42*local.y-0.18*local.z+0.045*(grain.g-0.5)+0.009*sin(local.y*83.0));
		float seam = (1.0-smoothstep(0.001,0.003+0.004*damage,fault))*fresh*damage;
		body *= 1.0-0.88*seam;
		lustre *= 1.0-seam;
		if (rough_ore) lustre += vec3(0.96,0.84,0.66)*fresh*fleck*chips*stripe;
	}
	if (split_face && min(abs(local.x),abs(local.y))<0.0001) {
		float seam = grain.b*0.7+grain.r*0.3+0.09*sin(local.z*72.0+grain.a*9.0);
		float mineral = smoothstep(0.68-0.4*purity,0.78-0.4*purity,seam);
		body = mix(vec3(0.075,0.065,0.058)*(0.4+grain.a),tint*1.36,mineral);
		lustre += vec3(0.34,0.27,0.19)*mineral;
	}
	if (crack>0.0) {
		float line = abs(local.x+0.018*sin(local.y*54.0)+0.035*(grain.r-0.5));
		body *= 1.0-crack*(1.0-smoothstep(0.001,0.007,line));
	}
	// Loose host soil sits above the mineral finish. Field brushing only
	// removes this coating, never changes the measured mineral fraction.
	if (brushed>=0.0 && brushed<1.0 && washed<1.0) {
		vec4 soil = texture(geology,sample_at*5.7);
		float cover = 0.56*grain.g+0.32*soil.b+0.12*soil.r;
		float soil_patch = cover+0.26*(grain.r-0.5)+0.18*sin(local.x*41.0+local.y*13.0+soil.a*3.0);
		float mask = smoothstep(0.21,0.60,soil_patch-0.27*brushed)*(1.0-brushed*brushed);
		vec3 loam = mix(vec3(0.055,0.025,0.014),vec3(0.37,0.206,0.087),soil.g);
		mask *= 1.0-washed;
		body = mix(body,loam*(0.42+grain.r)*facet,mask);
		lustre *= 1.0-mask;
		clay = max(clay,mask);
	}
	if (rejected) {
		body *= 0.16;
		lustre *= 0.18;
	}
	// Expose mineral lenses along the bedding as the wall is chipped.
	// Cover is instance-local so a nearby loose piece stays clean.
	float shell = 0.0;
	float richness = 0.0;
	if (purity>=0.0) {
		richness = smoothstep(0.07,0.88,purity);
		float value = dot(body,vec3(0.2126,0.7152,0.0722));
		float visible = (1.0-clay)*(crystal ? 1.0 : fleck);
		body = mix(body,mix(vec3(value),body,0.66+0.48*richness),visible);
		lustre *= 1.0+visible*(0.57*richness-0.27);
		if (matrix_cover>0.0 || ore_hit.w>0.0) {
			float vein = abs(sin(dot(local,vec3(10.0,26.0,-7.0))+3.4*grain.g));
			float field = 0.55*vein+0.29*grain.r+0.16*grain.a;
			float limit = 1.0-matrix_cover*(0.92-0.24*richness);
			shell = smoothstep(limit-0.075,limit+0.055,field)*smoothstep(0.0,0.12,matrix_cover);
			// Project the actual strike onto the crystal and the scattered tips.
			// A narrow broken rim follows the newly exposed material.
			if (ore_hit.w>0.0) {
				vec3 d = rock_position-ore_hit.xyz;
				float h = dot(d,ore_normal);
				vec3 plane = d-ore_normal*h;
				vec3 tangent = normalize(cross(ore_normal,abs(ore_normal.y)<0.85 ? vec3(0.,1.,0.) : vec3(1.,0.,0.)));
				vec2 uv_hit = vec2(dot(plane,tangent),dot(plane,cross(ore_normal,tangent)));
				float radius = length(uv_hit);
				float reach = (0.085+0.44*ore_hit.w)*(1.0-smoothstep(0.29,0.56,abs(h)));
				float chip = 1.0-smoothstep(0.0,0.065,radius+0.056*grain.g-reach*0.57);
				shell *= 1.0-chip;
				float angle = atan(uv_hit.y,uv_hit.x+0.00001);
				float split = abs(sin(angle*3.0+0.32*sin(radius*51.0)+0.31*grain.r))*radius;
				float fissure = (1.0-smoothstep(0.002,0.012,split))*(1.0-smoothstep(0.0,0.06,radius-reach));
				shell = max(shell,fissure);
				body *= 1.0+0.24*chip;
			}
			vec3 shale = vec3(0.093,0.082,0.074)*(0.28+grain.r+0.62*grain.b);
			body = mix(body,shale,shell);
			lustre *= 1.0-shell;
		}
	}
	ALBEDO = body;
	ROUGHNESS = crystal ? 0.29+0.17*grain.g : (rough_ore ? 0.89-0.62*fleck : 0.38);
	METALLIC = crystal ? 0.15 : (rough_ore ? 0.71*fleck : 0.57);
	if (rough_ore || crystal) ROUGHNESS = clamp(ROUGHNESS+fresh*0.16*chips-edge*0.09,0.12,0.98);
	if (purity>=0.0) {
		float exposed = crystal ? 1.0 : fleck;
		ROUGHNESS = clamp(ROUGHNESS+exposed*(0.13-0.27*richness),0.11,0.98);
	}
	SPECULAR = 0.5;
	if (crystal) {
		float finish = ore_id==4 ? 0.49 : (ore_id==53 ? 0.17 : 0.29);
		ROUGHNESS = mix(ROUGHNESS,finish+0.08*grain.a,0.56);
		SPECULAR = ore_id==53 ? 0.68 : (ore_id==4 ? 0.32 : 0.46);
	}
	// Preserve dull matrix between reflective ore grains. Use the facet
	// texture rather than a view-space flash so inclusions rotate with ore.
	if (rough_ore) {
		float polish_grain = smoothstep(0.38,0.76,grain.b+0.19*grain.r);
		float metal = fleck*(0.55+0.45*polish_grain);
		if (ore_id==8) {
			// Dark carbon bands reflect along the cleavage without a metallic tint.
			float layer = smoothstep(0.18,0.82,sin(92.0*(local.y+0.28*local.x)+grain.r*3.2));
			float carbon = (1.0-clay)*(1.0-shell);
			ALBEDO = mix(ALBEDO,ALBEDO*0.052+vec3(0.004,0.005,0.007)*layer,carbon);
			lustre *= 1.0-0.85*carbon;
			METALLIC = 0.0;
			ROUGHNESS = mix(0.78,0.29,0.56*metal+0.44*layer);
		} else if (ore_id==36 || ore_id==43 || ore_id==33) {
			METALLIC = 0.0;
			ROUGHNESS = ore_id==43 ? 0.16+0.18*grain.r : 0.85-0.26*metal;
		} else {
			float finish = copper ? 0.25 : (ore_id==10 ? 0.16 : (ore_id==9 ? 0.43 : 0.31));
			ROUGHNESS = mix(ROUGHNESS,finish,metal*0.72);
			METALLIC = mix(METALLIC,0.96,metal);
			ALBEDO *= 1.0+metal*(polish_grain-0.5)*0.29;
		}
	}
	ROUGHNESS = mix(ROUGHNESS,0.97,max(clay,shell));
	METALLIC *= 1.0-shell;
	METALLIC *= 1.0-clay;
	if (work_stage == 1) {
		ROUGHNESS = mix(0.74,ROUGHNESS,buff);
		lustre *= 0.56+0.44*buff;
	}
	if (buff>0.0) {
		float finish = buff*(crystal ? 1.0 : mix(0.31,1.0,fleck));
		float glint = 1.0-smoothstep(0.0,0.13,abs(band-0.36));
		ROUGHNESS = mix(ROUGHNESS,0.095,finish);
		NORMAL = normalize(mix(NORMAL,n,0.68*finish));
		ALBEDO *= 1.0+0.09*finish;
		lustre += finish*(vec3(0.42,0.57,0.71)+vec3(1.8,2.1,2.3)*(glint+0.4*rim));
	}
	if (wet>0.0) {
		float sheet = wet*smoothstep(0.18,0.62,grain.r+0.23*sin(local.y*26.0+cleaned*16.0));
		// Rounded highlights break up the continuous film as the sample drains.
		vec2 lattice = sample_at*46.0;
		vec2 bead = fract(lattice)-0.5;
		float seed = fract(sin(dot(floor(lattice),vec2(19.1,71.7)))*318.31);
		float dome = (1.0-smoothstep(0.09,0.24,length(bead)))*step(0.68,seed)*wet;
		NORMAL = normalize(NORMAL+vec3(bead,0.0)*dome*2.9);
		lustre += vec3(1.4,1.8,2.0)*dome;
		ROUGHNESS = mix(ROUGHNESS,0.1,max(sheet,dome));
		lustre += vec3(0.64,1.12,1.51)*sheet;
	}
	EMISSION = (1.0-shell)*glow*tint*(0.12+height*0.86)*(0.35+grain.g)+body * (crystal ? 0.115 : 0.048)
		+ target_light * vec3(1.0,0.76,0.40) * (0.026+0.46*rim)
		+ lustre * (0.14*stripe + 0.16*rim + 0.035*height);
}
