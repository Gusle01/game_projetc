shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 shaft_tint : source_color = vec4(1.0);
uniform vec4 disturbance = vec4(0.0);
uniform float lamp_power = 0.0;
uniform vec2 scatter = vec2(1.0,0.64);
uniform vec3 lamp_origin;
uniform vec3 lamp_axis = vec3(0,0,-1);
uniform vec4 impact_tint : source_color = vec4(1.0);
varying vec3 tint;
varying float fade;
void vertex() {
	vec3 center = (VIEW_MATRIX * MODEL_MATRIX[3]).xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 ray = center-lamp_origin;
	float along = dot(ray,lamp_axis);
	float radius = length(ray-lamp_axis*along)/max(0.01,along);
	float lit = (1.0-smoothstep(0.22*scatter.y,scatter.y,radius))*smoothstep(0.05,0.22,along);
	fade = smoothstep(0.65,1.85,-center.z) * (0.006+1.65*scatter.x*lit*lit*lamp_power)/(1.0+0.043*center.z*center.z);
	tint = shaft_tint.rgb;
	if (disturbance.w>0.0 && along>0.0 && lamp_power>0.0) {
		vec3 delta = MODEL_MATRIX[3].xyz-disturbance.xyz;
		float cloud = (1.0-smoothstep(0.18,2.1,length(delta)))*disturbance.w;
		// A small swirl in world space remains stable when turning the camera.
		vec3 drift = vec3(cos(delta.y*5.2+disturbance.w*3.7),
			sin(4.0*delta.x+disturbance.w*5.2),sin(delta.z*5.4+disturbance.w*4.3));
		center += mat3(VIEW_MATRIX)*drift*cloud*0.074;
		size *= 1.0+0.36*cloud*lit;
		float alignment = clamp(along/max(0.01,length(ray)),0.0,1.0);
		float phase = 0.54+0.72*pow(alignment,12.0);
		float scatter_light = cloud*lit*lamp_power;
		tint *= mix(vec3(1.0),impact_tint.rgb,min(1.0,scatter_light));
		fade *= 1.0+3.1*scatter_light*phase;
	}
	POSITION = PROJECTION_MATRIX * vec4(center + VERTEX*size,1.0);
}
void fragment() {
	float d = length(UV-vec2(0.5))*2.0;
	float glint = pow(max(0.0,1.0-d*2.2),3.0);
	ALBEDO = COLOR.rgb*tint*(1.0+1.4*glint);
	ALPHA = COLOR.a * fade * (1.0-smoothstep(0.08,1.0,d))*0.72;
}
