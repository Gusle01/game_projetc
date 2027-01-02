shader_type spatial;
render_mode cull_disabled;
varying vec3 world;
varying vec3 axis;
varying vec4 seam_tint;
uniform sampler2D geology : repeat_enable, filter_linear_mipmap;
uniform sampler2D forest : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D forest_surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D cliff_surface : repeat_enable, filter_linear_mipmap;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_surface : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float spot_focus = 0.0;
uniform vec4 spring = vec4(0.0);
uniform int puddle_count = 0;
uniform vec4 puddles[6];
uniform bool flowing = false;
uniform bool groundwater = false;
uniform vec4 splash = vec4(0.0);
uniform float rain = 0.0;
uniform float sky_light = 0.0;
uniform vec3 aim;
uniform float blast_radius = 0.0;
uniform vec3 face_normal = vec3(0,1,0);
uniform float fracture = 0.0;
uniform vec3 split_origin;
uniform float split_front = 2.0;
uniform int track_count = 0;
uniform vec4 track_centers[3];
uniform vec3 track_axes[3];
uniform vec3 track_normals[3];
uniform int scar_count = 0;
uniform vec4 scars[3];
uniform vec3 scar_normals[3];
uniform vec3 pick_strokes[3];
uniform float spade_pry = 0.0;
uniform vec3 bore_axis = vec3(0.0,1.0,0.0);
uniform vec4 bore = vec4(0.0);
uniform vec4 spade_cut = vec4(0.0);
uniform vec3 spade_normal;
uniform vec3 spade_axis;
uniform float lamp_power = 0.0;
uniform vec3 lamp_origin;
uniform vec3 lamp_axis = vec3(0,0,-1);
uniform float beam_focus = 1.0;
uniform int source_count = 0;
uniform vec4 sources[3];

void vertex() {
	// Clod strips share edges at insertion. Open the lips toward the blade.
	if (COLOR.a<0.5 && spade_pry>0.0) {
		float edge = smoothstep(-0.33,0.015,VERTEX.z);
		VERTEX.x += (UV.x*2.0-1.0)*0.032*spade_pry*edge;
		VERTEX.y += (0.5-abs(UV.x-0.5))*0.052*spade_pry*edge;
	}
	seam_tint = CUSTOM0;
	axis = MODEL_NORMAL_MATRIX * NORMAL;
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

// Blend three planar projections with the shared surface-net normal. Newly
// dug faces use the same coordinates as their neighbours at section edges.
vec4 sample_rock(vec3 p,vec3 weights) {
	// Use explicit gradients across projection boundaries. On planar walls
	// only one axis contributes, including both geological octaves.
	vec3 dx = dFdx(p);
	vec3 dy = dFdy(p);
	vec4 layer = vec4(0.0);
	if (weights.x>0.0) layer += textureGrad(geology,p.zy,dx.zy,dy.zy)*weights.x;
	if (weights.y>0.0) layer += textureGrad(geology,p.xz,dx.xz,dy.xz)*weights.y;
	if (weights.z>0.0) layer += textureGrad(geology,p.xy,dx.xy,dy.xy)*weights.z;
	return layer;
}

void fragment() {
	vec3 n = normalize(axis);
	vec3 w = abs(n);
	w *= w;
	w *= w;
	w = max(w-vec3(0.001),vec3(0.0));
	w /= max(dot(w,vec3(1.0)),0.001);
	float grass = smoothstep(0.24,0.50,world.y)*smoothstep(0.45,0.9,n.y);
	float rock = smoothstep(4.7,6.7,-world.y);
	float dist = length(VERTEX);
	float close = 1.0-smoothstep(3.0,13.0,dist);
	vec3 p = world;
	p.y += 0.09*sin(world.x*1.9+world.z)+0.14*sin(world.z*0.83);
	vec4 coarse = sample_rock(p*vec3(0.29,0.54,0.29),w);
	// Only resolve the second triplanar octave within headlamp range.
	vec4 chips = coarse;
	if (dist<13.0) {
		chips = mix(coarse,sample_rock(world*1.38+0.27,w),close);
	}
	float dirt = coarse.g*0.51+chips.g*0.49;
	float stone = coarse.r*0.74+chips.r*0.26;
	float grit = chips.b-0.5;
	float vein = coarse.a*0.78 + chips.a*0.22;
	float band = sin(p.y*16.0 + coarse.g*6.0 + chips.r*0.8);
	float strata = smoothstep(0.69,1.0,band);
	float material = mix(dirt,stone,rock);
	float damp = smoothstep(0.47,0.70,coarse.g+0.17*(chips.g-0.5));
	// Match the resistance field used by MiningRules.moisture.
	float depth_m = max(0.0,-world.y);
	float soil_water = smoothstep(3.0,10.0,depth_m)*(0.5+0.36*sin(dot(world.xz,vec2(0.85,0.62))+depth_m*0.39));
	float wet = max(rain*max(0.0,1.0-depth_m*0.25),soil_water);
	wet = clamp(wet*(0.82+0.36*damp)+rock*damp*0.12,0.0,1.0);
	vec3 base = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
	base *= clamp(1.0+(material-0.49)*1.61+grit*0.31-0.43*vein*rock,0.24,1.58);
	base *= 1.0 + rock*(strata*0.085 + band*0.052);
	float earth = noise2(world.xz*0.43+vec2(world.y*0.82))+0.55*(dirt-0.5);
	// Surface maps store tangent normal XY, occlusion and roughness.
	vec2 floor_uv = world.xz*0.31;
	float cover = smoothstep(-1.4,0.35,world.y);
	vec3 detail = vec3(0.0);
	float rough = 0.91;
	float cavity = 1.0;
	if (cover>0.0) {
		vec4 soil = texture(forest_surface,floor_uv);
		vec3 leaves = texture(forest,floor_uv).rgb;
		vec3 moss = mix(vec3(0.74,0.65,0.48),vec3(0.57,1.15,0.54),smoothstep(0.12,0.7,earth));
		// A worn footpath branches from the house to the trading posts.
		float path = min(abs(world.x+0.32*sin(world.z*0.74)),abs(world.z+6.22));
		float wear = 1.0-smoothstep(0.49,1.56,path+0.79*(earth-0.5)+0.23*grit);
		vec2 uv = world.xz*0.405;
		vec4 stones = texture(gravel_surface,uv);
		vec3 track = texture(gravel,uv).rgb * vec3(0.76,0.69,0.56);
		float rut = 1.0-smoothstep(0.02,0.23,abs(path-0.46+0.12*(earth-0.5)));
		track *= (0.72+0.52*dirt)*(1.0-rut*(0.11+0.27*rain));
		stones.a *= 1.0-0.42*rain*rut;
		soil = mix(soil,stones,wear);
		vec3 mulch = leaves*moss*(0.38+0.35*earth);
		base = mix(base,mix(mulch,track,wear),grass);
		detail += vec3(soil.x-0.5,0.0,0.5-soil.y)*grass*1.62;
		rough = mix(rough,soil.a,grass);
		cavity = mix(cavity,soil.b,grass);
	}
	// The overturned clod carries no vegetation or compacted path texture.
	if (COLOR.a<0.5) {
		vec2 face_uv = vec2(dot(world,spade_axis),dot(world,cross(spade_normal,spade_axis)));
		float crumbs = noise2(face_uv*74.0)+0.44*grit;
		float tear = abs(sin(45.0*face_uv.x+3.3*noise2(face_uv*21.0)+grit));
		float gap = (1.0-smoothstep(0.02,0.19,tear))*smoothstep(0.32,0.72,crumbs);
		base = vec3(0.155,0.066,0.028)*(0.23+0.83*dirt+0.61*crumbs)*(1.0-0.78*gap);
		rough = 0.94;
		cavity = 0.54+0.39*chips.g;
	}
	float rock_mix = 1.0-cover;
	if (rock_mix>0.0) {
		// A continuous fold through the bed breaks up the vertical tiling
		// of the cliff colour and its matching normal and roughness maps.
		vec3 uv = world*0.35;
		uv.y += rock*0.044*(sin(dot(world,vec3(0.64,0.38,-0.57)))+0.58*sin(p.y*1.37));
		vec3 du = dFdx(uv);
		vec3 dv = dFdy(uv);
		vec3 skin = vec3(0.0);
		vec4 a = vec4(0.0);
		vec4 b = vec4(0.0);
		vec4 c = vec4(0.0);
		if (w.x>0.0) {
			skin += textureGrad(cliff,uv.zy,du.zy,dv.zy).rgb*w.x;
			a = textureGrad(cliff_surface,uv.zy,du.zy,dv.zy);
		}
		if (w.y>0.0) {
			skin += textureGrad(cliff,uv.xz,du.xz,dv.xz).rgb*w.y;
			b = textureGrad(cliff_surface,uv.xz,du.xz,dv.xz);
		}
		if (w.z>0.0) {
			skin += textureGrad(cliff,uv.xy,du.xy,dv.xy).rgb*w.z;
			c = textureGrad(cliff_surface,uv.xy,du.xy,dv.xy);
		}
		vec4 wall = a*w.x+b*w.y+c*w.z;
		vec3 slope_x = vec3(0.0,0.5-a.y,a.x-0.5);
		vec3 slope_y = vec3(b.x-0.5,0.0,0.5-b.y);
		vec3 slope_z = vec3(c.x-0.5,0.5-c.y,0.0);
		detail += (slope_x*w.x+slope_y*w.y+slope_z*w.z)*rock_mix*1.45;
		base = mix(base,skin*(vec3(0.2)+base*5.4),rock_mix*(0.37+0.43*rock));
		rough = mix(rough,wall.a,rock_mix);
		cavity = mix(cavity,wall.b,rock_mix);
		// Fine scree settles on shelves and tunnel floors, leaving vertical
		// fractures exposed. Blend the packed normal and roughness too.
		float shelf = smoothstep(0.55,0.93,n.y)*rock_mix*close;
		if (shelf>0.0) {
			vec2 sand_uv = world.xz*0.67;
			vec3 rubble = texture(gravel,sand_uv).rgb;
			vec4 relief_map = texture(gravel_surface,sand_uv);
			float deposit = shelf*smoothstep(0.18,0.68,dirt+0.23*(1.0-cavity));
			base = mix(base,rubble*(vec3(0.18,0.15,0.115)+base*1.47),deposit*0.75);
			detail = mix(detail,vec3(relief_map.x-0.5,0.0,0.5-relief_map.y)*1.8,deposit);
			rough = mix(rough,relief_map.a,deposit);
			cavity = mix(cavity,relief_map.b,deposit);
		}
	}
	AO = clamp(cavity,0.18,1.0);
	AO_LIGHT_AFFECT = 0.28;
	// Follow the bed through corners, including freshly excavated faces.
	float depth_mix = rock*smoothstep(3.0,7.0,-world.y);
	float bedding = p.y+0.17*world.x-0.09*world.z+0.11*sin(world.z*1.4)+0.22*coarse.r+0.043*chips.g;
	float fracture_mask = smoothstep(0.21,0.61,coarse.r+0.17*grit);
	base *= mix(vec3(1.0),vec3(0.72,0.86,0.99),depth_mix*fracture_mask*(1.0-damp)*0.79);
	float stress = smoothstep(18.0,360.0,depth_m);
	float split = abs(sin(bedding*4.7));
	if (stress>0.0 && close>0.0) {
		float joint = abs(sin(3.8*(world.x-0.54*world.z)+1.2*bedding+0.7*coarse.g+0.11*grit));
		split = min(split,joint+0.24*(1.0-stress)+0.08*split);
	}
	float crack = fracture_mask*depth_mix*(1.0-smoothstep(0.018,0.12,split))*close;
	float calcite = depth_mix*(1.0-smoothstep(0.012,0.09,abs(split-0.17)))*smoothstep(0.39,0.63,coarse.g)*close;
	// Dry mineral crust and damp, freshly exposed slate share the
	// existing triplanar samples. Preserve fine grains in low light.
	float saturation = smoothstep(9.0,155.0,depth_m);
	float crust = smoothstep(0.41,0.74,coarse.g+0.23*grit-0.18*vein);
	float fissures = smoothstep(0.25,0.76,vein+0.32*(1.0-cavity));
	float film_mask = smoothstep(0.25,0.76,0.60*coarse.b+0.44*chips.g+0.22*fissures);
	float moisture = depth_mix*film_mask*(0.18+0.57*saturation)*(groundwater ? 1.0 : 0.0);
	wet = clamp(wet*(0.48+0.52*film_mask)+moisture,0.0,1.0);
	// A recessed silt band sits underneath a chipped, drier upper lip.
	// Antialias thin layers without softening larger fracture planes.
	float lamina = sin(9.4*bedding+0.58*coarse.b);
	float visibility = close*depth_mix*(1.0-abs(n.y))*(1.0-smoothstep(0.12,0.72,fwidth(lamina)));
	float bed_gap = visibility*(1.0-smoothstep(0.02,0.22,abs(lamina)))*(0.28+0.72*crust);
	float bed_lip = visibility*(1.0-smoothstep(0.02,0.25,abs(lamina-0.26)))*(0.28+0.72*fracture_mask);
	base *= vec3(1.0-0.41*bed_gap)+vec3(0.21,0.18,0.13)*bed_lip;
	AO *= 1.0-0.46*bed_gap;
	rough = mix(rough,0.78-0.50*wet,bed_gap);
	float ash = dot(base,vec3(0.27,0.62,0.11));
	base = mix(base,vec3(ash)*vec3(1.06,1.03,0.96),depth_mix*(0.25+0.45*crust));
	base *= 1.0+depth_mix*close*(0.32*grit+0.13*crust-0.24*fissures);
	rough = mix(rough,0.34+0.25*chips.r,moisture);
	float seep = depth_mix*(1.0-abs(n.y))*smoothstep(0.62,0.86,noise2(vec2((world.x+world.z)*4.8,world.y*0.32))+grit*0.16);
	// A newly opened wet seam feeds a narrow descending film.
	if (groundwater && spring.w>0.0 && dist<10.0) {
		vec3 delta = world-spring.xyz;
		float band = smoothstep(-0.46,0.16,-delta.y)*(1.0-smoothstep(2.4,4.5,-delta.y));
		float channel = abs(dot(delta.xz,vec2(n.z,-n.x))+0.08*(coarse.g-0.5)+0.026*grit);
		float feed = spring.w*band*(1.0-smoothstep(0.76,1.64,length(delta.xz)))*(1.0-abs(n.y));
		seep = max(seep,feed*(1.0-smoothstep(0.05,0.34,channel)));
		rough = mix(rough,0.19,feed*(1.0-smoothstep(0.02,0.13,channel)));
	}
	wet = min(1.0,wet+0.58*seep);
	vec3 water_slope = vec3(0.0);
	if (flowing && seep>0.06 && dist<7.0) {
		float trail = (world.x+world.z)*26.0+0.7*sin(world.y*4.0+chips.r);
		float runnel = smoothstep(0.74,0.99,cos(trail));
		float film = smoothstep(0.1,0.98,sin(world.y*6.0+TIME*2.2+trail*0.16));
		// Narrow reflective rivulets, with a thicker front moving down the face.
		float head = pow(film,4.0)*runnel*seep;
		float stream = runnel*film*seep*close;
		float strength = 1.0-smoothstep(3.0,7.0,dist);
		wet = min(1.0,wet+stream*0.78);
		rough = mix(rough,0.14,stream*strength);
		vec3 across = vec3(n.z,0.0,-n.x);
		water_slope = (across*1.7*sin(trail)*stream+vec3(0.0,-0.36*head,0.0))*strength;
	}
	base *= mix(vec3(1.0),vec3(1.15,0.92,0.76),depth_mix*smoothstep(0.1,0.83,sin(bedding*2.35)));
	base = base*(1.0-0.54*crack)+vec3(0.21,0.185,0.14)*calcite;
	// Iron oxide collects under damp ledges. Keep true ore veins distinct.
	float oxide = seep*smoothstep(0.24,0.72,coarse.r-grit*0.27)*close;
	base *= mix(vec3(1.0),vec3(1.23,0.74,0.51),oxide);
	float pits = depth_mix*close*smoothstep(0.63,0.91,chips.r+vein*0.26);
	base *= 1.0-0.21*pits;
	AO *= 1.0-0.27*pits;
	rough += 0.14*pits;
	// Vein colour comes only from solid ore bordering excavated cells.
	float inclusion = 0.0;
	float mineral_height = 0.0;
	if (world.y < -0.4 && seam_tint.a>0.025 && dot(seam_tint.rgb,vec3(1.0))>0.001) {
		// Fold the mineral bands in world space so the pattern continues over chunk edges.
		vec2 bed_uv = world.xy+world.z*vec2(-0.73,0.57);
		float fold = noise2(bed_uv*0.86);
		float vein_axis = dot(world,vec3(1.8,3.1,-2.4))+8.2*fold+3.7*coarse.g+0.83*chips.g;
		float strand = abs(sin(vein_axis))+0.21*abs(sin(vein_axis*3.7+chips.b));
		float width = 0.045+0.22*seam_tint.a+0.34*grit+0.14*abs(fold-0.5);
		inclusion = (1.0-smoothstep(width,width+0.12,strand))*smoothstep(0.19,0.65,seam_tint.a);
		vec3 mineral = seam_tint.rgb/max(0.05,seam_tint.a);
		base = mix(base,mineral*(0.24+0.68*chips.r+0.3*grit),inclusion*0.79);
		float crystal_face = smoothstep(0.36,0.68,chips.b+coarse.g*0.14);
		mineral_height = inclusion*close*(0.005+0.009*crystal_face);
		float cool = smoothstep(0.06,0.38,mineral.b-mineral.r);
		float facets = smoothstep(0.54,0.78,coarse.b+0.26*chips.g);
		rough = mix(rough,mix(0.58,0.23-0.10*cool,crystal_face),inclusion);
		mineral_height += facets*inclusion*close*(0.003+0.005*cool);
		base += mineral*inclusion*facets*0.12;
		AO *= 1.0-0.35*inclusion*(1.0-crystal_face);
	}
	METALLIC = inclusion*0.29;
	base *= 1.0 - wet*0.3;
	// Broken shelves catch the lamp along their lip, with a shadow below.
	float ledge = smoothstep(0.26,0.77,coarse.r+chips.g*0.18-0.16*vein);
	float relief = 0.003*bed_lip-0.006*bed_gap+mineral_height+depth_mix*close*(0.015*ledge-0.006*vein-0.002*pits)+close * mix(0.012*dirt,0.019*stone-0.003*vein+0.001*strata-0.003*crack+0.001*calcite,rock);
	// Erosion follows the exposed beds. Use the same height field for
	// occlusion, mineral staining and the slope seen by the lamp.
	float weather = rock*close*(1.0-smoothstep(0.009,0.033,fwidth(bedding)));
	float flake = smoothstep(0.38,0.67,chips.r+0.16*coarse.b-0.09*vein);
	float notch = weather*smoothstep(0.51,0.82,vein+0.27*grit)*(1.0-0.73*flake);
	float rust_stain = weather*film_mask*smoothstep(0.38,0.72,coarse.g+0.23*grit)*(1.0-flake);
	relief += weather*0.0038*flake-0.006*notch;
	cavity *= 1.0-0.45*notch;
	AO = clamp(cavity,0.18,1.0);
	base *= (1.0-0.37*notch)*mix(vec3(1.0),vec3(1.13,0.86,0.68),rust_stain);
	rough = mix(rough,0.87-0.36*wet,notch);
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 r1 = cross(dy,NORMAL);
	vec3 r2 = cross(NORMAL,dx);
	float determinant = dot(dx,r1);
	vec3 slope = r1*dFdx(relief)+r2*dFdy(relief);
	NORMAL = normalize(NORMAL-sign(determinant)*slope/max(abs(determinant),0.000001));
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*(detail-n*dot(detail,n)+water_slope));
	if (blast_radius > 0.0) {
		float d = distance(world, aim);
		float edge = 1.0 - smoothstep(0.025, 0.09, abs(d-blast_radius));
		float zone = 1.0 - smoothstep(blast_radius-0.05, blast_radius, d);
		float bands = step(0.87, fract((world.x+world.z-world.y)*2.3));
		base = mix(base,vec3(0.96,0.32,0.05),zone*(0.24+0.16*bands));
		EMISSION = vec3(1.0,0.51,0.08)*(edge+zone*0.09);
	}
	// Directional scrape on the freshly opened face. Reject the opposite
	// wall and nearby lips before evaluating any fine detail.
	for (int i=0; i<track_count; i++) {
		vec3 delta = world-track_centers[i].xyz;
		if (dot(delta,delta)>0.28) continue;
		vec3 plane = track_normals[i];
		float fade = (1.0-smoothstep(0.04,0.16,abs(dot(delta,plane))))*smoothstep(0.45,0.91,dot(plane,n));
		if (fade<=0.0) continue;
		vec3 side = track_axes[i];
		vec2 uv = vec2(dot(delta,side),dot(delta,cross(plane,side)));
		float kind = track_centers[i].w;
		float line;
		float patch;
		if (kind<0.5) {
			// Curved leading lip with parallel drag scratches.
			uv.y += 0.74*uv.x*uv.x+0.018*grit;
			patch = 1.0-smoothstep(0.58,1.0,length(uv*vec2(3.4,2.6)));
			line = 0.55*sin(147.0*uv.x+grit*4.0)+0.45*sin(82.0*uv.x);
			patch *= 0.72+0.28*dirt;
		} else if (kind<1.5) {
			uv.x += 0.35*uv.y+0.025*grit;
			patch = 1.0-smoothstep(0.42,1.0,length(uv*vec2(6.8,2.9)));
			line = sin(42.0*abs(uv.x)+grit*2.0-1.5);
		} else {
			float d = length(uv);
			patch = 1.0-smoothstep(0.14,0.235,d+0.027*grit);
			line = sin(151.0*d+grit*2.0);
			side = (delta-plane*dot(delta,plane))/max(0.001,d);
		}
		patch *= fade;
		base *= 1.0+patch*(0.34*line-0.29);
		rough = mix(rough,kind<0.5 ? 0.69 : 0.39,patch);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*side*(patch*line*0.34));
		break;
	}
	if (spade_cut.w>0.0 && distance(world,spade_cut.xyz)<0.61) {
		vec3 offset = world-spade_cut.xyz;
		vec3 along = cross(spade_normal,spade_axis);
		float x = dot(offset,spade_axis);
		float y = dot(offset,along)-0.18*x*x+grit*0.042;
		float reach = 1.0-smoothstep(0.12,0.235,abs(x)+grit*0.07);
		float pressure = spade_cut.w*reach*max(0.0,dot(n,spade_normal));
		// Split from the cutting edge toward the back of the rising clod.
		float advance = spade_pry*0.34;
		float split_x = abs(x)-0.106+0.013*sin(47.0*y+sign(x))+grit*0.025;
		float opened = smoothstep(-0.04,0.02,y)*(1.0-smoothstep(advance,advance+0.04,y))*spade_pry;
		float tear_width = 0.008+0.025*opened;
		float torn = (1.0-smoothstep(0.002,tear_width,abs(split_x)))*opened;
		base *= 1.0-0.85*torn*pressure;
		float furrows = 0.5+0.5*sin(161.0*x+grit*3.0);
		base *= 1.0-pressure*opened*(0.19+0.32*furrows);
		rough = mix(rough,0.61-0.21*wet,pressure*opened);
		float slit = 1.0-smoothstep(0.006,0.038+0.013*spade_pry,abs(y));
		float bank = 1.0-smoothstep(0.003,0.039,abs(abs(y)-0.047));
		base = mix(base,vec3(0.085,0.038,0.014)*(0.45+dirt),pressure*bank);
		base *= 1.0-0.88*slit*pressure;
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*along*sign(y)*bank*pressure*0.8);
	}
	for (int j=-1; j<scar_count; j++) {
		vec3 site = aim;
		vec3 axis_n = face_normal;
		float amount = fracture;
		if (j>=0) {
			site = scars[j].xyz;
			if (fracture>0.0 && distance(aim,site)<0.01) continue;
			axis_n = scar_normals[j];
			amount = scars[j].w;
		}
		if (amount<=0.0 || distance(world,site)>amount*1.12) continue;
		vec3 offset = world-site;
		// A recessed face still shows the center of the chip.
		float d = length(offset-axis_n*dot(offset,axis_n));
		vec3 ref = abs(axis_n.y)>0.9 ? vec3(1,0,0) : vec3(0,1,0);
		vec3 tangent = normalize(cross(axis_n,ref));
		vec2 uv = vec2(dot(offset,tangent),dot(offset,cross(tangent,axis_n)));
		float angle = atan(uv.y,uv.x+0.00001);
		// Linear segments between stone inclusions keep the crack paths
		// angular without letting high-frequency noise close them into loops.
		float run = d*12.0;
		vec2 seed = floor(site.xy*9.0)+vec2(floor(run),site.z);
		float step_bias = mix(hash21(seed),hash21(seed+vec2(1.0,0.0)),fract(run))-0.5;
		// A different stress axis for each impact. The three planes
		// split at unequal angles and thin out into hairline tips.
		float phase = 6.283185*hash21(site.xy+site.z*vec2(0.31,-0.54));
		float branch = sin(2.0*angle+phase);
		float seam = 3.0*angle+phase+0.69*branch+0.74*noise2(site.xy+uv*3.5)+step_bias*0.56+0.25*grit;
		float split_line = abs(sin(seam));
		float fork = abs(sin(seam+max(d-0.13,0.0)*(3.3+1.6*noise2(uv*3.0))));
		fork += 1.0-smoothstep(0.12,0.28,d);
		// Hairline, branching split, then an undercut shoulder.
		float spread = smoothstep(0.56,0.93,amount);
		float fissure = min(split_line,fork+0.036+0.45*(1.0-spread))*d;
		// Join nearby impacts on the same face, never across a corner.
		if (amount>0.35 && scar_count>1) {
			for (int k=0; k<scar_count; k++) {
				if (k<=j) continue;
				vec3 link = scars[k].xyz-site;
				float len2 = dot(link,link);
				if (len2<0.01 || len2>0.55 || dot(axis_n,scar_normals[k])<0.84 || abs(dot(link,axis_n))>0.19) continue;
				vec2 end_uv = vec2(dot(link,tangent),dot(link,cross(tangent,axis_n)));
				float along = clamp(dot(uv,end_uv)/max(dot(end_uv,end_uv),0.001),0.0,1.0);
				vec2 lateral = vec2(-end_uv.y,end_uv.x);
				float bend = noise2(vec2(along*7.0,site.y))-0.5;
				bend += 0.32*(noise2(vec2(along*25.0,site.x))-0.5);
				vec2 path = end_uv*along+lateral*bend*0.24*sin(along*3.14159);
				fissure = min(fissure,length(uv-path)*1.65);
			}
		}
		// Individual branches propagate at different rates through the strata.
		float grain_bias = 0.10*cos(angle*2.0+site.y*0.37);
		float extent = amount*(1.0+0.17*stress)*(0.57+grain_bias+0.15*branch+0.39*noise2(uv*4.0));
		if (distance(site,split_origin)<0.01) extent = min(extent,split_front);
		float lip = smoothstep(0.006,0.023,fissure)*(1.0-smoothstep(0.023,0.061,fissure));
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*offset*lip*max(0.0,extent-d)*1.8);
		float mask = (1.0-smoothstep(extent*0.6,extent,d))*smoothstep(0.1,0.7,dot(n,axis_n));
		float opening = 0.38+0.19*stress+0.61*spread+0.38*smoothstep(0.90,1.14,amount);
		opening *= (0.92+0.23*grit+0.15*branch)*(1.0-0.71*smoothstep(0.0,max(extent,0.001),d));
		// The windup only marks the aim. Open the rock on contact.
		if (amount<0.18) {
			base += vec3(0.11,0.085,0.054)*mask*(1.0-smoothstep(0.0,0.02,abs(d-0.06)));
			continue;
		}
		float core = 1.0-smoothstep(0.018,0.052,fissure/opening);
		float fresh = (1.0-smoothstep(0.032,0.064,fissure/opening))*(1.0-core);
		float pit = (1.0-smoothstep(0.012,0.087*opening,d)) * mask;
		base *= 1.0-0.62*pit;
		base = mix(base,base*0.06,mask*core);
		base += vec3(0.063,0.056,0.047)*fresh*mask*(0.5+chips.r);
		// Match the asymmetric recess in CutDetail. Polished flanks catch
		// the lamp on opposite sides of the narrow point track.
		vec3 stroke = vec3(0.0);
		bool committed = j>=0;
		if (d<0.34) {
			if (j>=0) {
				stroke = pick_strokes[j];
			} else {
				// The aimed mark replaces its cached copy in the loop above.
				for (int k=0; k<scar_count; k++) {
					if (distance(aim,scars[k].xyz)<0.01) {
						stroke = pick_strokes[k];
						committed = true;
					}
				}
			}
			if (dot(stroke,stroke)>0.5) {
				vec3 side = cross(axis_n,stroke);
				float runout = dot(offset,stroke);
				float across = dot(offset,side)+0.009*grit;
				float width = 0.026+0.039*opening+0.024*smoothstep(-0.09,0.14,runout);
				float cut = abs(across)/width;
				float length_mask = smoothstep(-0.135,-0.045,runout)*(1.0-smoothstep(0.09,0.28,runout))*mask;
				float flank = (1.0-smoothstep(0.67,1.18,cut))*length_mask;
				float edge = (1.0-smoothstep(0.03,0.31,abs(cut-0.89)))*length_mask;
				float striae = 0.5+0.5*sin(440.0*across+grit*3.0);
				base += vec3(0.19,0.16,0.12)*(edge+flank*0.34*striae);
				base *= 1.0-0.72*flank*(1.0-smoothstep(0.0,0.42,cut));
				rough = mix(rough,0.35+0.14*striae,flank);
				NORMAL = normalize(NORMAL-mat3(VIEW_MATRIX)*side*sign(across)*flank*0.65);
				float slab = smoothstep(0.66,1.17,amount)*mask*smoothstep(0.04,0.13,runout);
				slab *= (1.0-smoothstep(0.18,0.30,runout))*(1.0-smoothstep(0.016,0.086,abs(across+0.13*runout)));
				base = mix(base,vec3(0.26,0.235,0.20)*(0.54+stone),slab*0.68);
				rough = mix(rough,0.71,slab);
			} else if (committed) {
				// Match the pilot and worn lip left in the collision mesh.
				float progress = clamp((amount-0.35)/0.96,0.0,1.0);
				float barrel = d+0.041*(1.0-progress)*smoothstep(0.045,0.15,d);
				float floor_band = (1.0-smoothstep(0.105,0.196,barrel))*mask;
				float land = (1.0-smoothstep(0.004,0.038,abs(barrel-0.164+grit*0.018)))*mask;
				float spiral = sin(226.0*d+2.0*angle+grit*2.5);
				base = mix(base,vec3(0.082,0.076,0.069)*(0.63+stone+0.19*spiral),floor_band*0.79);
				base += vec3(0.11,0.097,0.08)*land*(0.56+chips.r);
				rough = mix(rough,0.43+0.12*spiral,floor_band);
				AO *= 1.0-0.42*floor_band*progress;
			}
		}
		if (seam_tint.a>0.15) {
			// The recessed floor exposes a growing band of the real seam.
			float depth = max(0.0,-dot(offset,axis_n));
			float floor_mask = smoothstep(0.025,0.14,depth)*(1.0-smoothstep(0.11,0.27,d));
			float exposed = smoothstep(0.38,1.13,amount)*mask*(0.62*fresh+0.30*pit+1.48*floor_mask);
			exposed *= smoothstep(0.19,0.63,chips.r+0.16*coarse.g)*smoothstep(0.15,0.66,seam_tint.a);
			// Keep hairline inclusions at the first strike. Later strikes
			// uncover a wider strip through the floor of the actual recess.
			float seam_width = 0.025+0.15*smoothstep(0.48,1.10,amount);
			float along_ore = dot(offset,stroke);
			float across_ore = dot(offset,cross(axis_n,stroke));
			float ribbon = abs(across_ore-0.32*along_ore-0.024*sin(along_ore*28.0+site.y)+grit*0.047);
			float core_ore = (1.0-smoothstep(0.009,seam_width,ribbon))*mask;
			core_ore *= smoothstep(0.015,0.085,depth)*smoothstep(0.27,0.8,seam_tint.a);
			exposed = max(exposed,core_ore*step(0.5,dot(stroke,stroke)));
			vec3 fleck = seam_tint.rgb/max(seam_tint.a,0.15);
			base = mix(base,fleck*(0.42+chips.r),min(1.0,exposed));
			rough = mix(rough,0.26,min(1.0,exposed));
		}
	}
	if (bore.w>0.0 && distance(world,bore.xyz)<0.23) {
		// Intersect the view ray with the bit's barrel and the advancing floor.
		// The physics mesh takes over once the cut is committed.
		vec3 delta = world-bore.xyz;
		vec3 radial = delta-bore_axis*dot(delta,bore_axis);
		float r = length(radial);
		float feed = clamp((bore.w-0.02)/0.12,0.0,1.0);
		float radius = mix(0.035,0.15,smoothstep(0.0,0.47,feed));
		float rim = 1.0-smoothstep(0.0,0.029,abs(r-radius));
		if (r<radius) {
			vec3 ray = -(mat3(INV_VIEW_MATRIX)*VIEW);
			float entry = max(0.08,-dot(ray,bore_axis));
			vec3 drift = ray+bore_axis*entry;
			float slope = max(dot(drift,drift),0.00001);
			float along = dot(radial,drift);
			float wall = (sqrt(max(0.0,along*along+slope*(radius*radius-r*r)))-along)/slope;
			float depth = min(feed*0.19,wall*entry);
			float ring = length(radial+drift*(depth/entry));
			float flute = sin(235.0*depth+ring*160.0+grit*4.0);
			base *= (0.95+0.18*flute)*exp(-10.0*depth);
			vec3 wall_dir = radial+drift*(depth/entry);
			float side = smoothstep(radius*0.79,radius,ring)*feed;
			NORMAL = normalize(NORMAL-mat3(VIEW_MATRIX)*wall_dir/max(ring,0.001)*side*1.3);
			rough = mix(rough,0.49+0.12*flute,feed);
		}
		base += rim*vec3(0.19,0.16,0.105)*(0.66+grit);
	}
	// A focused reflector inside a wider pool of light. Use view angle so
	// changing FOV or aspect ratio does not change the physical beam width.
	if (lamp_power>0.0) {
		vec3 ray = VERTEX-lamp_origin;
		float along = dot(ray,lamp_axis);
		float r = length(ray-lamp_axis*along)/max(0.01,along)*mix(0.77,1.0,beam_focus);
		r *= 1.0+spot_focus*0.86;
		float core = 1.0-smoothstep(0.12,0.37,r);
		float spill = 1.0-smoothstep(0.31,0.82,r);
		float reach = 1.0/(1.0+dist*dist*0.072);
		float diffuse = max(0.0,dot(NORMAL,VIEW));
		// Leave shadowing to the spotlight. Limit the unshadowed bounce
		// component so recesses in the rock stay dark.
		float beam = (0.14*core+0.083*spill)*reach*lamp_power*mix(0.39,1.0,cavity);
		EMISSION += (base*vec3(1.0,0.93,0.81)+vec3(0.012))*beam*(0.17+0.83*diffuse);
		// The reflection follows the off-centre lamp, not the camera.
		vec3 halfway = normalize(VIEW-ray/max(length(ray),0.001));
		float glint = max(0.0,dot(NORMAL,halfway));
		EMISSION += vec3(0.87,0.94,1.0)*pow(glint,48.0)*wet*beam*0.31*(1.0-bed_gap);
	}
	// Soft reflected light on nearby stone. A negative radius denotes a cool electric lamp.
	for (int i = 0; i < source_count; i++) {
		vec3 delta = sources[i].xyz - world;
		float radius = abs(sources[i].w);
		float range_fade = 1.0 - smoothstep(0.0, radius * 0.8, length(delta));
		float facing = max(0.0, dot(NORMAL, normalize(mat3(VIEW_MATRIX) * delta)));
		vec3 hue = sources[i].w < 0.0 ? vec3(0.48,0.79,0.96) : vec3(1.0,0.56,0.23);
		EMISSION += (base * 0.75 + vec3(0.055)) * hue * range_fade * (0.25+facing);
	}
	// Shallow water collects between stones on the outdoor path.
	float pool = 0.0;
	if (rain>0.0 && grass>0.0) {
		float hollow = 0.76*coarse.g+0.18*chips.g+0.06*grit;
		pool = grass*rain*smoothstep(0.55,0.69,hollow);
		NORMAL = normalize(mix(NORMAL,mat3(VIEW_MATRIX)*n,pool*0.8));
		float fresnel = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.0);
		EMISSION += vec3(0.135,0.17,0.21)*sky_light*pool*fresnel;
	}
	// Thin water films follow the floor. Limit the wet footprint to the
	// impact height so adjacent shafts do not inherit the same ripple.
	if (groundwater && world.y < -6.0 && n.y>0.72 && close>0.0) {
		float floor_mask = smoothstep(0.72,0.96,n.y)*close;
		float hollow = noise2(world.xz*1.14+vec2(world.y*0.47))+0.31*(coarse.g-0.5)+0.085*grit;
		float water = smoothstep(0.54,0.68,hollow)*0.36;
		float mud_rim = 0.0;
		for (int i=0;i<puddle_count;i++) {
			vec4 puddle = puddles[i];
			vec3 delta = world-puddle.xyz;
			float edge = length(delta.xz)+0.08*grit+0.045*(hollow-0.5);
			float level = 1.0-smoothstep(0.055,0.18,abs(delta.y));
			mud_rim = max(mud_rim,level*(1.0-smoothstep(puddle.w,puddle.w+0.23,edge)));
			water = max(water,level*(1.0-smoothstep(puddle.w*0.76,puddle.w,edge)));
		}
		vec2 wave = vec2(0.0);
		float crest_light = 0.0;
		if (splash.w>0.0 && abs(world.y-splash.y)<0.17) {
			vec2 offset = world.xz-splash.xz;
			float radius = length(offset)+0.008*grit+0.014*(chips.r-0.5);
			float age = 1.25-splash.w;
			float crest = radius-age*0.59;
			float motion = sin(crest*68.0)*smoothstep(-0.29,-0.09,crest)*(1.0-smoothstep(0.0,0.09,crest));
			// A smaller crest follows the leading ring; both fade at the shore.
			float tail = radius-age*0.39;
			motion += sin(tail*95.0)*smoothstep(-0.11,-0.05,tail)*(1.0-smoothstep(0.0,0.05,tail))*0.46;
			wave = offset/max(0.001,radius)*motion*0.38*splash.w;
			float facing = dot(offset/max(0.001,radius),vec2(0.67,-0.74));
			crest_light = max(0.0,motion*facing+0.14*abs(motion))*splash.w*(0.47+0.52*chips.r);
			water = max(water,smoothstep(0.0,0.42,splash.w)*(1.0-smoothstep(0.37,0.53,radius+0.06*grit)));
		}
		base = mix(base,vec3(0.19,0.114,0.066)*(0.86+0.24*grit),floor_mask*mud_rim*0.66);
		float meniscus = water*(1.0-water)*4.0;
		base *= 1.0-0.23*meniscus*floor_mask;
		pool = floor_mask*water;
		vec3 film = normalize(mat3(VIEW_MATRIX)*vec3(wave.x+0.018*grit,1.0,wave.y));
		NORMAL = normalize(mix(NORMAL,film,0.95*pool));
		float fresnel = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
		vec3 reflected = reflect(-VIEW,NORMAL);
		vec3 ray = VERTEX-lamp_origin;
		vec3 lamp_dir = ray/max(0.001,length(ray));
		float cone = smoothstep(0.68+0.22*spot_focus,0.97,dot(lamp_dir,lamp_axis));
		float glint = pow(max(0.0,dot(reflected,-lamp_dir)),24.0)*cone;
		float bank = meniscus*floor_mask*(0.36+0.64*grit);
		base += vec3(0.057,0.071,0.078)*bank*(0.4+fresnel);
		// Approximate the reflected wet rock with a single projected cliff sample.
		// A broken ring stays visible at grazing angles outside the direct glint.
		if (flowing && pool>0.15 && dist<6.0) {
			vec3 bounce = mat3(INV_VIEW_MATRIX)*reflected;
			vec2 reflected_uv = world.xz*0.16+0.64*bounce.xz/max(0.32,bounce.y);
			vec3 ceiling = textureLod(cliff,reflected_uv,2.6).rgb;
			float reflectance = smoothstep(0.25,0.93,pool)*(1.0-smoothstep(4.0,6.0,dist));
			base = mix(base,ceiling*vec3(0.62,0.81,0.91),reflectance*(0.32+0.46*fresnel));
			EMISSION += vec3(0.018,0.035,0.049)*lamp_power*reflectance*(0.38+0.62*cone);
		}
		EMISSION += vec3(0.28,0.29,0.27)*lamp_power*pool*glint;
		EMISSION += vec3(0.15,0.21,0.26)*lamp_power*pool*crest_light*(0.38+0.62*cone);
		EMISSION += pool*lamp_power*vec3(0.12,0.175,0.205)*(0.10+fresnel+0.38*glint)/(1.0+dist*dist*0.09);
		base *= mix(vec3(1.0),vec3(0.51,0.64,0.68),pool);
	}
	ALBEDO = base*(1.0-0.2*pool);
	ROUGHNESS = mix(clamp(0.17+0.77*rough-0.26*wet+0.08*vein,0.28,1.0),0.13,pool);
}
