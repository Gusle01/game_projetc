shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform int finish = 0;
uniform vec3 residue : source_color = vec3(0.35,0.25,0.14);
uniform float buildup = 0.0;
varying vec3 local;

void vertex(){
	local = VERTEX;
}

void fragment(){
	vec2 plane = local.xy + local.z*vec2(0.58,0.27);
	vec4 mottling = texture(grain_map,plane*3.8);
	float specks = texture(grain_map,plane*13.5).b;
	vec3 body = tint;
	if (finish==0) {
		// The forged scoop is brighter where repeated contact polishes the edge.
		float lip = local.y+3.7*local.x*local.x;
		float wear = smoothstep(0.51,0.58,lip+0.026*(mottling.g-0.5));
		float scratches = texture(grain_map,plane*vec2(10.0,0.62)).b;
		float stain = smoothstep(0.52,0.75,mottling.g+0.17*(specks-0.5));
		float grime = buildup*stain*smoothstep(0.39,0.52,lip)*(1.0-0.75*wear);
		body *= 0.40+0.84*mottling.g+0.23*(scratches-0.5);
		body = mix(body,vec3(0.41,0.42,0.39),wear*0.43);
		body = mix(body,residue*0.58,grime);
		METALLIC = 0.48-0.39*grime;
		SPECULAR = 0.25;
		ROUGHNESS = clamp(0.69+0.16*mottling.g-0.14*wear+0.27*grime,0.21,0.97);
		float glint = pow(max(0.0,dot(reflect(-VIEW,NORMAL),normalize(vec3(0.23,0.81,0.52)))),6.0);
		EMISSION = body*(0.19+0.32*glint+0.13*wear)*(1.0-0.65*grime);
	} else if (finish==1) {
		float rings = length(local.xz+vec2(0.023,0.013))*1300.0 + 4.0*mottling.r+1.9*sin(local.y*15.0);
		float fibres = texture(grain_map,vec2(plane.x*26.0,local.y*0.74)).g;
		body *= 0.51+0.68*fibres+0.074*sin(rings)+0.19*(specks-0.5);
		ROUGHNESS = 0.68;
		EMISSION = body*0.13;
	} else if (finish==3) {
		// Use local metres so sleeve and jacket weave share a scale.
		float fold = sin(plane.y*105.0 + 4.0*mottling.r + 2.0*plane.x);
		float weave = texture(grain_map,plane*vec2(20.0,7.0)).g;
		body *= 0.54+0.42*mottling.g+0.31*weave+0.046*fold;
		ROUGHNESS = 0.89;
		SPECULAR = 0.19;
	} else {
		vec4 hide = texture(grain_map,UV*2.0);
		body *= 0.58+0.61*hide.g+0.22*hide.b-0.15*hide.a;
		ROUGHNESS = 0.87;
		EMISSION = body*0.09;
	}
	ALBEDO = body;
}
