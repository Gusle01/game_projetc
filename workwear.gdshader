shader_type spatial;
uniform float abrasion = 0.0;
uniform float damp = 0.0;
uniform float smear = 0.0;
uniform float buildup = 0.0;
uniform vec3 residue : source_color = vec3(0.0);

uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide : source_color, repeat_enable, filter_linear_mipmap;
uniform bool glove = false;
uniform vec3 wrist;
uniform mat3 bend;
varying vec3 local;
varying vec3 axis;

void vertex(){
	local = VERTEX;
	axis = NORMAL;
	if (glove) {
		float weight = smoothstep(-0.062,0.007,VERTEX.z-wrist.z);
		VERTEX = mix(VERTEX,wrist+bend*(VERTEX-wrist),weight);
		NORMAL = normalize(mix(NORMAL,bend*NORMAL,weight));
	}
}

void fragment(){
	vec2 plane = local.xy + local.z*vec2(0.58,0.27);
	float fleck = texture(grain_map,plane*12.0).g;
	if (glove) {
		vec3 w = pow(abs(axis),vec3(4.0));
		w /= max(0.001,w.x+w.y+w.z);
		vec3 p = local*3.7;
		vec3 leather = texture(hide,p.yz).rgb*w.x + texture(hide,p.xz).rgb*w.y + texture(hide,p.xy).rgb*w.z;
		float seam = local.x + 0.34*local.y - 0.22*local.z;
		float pad = smoothstep(-0.029,-0.026,seam);
		float stitch = (1.0-smoothstep(0.00045,0.0014,abs(seam+0.022))) * smoothstep(0.22,0.36,fract(110.0*(local.y+local.z)));
		stitch *= 1.0-smoothstep(0.001,0.004,fwidth(seam));
		float pores = texture(grain_map,plane*43.0).b;
		float grain_height = dot(leather,vec3(0.28,0.57,0.15))+pores*0.24+stitch*0.16;
		NORMAL = normalize(NORMAL+clamp(vec3(-dFdx(grain_height),dFdy(grain_height),0.0),vec3(-0.14),vec3(0.14)));
		float crease = smoothstep(0.0,0.006,abs(seam+0.026));
		vec3 tan_hide = leather*vec3(2.1,2.35,2.05);
		ALBEDO = mix(vec3(0.026,0.022,0.019)+leather*0.16,tan_hide,pad)*(0.72+0.42*fleck)*(0.55+0.45*crease);
		ALBEDO = mix(ALBEDO,vec3(0.57,0.38,0.17),stitch*0.85);
		float scuff = smoothstep(0.49,0.72,pores+0.21*fleck)*pad;
		ALBEDO = mix(ALBEDO,vec3(0.46,0.256,0.115),scuff*0.28);
		ROUGHNESS = 0.58+0.17*fleck+0.12*pores-0.14*scuff;
	} else {
		float fold = sin(plane.y*96.0+3.7*texture(grain_map,plane*2.0).r+1.8*plane.x);
		float yarn = sin(plane.x*640.0)*sin(plane.y*580.0);
		float thread = yarn*(1.0-smoothstep(0.001,0.005,length(fwidth(plane))));
		float weave = texture(grain_map,plane*vec2(20.0,7.0)).g;
		ALBEDO = vec3(0.062,0.086,0.078)*(0.42+0.42*fleck+0.46*weave+0.16*fold+0.08*thread);
		float welt = abs(local.x+0.041+0.018*local.y);
		float hem = abs(local.y-0.412);
		float seam = 1.0-smoothstep(0.0018,0.006,min(welt,hem*0.42));
		float stitch = (1.0-smoothstep(0.0003,0.0016,abs(welt-0.004)))*smoothstep(0.25,0.48,fract(local.y*43.0));
		ALBEDO *= (1.0-0.46*seam);
		ALBEDO += vec3(0.088,0.075,0.048)*stitch;
		ROUGHNESS = 0.81+0.15*weave;
		float fabric = weave*0.32+thread*0.08-0.25*seam;
		NORMAL = normalize(NORMAL+clamp(vec3(-dFdx(fabric),dFdy(fabric),0.0),vec3(-0.12),vec3(0.12)));
	}
	float deposit = buildup*smoothstep(0.34,0.74,fleck+0.29*(texture(grain_map,plane*38.0).r-0.5));
	deposit *= glove ? 0.88 : 0.43*smoothstep(0.0,0.43,abs(local.y));
	ALBEDO = mix(ALBEDO,residue*(0.62+0.76*fleck),deposit);
	ROUGHNESS = mix(ROUGHNESS,0.98,deposit);
	// Wet soil lodges in the creases and dries under subsequent dry cuts.
	float streak = texture(grain_map,plane*vec2(46.0,9.0)).g;
	float mud = smear*smoothstep(0.36,0.72,streak+0.22*fleck)*(glove ? 0.85 : 0.28);
	ALBEDO = mix(ALBEDO,residue*0.38,mud);
	ROUGHNESS = mix(ROUGHNESS,0.39,mud);
	float rubbed = glove ? smoothstep(0.024,0.106,abs(local.x)+0.5*abs(local.z)) : smoothstep(0.27,0.46,abs(local.y));
	float threadbare = smoothstep(0.36,0.67,fleck+0.13*sin(plane.y*410.0));
	float wear = abrasion*rubbed*threadbare;
	ALBEDO = mix(ALBEDO,glove ? vec3(0.49,0.29,0.15) : vec3(0.25,0.26,0.19),wear*0.63);
	float wet = damp*(glove ? 1.0 : smoothstep(0.12,0.47,local.y));
	ALBEDO *= 1.0-0.39*wet;
	ROUGHNESS = mix(ROUGHNESS,0.28,wet*0.86);
	SPECULAR = 0.19+0.24*wet;
	EMISSION = ALBEDO*0.13;
}
