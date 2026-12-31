shader_type spatial;
uniform vec3 tint : source_color;
uniform float clarity = 1.0;
varying vec3 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = reflect(-VIEW,n);
	float rim = pow(1.0-clamp(dot(VIEW,n),0.0,1.0),3.0);
	vec3 ray = refract(-VIEW,n,0.64);
	vec3 inside = point+0.54*ray;
	float cuts = cos(8.0*atan(inside.x,inside.z+0.00001)+inside.y*3.0);
	float fire = smoothstep(0.74,1.0,cuts)*clarity;
	float window = smoothstep(0.64,0.96,dot(r,normalize(vec3(-0.6,0.8,0.3))));
	float strip = 1.0-smoothstep(0.025,0.105,abs(r.x+0.5*r.y-0.32));
	vec3 color = mix(tint,vec3(0.65,0.84,1.0),0.11+rim*0.46);
	ALBEDO = color*(0.52+0.32*r.y+0.16*cuts);
	ROUGHNESS = 0.26-clarity*0.18;
	METALLIC = 0.28;
	EMISSION = color*(0.17+0.38*fire+0.23*rim)+vec3(0.86,0.96,1.0)*(0.62*window+0.34*strip+0.08*fire);
}
