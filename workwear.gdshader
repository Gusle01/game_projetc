shader_type spatial;
uniform float squeeze = 0.0;
uniform float abrasion = 0.0;
uniform float damp = 0.0;
uniform float perspiration = 0.0;
uniform float smear = 0.0;
uniform float buildup = 0.0;
uniform vec3 residue : source_color = vec3(0.0);

uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D denim : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D denim_arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D leather_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D leather_rough : repeat_enable, filter_linear_mipmap;
uniform bool glove = false;
uniform vec3 wrist;
uniform mat3 bend;
// Handle radius, glove rest radius and projection onto the tool's Z axis.
instance uniform vec4 handle_fit = vec4(0.0);
// Pick shaft offset, upgrade bands, module band, trigger protrusion.
instance uniform vec4 hardware = vec4(0.0);
// Elbow-facing direction in the sleeve cross section, plus arm load.
instance uniform float fallout = 0.0;
instance uniform float wrist_band = 0.0;
instance uniform vec3 fold = vec3(0.0);
varying float tuck;
varying vec3 finger;
varying float contact;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local = VERTEX;
	axis = NORMAL;
	contact = 0.0;
	tuck = 0.0;
	finger = vec3(0.0);
	if (glove && wrist_band<0.5) {
		// COLOR holds thumb through ring. UV holds little finger and distal weight.
		float digit = clamp(dot(COLOR,vec4(1.0))+UV.x,0.0,1.0);
		float onset = dot(COLOR,vec4(0.16,0.11,0.0,0.04))+UV.x*0.21;
		float press = smoothstep(onset,onset+0.72,squeeze);
		float curl = dot(COLOR,vec4(-0.092,0.108,0.142,0.161))+UV.x*0.18;
		// The little finger has a shorter reach. The thumb opposes the fingers.
		float distal = smoothstep(0.23,0.98,UV.y);
		float middle = smoothstep(0.04,0.64,UV.y);
		float angle = curl*(0.57*middle+0.43*distal)*(0.55-press);
		angle += (0.31*UV.x+0.053*COLOR.a-0.032*COLOR.b)*distal;
		float gather = (0.003+0.004*press)*middle;
		VERTEX.y += gather*(UV.x+0.43*COLOR.a-0.38*COLOR.g);
		finger = vec3(digit,UV.y,press);
		mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
		float r = max(0.0001,length(VERTEX.xz));
		vec2 dir = turn*VERTEX.xz/r;
		float target = handle_fit.x;
		float axial = dot(dir,handle_fit.zw);
		if (hardware.x > 0.0) {
			float y = hardware.x-1.0+VERTEX.y;
			target = (0.027+0.005*(y+0.255)/0.83)*inversesqrt(1.0-0.1884*axial*axial);
			target = mix(target,0.039,1.0-smoothstep(0.009,0.029,abs(y-0.126)));
			target = mix(target,0.039,smoothstep(0.29,0.33,y));
			float band = min(abs(y-0.18),abs(y-0.26));
			target = mix(target,0.042,hardware.y*(1.0-smoothstep(0.01,0.032,band)));
			target = mix(target,0.039,hardware.z*(1.0-smoothstep(0.012,0.03,abs(y-0.22))));
		}
		target += hardware.w*COLOR.g*smoothstep(0.36,0.88,-axial);
		float pad = 1.0-smoothstep(0.052,0.098,r);
		float fit = (target-handle_fit.y)*pad;
		float slack = UV.y*(1.0-press)*(target>0.0 ? 0.002 : 0.009);
		float radius = max(target,r+fit+slack-0.002*press);
		// Compress the finger pads only close to the handle, keeping knuckles free.
		float pad_weight = digit*smoothstep(0.04,0.50,UV.y)*(1.0-smoothstep(0.002,0.013,radius-target));
		radius = mix(radius,target,pad_weight*(0.24+0.57*press));
		// Round the backs of the two joints without pushing the pads through the shaft.
		float joint = max(1.0-smoothstep(0.0,0.16,abs(UV.y-0.33)),
			1.0-smoothstep(0.0,0.13,abs(UV.y-0.70)));
		float outside = smoothstep(0.002,0.019,radius-target);
		radius += outside*joint*(0.0016+0.0012*press);
		// Taper and curve the end of the little finger over the shaft.
		float fingertip = distal*clamp(COLOR.g+COLOR.b+COLOR.a+UV.x,0.0,1.0);
		float taper = (0.095+0.22*UV.x)*fingertip;
		radius = mix(radius,target,taper*outside);
		VERTEX.xz = dir*mix(r,radius,digit);
		NORMAL.xz = turn*NORMAL.xz;
		contact = digit*(1.0-smoothstep(0.0,0.014,radius-target))*(0.14+0.15*press);
		float weight = smoothstep(-0.062,0.007,VERTEX.z-wrist.z)*(1.0-digit);
		VERTEX = mix(VERTEX,wrist+bend*(VERTEX-wrist),weight);
		NORMAL = normalize(mix(NORMAL,bend*NORMAL,weight));
	} else if (dot(fold,fold)>0.00001) {
		// UV.y runs from the wrist to the elbow. Leave both end rings fixed.
		vec2 radial = normalize(VERTEX.xz);
		float inside = max(0.0,dot(fold.xy,radial));
		float u = UV.y;
		float gather = smoothstep(0.09,0.32,u)*(1.0-smoothstep(0.89,1.0,u));
		float strength = gather*(inside*inside*(0.32+0.68*u)+0.46*fold.z);
		float wave = 38.0*u+radial.x*2.7+radial.y*1.9+fold.z*1.3;
		tuck = strength*sin(wave);
		VERTEX.xz += radial*(0.0065*tuck+0.002*strength);
		NORMAL = normalize(NORMAL+vec3(0.0,0.247*strength*cos(wave),0.0));
	}
}

void fragment(){
	vec2 plane = local.xy + local.z*vec2(0.58,0.27);
	float fleck = texture(grain_map,plane*12.0).g;
	if (wrist_band>0.5) {
		bool strap = wrist_band>1.5;
		vec2 wrap = UV*vec2(2.0,strap ? 0.16 : 0.42);
		float distance_edge = abs(local.y)-(strap ? 0.014 : 0.041);
		float stitch = 1.0-smoothstep(0.00038,0.00145,abs(distance_edge));
		stitch *= smoothstep(0.14,0.35,fract(UV.x*53.0))*(1.0-smoothstep(0.002,0.006,fwidth(distance_edge)));
		float crease = 1.0-smoothstep(0.0004,0.0025,abs(distance_edge+0.002));
		vec3 hide_color = texture(hide,wrap).rgb*(strap ? vec3(0.82,0.92,0.98) : vec3(1.51,1.68,1.57));
		ALBEDO = mix(hide_color*(1.0-0.44*crease),vec3(0.51,0.31,0.13),stitch*0.79);
		ROUGHNESS = 0.36+0.51*texture(leather_rough,wrap).r;
		vec2 nap = texture(leather_normal,wrap).rg*2.0-1.0;
		NORMAL = normalize(NORMAL+0.72*(TANGENT*nap.x+BINORMAL*nap.y));
		AO = 1.0-0.41*crease;
	} else if (glove) {
		AO = 1.0-1.6*contact;
		vec3 w = pow(abs(axis),vec3(4.0));
		w /= max(0.001,w.x+w.y+w.z);
		vec3 p = local*5.2;
		vec3 leather = texture(hide,p.yz).rgb*w.x + texture(hide,p.xz).rgb*w.y + texture(hide,p.xy).rgb*w.z;
		vec2 grain_uv = vec2(local.x+local.z*0.64,local.y-local.z*0.71)*5.2;
		vec2 pores_n = texture(leather_normal,grain_uv).rg*2.0-1.0;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec3 tx = cross(dy,NORMAL), ty = cross(NORMAL,dx);
		vec3 tangent = tx*dFdx(grain_uv.x)+ty*dFdy(grain_uv.x);
		vec3 bitangent = tx*dFdx(grain_uv.y)+ty*dFdy(grain_uv.y);
		float inv_len = inversesqrt(max(max(dot(tangent,tangent),dot(bitangent,bitangent)),1e-18));
		NORMAL = normalize(NORMAL+(pores_n.x*tangent+pores_n.y*bitangent)*inv_len*0.85);
		float seam = local.x + 0.34*local.y - 0.22*local.z;
		float pad = smoothstep(-0.029,-0.026,seam);
		float stitch = (1.0-smoothstep(0.00045,0.0014,abs(seam+0.022))) * smoothstep(0.22,0.36,fract(110.0*(local.y+local.z)));
		stitch *= 1.0-smoothstep(0.001,0.004,fwidth(seam));
		float pores = texture(grain_map,plane*43.0).b;
		float grain_height = dot(leather,vec3(0.28,0.57,0.15))+pores*0.24+stitch*0.16;
		NORMAL = normalize(NORMAL+clamp(vec3(-dFdx(grain_height),dFdy(grain_height),0.0),vec3(-0.14),vec3(0.14)));
		float crease = smoothstep(0.0,0.006,abs(seam+0.026));
		float nap = smoothstep(0.26,0.69,0.61*pores+0.39*fleck);
		vec3 tan_hide = mix(leather*vec3(1.65,1.98,1.84),vec3(0.14,0.125,0.105),0.20*nap);
		ALBEDO = mix(vec3(0.026,0.022,0.019)+leather*0.16,tan_hide,pad)*(0.72+0.42*fleck)*(0.55+0.45*crease);
		ALBEDO = mix(ALBEDO,vec3(0.57,0.38,0.17),stitch*0.85);
		float piping = 1.0-smoothstep(0.0006,0.0022,abs(seam+0.029));
		ALBEDO *= 1.0-0.45*piping;
		float scuff = smoothstep(0.49,0.72,pores+0.21*fleck)*pad;
		ALBEDO = mix(ALBEDO,vec3(0.46,0.256,0.115),scuff*0.28);
		// Reinforced leather over the tips and darker flex seams across each joint.
		float flex = min(abs(finger.y-0.32),abs(finger.y-0.69));
		float visible = 1.0-smoothstep(0.04,0.16,fwidth(finger.y));
		float valley = (1.0-smoothstep(0.007,0.046,flex))*finger.x*visible;
		float edging = (1.0-smoothstep(0.0,0.018,abs(flex-0.049)))*finger.x*visible;
		float cap = smoothstep(0.73,0.80,finger.y)*finger.x;
		ALBEDO *= mix(vec3(1.0),vec3(0.71,0.69,0.65),cap);
		ALBEDO *= 1.0-valley*(0.37+0.21*finger.z)+0.21*edging;
		AO *= 1.0-0.37*valley;
		NORMAL = normalize(NORMAL+0.24*vec3(dFdx(valley),-dFdy(valley),0.0));
		ROUGHNESS = 0.33+0.46*texture(leather_rough,grain_uv).r+0.13*pores-0.14*scuff;
	} else {
		vec2 uv = UV*vec2(1.0,1.18);
		vec3 cloth = texture(denim,uv).rgb;
		vec3 arm = texture(denim_arm,uv).rgb;
		float threads = dot(cloth,vec3(0.24,0.64,0.12));
		ALBEDO = mix(cloth,vec3(threads)*vec3(0.71,1.06,1.01),0.70)*(0.82+0.38*fleck);
		float hem = abs(UV.y-0.132);
		float seam = min(hem,abs(fract(UV.x*2.0+0.13)-0.5));
		float double_row = abs(abs(seam-0.013)-0.007);
		float path = hem<0.024 ? UV.x*64.0 : UV.y*78.0;
		float stitch = (1.0-smoothstep(0.0008,0.003,double_row))*smoothstep(0.12,0.28,fract(path));
		stitch *= 1.0-smoothstep(0.004,0.016,fwidth(seam));
		ALBEDO *= (0.58+0.42*smoothstep(0.0,0.005,seam))*(0.72+0.28*arm.r);
		ALBEDO = mix(ALBEDO,vec3(0.44,0.32,0.16),stitch*0.78);
		vec2 weave = texture(denim_normal,uv).rg*2.0-1.0;
		NORMAL = normalize(NORMAL+(TANGENT*weave.x+BINORMAL*weave.y)*0.72);
		ROUGHNESS = clamp(arm.g*0.75+0.26,0.61,0.99);
		float fold_shadow = clamp(-tuck,0.0,1.0);
		ALBEDO *= 1.0-0.35*fold_shadow+0.08*max(0.0,tuck);
		AO = arm.r*(1.0-0.35*fold_shadow);
		RIM = 0.12;
		RIM_TINT = 0.63;
	}
	// Larger patches bridge individual grains. Grip pressure wipes the palm clean.
	float clumps = texture(grain_map,plane*3.4).r;
	float cuff = glove ? 0.0 : 1.0-smoothstep(0.0,0.065,abs(UV.y-0.132));
	float deposit = buildup*smoothstep(0.34,0.74,fleck+0.29*(texture(grain_map,plane*38.0).r-0.5));
	// Dust catches first on the knuckles and the folds close to the cuff.
	float specks = texture(grain_map,plane*67.0).b;
	float exposed = glove ? 1.0-smoothstep(0.015,0.15,local.z) : smoothstep(-0.28,0.44,local.y);
	float patch = smoothstep(0.85-0.43*buildup,1.0-0.38*buildup,0.55*fleck+0.45*specks);
	deposit = clamp(deposit*(0.29+0.48*exposed)+patch*exposed*buildup*0.62,0.0,0.92);
	float crust = smoothstep(0.68-0.24*buildup,0.79-0.23*buildup,0.51*clumps+0.31*fleck+0.18*specks);
	deposit = max(deposit,buildup*crust*(0.26+0.41*exposed+0.21*cuff))*(1.0-3.0*contact);
	// Loose material collects in broken streaks on the leading cuff.
	// Reuse the weave samples and keep the contact strip rubbed clean.
	float trap = glove ? exposed : clamp(0.18+0.58*exposed+0.29*cuff+0.3*abs(tuck),0.0,1.0);
	float grit = smoothstep(0.63-0.27*fallout,0.79-0.21*fallout,0.53*specks+0.47*clumps);
	float loose = fallout*trap*grit*(1.0-3.0*contact);
	deposit = clamp(deposit+loose*(1.0-deposit)*0.87,0.0,0.94);
	vec3 powder = residue*(0.72+0.77*fleck)+vec3(0.047,0.039,0.029)*(1.0-smear);
	powder *= 1.0+loose*(specks-0.42)*0.72;
	ALBEDO = mix(ALBEDO,powder,deposit);
	ROUGHNESS = mix(ROUGHNESS,0.98,deposit);
	// Wet soil lodges in the creases and dries under subsequent dry cuts.
	float streak = texture(grain_map,plane*vec2(46.0,9.0)).g;
	float mud = smear*smoothstep(0.36,0.72,streak+0.22*fleck)*(glove ? 0.85 : 0.28+0.35*cuff);
	mud *= (0.56+0.44*crust)*(1.0-2.0*contact);
	ALBEDO = mix(ALBEDO,residue*0.38,mud);
	ROUGHNESS = mix(ROUGHNESS,0.39,mud);
	float rubbed = glove ? smoothstep(0.024,0.106,abs(local.x)+0.5*abs(local.z)) : smoothstep(0.27,0.46,abs(local.y));
	float threadbare = smoothstep(0.36,0.67,fleck+0.13*sin(plane.y*410.0));
	float wear = abrasion*rubbed*threadbare*(1.0-max(mud,deposit));
	ALBEDO = mix(ALBEDO,glove ? vec3(0.49,0.29,0.15) : vec3(0.25,0.26,0.19),wear*0.63);
	float wet = damp*(glove ? 1.0 : smoothstep(0.12,0.47,local.y));
	// Wick from the wrist through the weave, preserving dry powder on top.
	float distance_to_cuff = glove ? length(local-wrist)*3.8 : UV.y;
	float front = 0.06+perspiration*0.52+0.18*(streak-0.5)+0.10*(specks-0.5);
	float sweat = perspiration*(1.0-smoothstep(front-0.11,front+0.12,distance_to_cuff));
	sweat *= 1.0-max(mud,deposit)*0.72;
	ALBEDO *= 1.0-sweat*(glove ? 0.24 : 0.34);
	ROUGHNESS = mix(ROUGHNESS,glove ? 0.42 : 0.66,sweat*0.81);
	ALBEDO *= (1.0-0.39*wet)*(1.0-contact);
	ROUGHNESS = mix(ROUGHNESS,0.28,wet*0.86);
	SPECULAR = 0.19+0.24*wet;
	EMISSION = ALBEDO*0.075;
}
