shader_type spatial;
// Version Quest : lumiere calculee par sommet, une seule lecture de texture par pixel.
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform vec3 ecorce : source_color = vec3(0.26,0.18,0.14);
uniform float lueur = 0.0; uniform float vent = 1.0; uniform float jour = 1.0; uniform float givre = 0.0;
uniform float borne = 99.0;   // clarte a ne pas depasser : la nuit, une fleur pale trop eclairee virait au blanc pur
uniform float pousse = 0.0;   // distance ou une plante de paroi commence a grandir (0 : toujours en taille)
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5); uniform vec3 q_voile = vec3(0.0);
varying vec3 lum; varying float f;
void vertex(){
	vec3 c=INSTANCE_CUSTOM.rgb; c*=c*1.12; vec3 o=MODEL_MATRIX[3].xyz; float ph=o.x*0.13+o.z*0.11;
	VERTEX+=(vec3(sin(TIME*1.1+ph+VERTEX.y*0.25),0.4*sin(TIME*2.3+VERTEX.x*1.3),cos(TIME*0.9+ph*1.4))*0.09)*COLOR.a*vent;
	if(pousse>0.0) VERTEX=mix(VERTEX,o,smoothstep(pousse*0.7,pousse,distance(o,CAMERA_POSITION_WORLD)));
	c=mix(c,c*vec3(1.18,1.05,0.72),COLOR.g*0.8);
	c=mix(c,vec3(0.70,0.80,0.92),givre*smoothstep(0.42,0.86,COLOR.r)*COLOR.b*0.85);
	float nl=dot(normalize(NORMAL),q_dir); float w=max(0.0,(nl+0.9)*0.277)+0.10;
	vec3 L=q_amb+q_soleil*w; f=step(0.5,COLOR.b);
	vec3 feuille=c*mix(0.34,1.08,COLOR.r)*L+c*(0.30*jour+lueur)*COLOR.r;
	feuille*=min(1.0,borne/max(dot(feuille,vec3(0.30,0.59,0.11)),0.001));
	lum=mix(ecorce*(0.7+0.5*COLOR.g)*mix(0.5,1.0,COLOR.r)*(q_amb+q_soleil*max(nl,0.0)),feuille,f);
}
void fragment(){
	vec4 t=texture(atlas,UV);
	ALPHA=mix(1.0,t.a,f); ALPHA_SCISSOR_THRESHOLD=0.42;
	ALBEDO=lum*mix(vec3(1.0),t.rgb,f)+q_voile;
}
