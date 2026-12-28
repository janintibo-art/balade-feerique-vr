shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
// COLOR : r = lumiere interne, g = variation, b = 1 feuille / 0 ecorce, a = souplesse
uniform sampler2D atlas : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 ecorce : source_color = vec3(0.26,0.18,0.14);
uniform float lueur = 0.0;
uniform float vent = 1.0;
uniform float jour = 1.0;
uniform float givre = 0.0;
uniform float pousse = 0.0;   // distance ou une touffe commence a grandir (0 : toujours en taille)
uniform float borne = 99.0;   // clarte a ne pas depasser : seule la version Quest s'en sert
varying vec3 teinte; varying float dist_cam;
void vertex(){
	teinte=INSTANCE_CUSTOM.rgb;
	vec3 o=MODEL_MATRIX[3].xyz;
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float t=TIME;
	float ph=o.x*0.13+o.z*0.11;
	vec3 mv=vec3(sin(t*1.1+ph+w.y*0.25),0.4*sin(t*2.3+w.x*1.3),cos(t*0.9+ph*1.4+w.y*0.2))*0.09
	       +vec3(sin(t*3.1+w.x*2.1+w.z),sin(t*2.7+w.z*2.3),0.0)*0.025;
	w+=mv*COLOR.a*vent;
	if(pousse>0.0) w=mix(w,o,smoothstep(pousse*0.7,pousse,distance(o,CAMERA_POSITION_WORLD)));
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){
	vec4 t=texture(atlas,UV);
	bool f=COLOR.b>0.5;
	if(f){
		ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=0.42;
		vec3 c=teinte*teinte*t.rgb*1.12;
		c=mix(c,c*vec3(1.18,1.05,0.72),COLOR.g*0.8);
		c=mix(c,vec3(0.70,0.80,0.92),givre*smoothstep(0.42,0.86,COLOR.r)*(0.55+0.45*t.g));
		ALBEDO=c*mix(0.34,1.08,COLOR.r);
		BACKLIGHT=c*0.34*COLOR.r;
		EMISSION=c*lueur*COLOR.r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		EMISSION+=mix(c,vec3(dot(c,vec3(0.34))),0.12)*0.42*jour*COLOR.r;
#endif
	} else {
		ALPHA=1.0; ALPHA_SCISSOR_THRESHOLD=0.42;
		ALBEDO=ecorce*(0.7+0.5*COLOR.g)*mix(0.5,1.0,COLOR.r);
	}
	if(!FRONT_FACING) NORMAL=-NORMAL;
	ROUGHNESS=0.9;
}
