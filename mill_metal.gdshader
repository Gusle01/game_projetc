shader_type spatial;

uniform sampler2D paint : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap;
uniform sampler2D arm : repeat_enable, filter_linear_mipmap;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
uniform vec3 extent;
uniform float metal;
varying vec3 local;
varying vec3 axis;

void vertex() {
	local = VERTEX;
	axis = NORMAL;
}

void fragment() {
	vec3 n = normalize(axis);
	vec3 p = local + MODEL_MATRIX[3].xyz;
	vec2 uv = vec2(p.x+0.68*p.z,p.y+0.63*p.z)*0.83;
	vec4 noise = texture(grit,uv*2.9);
	vec3 stock = texture(paint,uv).rgb;
	vec3 packed = texture(arm,uv).rgb;
	vec2 relief = texture(bump,uv).rg*2.0-1.0;
	vec3 dist = extent-abs(local)+abs(n);
	float edge = 1.0-smoothstep(0.001,0.012,min(dist.x,min(dist.y,dist.z)));
	float wear = smoothstep(0.63,0.79,noise.g+0.36*edge+0.13*noise.a);
	float rust = smoothstep(0.54,0.76,noise.r+0.25*noise.a-0.32*stock.r);
	vec3 body = tint*(0.51+0.56*noise.g+1.18*stock.r);
	body = mix(body,vec3(0.18,0.069,0.029),rust*0.72);
	ALBEDO = mix(body,vec3(0.44,0.41,0.34),wear*0.62);
	METALLIC = mix(metal*(1.0-0.66*rust),0.85,wear);
	ROUGHNESS = clamp(0.23+0.44*packed.g+rust*0.25-0.23*wear,0.2,0.95);
	AO = packed.r;
	NORMAL_MAP = normalize(vec3(relief*0.47,1.0))*0.5+0.5;
}
