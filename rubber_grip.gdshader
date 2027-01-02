shader_type spatial;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
instance uniform float pressure = 0.0;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	// Two crossing sets of moulded grooves, softened below pixel size.
	vec2 uv = vec2(UV.x*32.0,local.y*113.0);
	vec2 grooves = vec2(uv.x+uv.y,uv.x-uv.y);
	vec2 span = fwidth(grooves);
	vec2 grid = abs(fract(grooves)-0.5);
	vec2 lines = (1.0-smoothstep(vec2(0.03),vec2(0.13)+span*0.4,grid))
		*(1.0-smoothstep(vec2(0.19),vec2(0.58),span));
	float recess = max(lines.x,lines.y);
	float dust = texture(grain,UV*vec2(2.0,2.5)).g;
	float shade = (1.0-smoothstep(0.056,0.094,abs(local.y)))*(0.31+0.29*pressure);
	ALBEDO = vec3(0.038,0.034,0.029)*(0.64+dust)*(1.0-recess*0.58)*(1.0-shade);
	NORMAL = normalize(NORMAL+vec3(dFdx(recess),-dFdy(recess),0.0)*0.32);
	ROUGHNESS = 0.63+0.17*recess+0.09*dust;
	AO = (1.0-shade)*(1.0-0.26*recess);
}
