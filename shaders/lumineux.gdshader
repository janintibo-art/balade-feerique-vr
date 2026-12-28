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
	// une aiguille de glace plus mince qu'un point d'image : au bord, sa couleur est prolongee hors du triangle, negative ou enorme, et le reflet de l'eau l'etalait en points noirs
	vec4 k=clamp(COLOR,0.0,1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 c=mix(t,t*t,0.45)*k.rgb*1.15;
#else
	vec3 c=t*t*k.rgb;
#endif
	if(!FRONT_FACING) NORMAL=-NORMAL;
	float r=1.0-min(abs(dot(NORMAL,VIEW)),1.0); r*=r;
	ALBEDO=c*0.55;
	EMISSION=c*(k.a*force*(0.8+0.2*sin(TIME*1.3+ph))+r*0.35);
	ROUGHNESS=0.35;
}
