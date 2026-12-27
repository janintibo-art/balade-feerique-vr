shader_type spatial;
render_mode cull_disabled, specular_disabled, unshaded, depth_draw_never, shadows_disabled;
// Carpes de lumiere sous la surface
uniform float rayon=3.0; uniform float vitesse=0.6; uniform float force=1.0;
varying vec3 t; varying float f;
void vertex(){
	t=INSTANCE_CUSTOM.rgb; float ph=INSTANCE_CUSTOM.a*6.2832; float T=TIME;
	float an=T*vitesse/rayon*(0.8+0.4*INSTANCE_CUSTOM.a)+ph; float r=rayon*(0.55+0.45*sin(ph*5.0+T*0.11));
	float q=VERTEX.z; float x=VERTEX.x+sin(q*7.0-T*6.0+ph)*0.05*(q+0.25);
	vec3 av=normalize(vec3(-sin(an),0.0,cos(an))); vec3 dr=normalize(cross(av,vec3(0.0,1.0,0.0)));
	VERTEX=vec3(cos(an)*r,-0.05,sin(an)*r)+dr*x+vec3(0.0,VERTEX.y,0.0)-av*q;
	// rapproche de l'oeil le long du regard : visible juste sous la surface
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 vc=CAMERA_POSITION_WORLD-w; w+=vc*min(0.6/max(length(vc),0.01),0.3); VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
	f=0.75+0.25*sin(T*1.7+ph*3.0);
}
void fragment(){ ALBEDO=t*COLOR.rgb*force; ALPHA=COLOR.a*f*0.78; }
