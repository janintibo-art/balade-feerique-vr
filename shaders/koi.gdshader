shader_type spatial;
render_mode cull_disabled, specular_disabled, unshaded, depth_draw_never, shadows_disabled;
// Carpes de lumiere sous la surface
uniform float rayon=3.0; uniform float vitesse=0.6; uniform float force=1.0;
uniform mat4 coque;   // ramene la coque (ou la tete du nageur) a une boule de rayon 1 : les carpes s'effacent en y entrant
global uniform float temps_eau;
varying vec3 t; varying float f;
void vertex(){
	t=INSTANCE_CUSTOM.rgb; float ph=INSTANCE_CUSTOM.a*6.2832; float T=TIME;
	float an=T*vitesse/rayon*(0.8+0.4*INSTANCE_CUSTOM.a)+ph; float r=rayon*(0.55+0.45*sin(ph*5.0+T*0.11));
	float q=VERTEX.z; float x=VERTEX.x+sin(q*7.0-T*6.0+ph)*0.05*(q+0.25);
	vec3 av=normalize(vec3(-sin(an),0.0,cos(an))); vec3 dr=normalize(cross(av,vec3(0.0,1.0,0.0)));
	VERTEX=vec3(cos(an)*r,-0.05,sin(an)*r)+dr*x+vec3(0.0,VERTEX.y,0.0)-av*q;
	// elle monte et descend avec la houle des eaux calmes (la meme que dans eau.gdshader)
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float o=0.03*(sin(-w.z*0.9-temps_eau*2.6+w.x*0.35)+0.6*sin(-w.z*0.47+w.x*0.8-temps_eau*1.7)); VERTEX.y+=o; w.y+=o;
	vec3 vc=CAMERA_POSITION_WORLD-w; f=(0.75+0.25*sin(T*1.7+ph*3.0))*smoothstep(1.0,1.5,length((coque*vec4(w,1.0)).xyz))*smoothstep(0.05,0.12,vc.y/max(length(vc),0.01));
	// les deux yeux la voient a sa vraie place, sous l'eau ; seule sa profondeur est avancee, pour qu'elle se dessine par-dessus la surface
	float k=clamp(0.075/max(vc.y,0.01),0.0,0.45); vec4 p=PROJECTION_MATRIX*MODELVIEW_MATRIX*vec4(VERTEX,1.0); p.z+=PROJECTION_MATRIX[3][2]*k/(1.0-k); POSITION=p;
}
void fragment(){ ALBEDO=t*COLOR.rgb*force; ALPHA=COLOR.a*f*0.78; }
