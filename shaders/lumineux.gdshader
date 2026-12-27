shader_type spatial;
render_mode cull_disabled;
// COLOR.rgb = nuance, COLOR.a = part lumineuse ; INSTANCE_CUSTOM.rgb = teinte, .a = flottement
uniform float force = 0.75;
varying vec3 t; varying float ph;
void vertex(){
	t=INSTANCE_CUSTOM.rgb; vec3 o=MODEL_MATRIX[3].xyz; ph=o.x*0.7+o.z*0.9;
	float b=INSTANCE_CUSTOM.a;
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz+vec3(sin(TIME*0.5+ph)*0.5,sin(TIME*0.8+ph)*0.35,cos(TIME*0.4+ph)*0.5)*b;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 c=mix(t,t*t,0.45)*COLOR.rgb*1.15;
#else
	vec3 c=t*t*COLOR.rgb;
#endif
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float r=pow(1.0-abs(dot(NORMAL,VIEW)),2.0);
	ALBEDO=c*0.55;
	EMISSION=c*(COLOR.a*force*(0.8+0.2*sin(TIME*1.3+ph))+r*0.35);
	ROUGHNESS=0.35;
}
