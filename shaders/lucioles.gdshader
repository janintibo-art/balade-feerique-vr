shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Particules feeriques qui entourent toujours le joueur.
uniform sampler2D halo; uniform vec3 couleur_a : source_color; uniform vec3 couleur_b : source_color;
uniform float taille=0.05; uniform float force=1.5; uniform vec3 boite=vec3(36.0,9.0,36.0); uniform float chute=0.0; uniform float base_y=0.0;
varying vec4 c;
void vertex(){
	vec4 r=INSTANCE_CUSTOM; vec3 cam=CAMERA_POSITION_WORLD; float t=TIME;
	vec3 p=r.xyz*boite+vec3(sin(t*0.4+r.w*50.0),0.6*sin(t*0.7+r.w*90.0),cos(t*0.33+r.w*70.0))*0.8;
	p.y-=t*chute*(0.6+r.w); p.x+=t*chute*0.5;
	vec3 o=vec3(cam.x,cam.y+base_y+boite.y*0.25,cam.z);
	p=mod(p-o+boite*0.5,boite)-boite*0.5+o;
	float d=distance(p,cam);
	float pulse=0.55+0.45*sin(t*(1.0+r.w*2.0)+r.w*80.0);
	c=vec4(mix(couleur_a,couleur_b,step(0.5,fract(r.w*7.0)))*force,pulse*smoothstep(0.6,2.0,d)*smoothstep(boite.x*0.5,boite.x*0.3,d));
	vec3 rt=INV_VIEW_MATRIX[0].xyz, up=INV_VIEW_MATRIX[1].xyz;
	vec3 w=p+(rt*VERTEX.x+up*VERTEX.y)*taille*(0.6+r.w);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.0)).xyz;
}
void fragment(){ float a=texture(halo,UV).a; ALBEDO=c.rgb; ALPHA=a*c.a; }
