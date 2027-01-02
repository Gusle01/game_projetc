shader_type spatial;
render_mode cull_disabled;
uniform sampler2D leather : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color;
void fragment() {
	float bib = COLOR.r;
	vec2 p = vec2((UV.x-0.5)*mix(0.032,0.23,bib),UV.y);
	vec3 grain = texture(leather,p*2.2+vec2(0.5,0.2)).rgb;
	float edge = min((0.5-abs(UV.x))*mix(0.032,0.23,bib),abs(p.y-0.383));
	float hem = 1.0-smoothstep(0.002,0.005,abs(edge-0.007));
	vec2 pocket = abs(p-vec2(0.0,0.143))-vec2(0.074,0.06);
	float seam = max(pocket.x,pocket.y);
	float rivet = 1.0-smoothstep(0.006,0.009,length(vec2(abs(p.x)-0.088,p.y-0.362)));
	vec3 fabric = mix(vec3(0.11,0.051,0.021),tint,bib)*(0.54+grain.r*3.3);
	fabric *= 1.0+0.23*step(seam,0.0)*bib;
	float piping = bib*(1.0-smoothstep(0.001,0.004,abs(seam)));
	ALBEDO = mix(fabric+vec3(0.19,0.115,0.05)*max(hem,piping),vec3(0.85,0.49,0.12),rivet);
	METALLIC = rivet*0.61;
	ROUGHNESS = 0.83-0.49*rivet;
}
