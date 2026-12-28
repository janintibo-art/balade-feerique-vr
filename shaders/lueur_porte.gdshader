shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Quest : la lueur d'une porte de lumiere, ruban toujours tourne vers l'oeil, et son reflet dans l'eau calme (sur PC, l'image a son halo et de vrais reflets).
// VERTEX = un point de l'anneau, NORMAL = sa tangente, UV.x = de -1 a 1 en travers du ruban
uniform vec4 teinte : source_color = vec4(1.0); uniform float large = 0.75;
uniform float eau = 0.0;   // pour le reflet : hauteur du centre de l'anneau au-dessus de l'eau
uniform float centre = 100.0;   // pour la lueur : la meme hauteur, pour s'eteindre avant l'eau au lieu d'y etre coupee net
global uniform float temps_eau;
varying float force; varying vec2 ou;
float ride(float y){ float i=floor(y); y-=i; vec2 h=fract(sin(vec2(i,i+1.0)*12.9898)*4375.85); return mix(h.x,h.y,y*y*(3.0-2.0*y)); }
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 t=mat3(MODEL_MATRIX)*NORMAL; float niveau=MODEL_MATRIX[3].y-eau; force=1.0; float haut=p.y-niveau; float k=1.0;
	if(eau>0.0){ p.y=niveau-haut; t.y=-t.y; }
	vec3 vu=p-CAMERA_POSITION_WORLD; if(eau<=0.0) force=smoothstep(0.7,2.8,length(vu)); p+=normalize(cross(t,vu))*UV.x*large; ou=vec2(p.x+p.z,niveau-p.y);
	if(eau>0.0){
		// les deux yeux le voient a sa place, sous l'eau, mais il a la profondeur de la surface : la coque et les rives le cachent, pas l'eau
		// (elle monte vers l'amont, de 2 a 12 mm par metre, et la houle y ajoute 5 cm)
		float a=CAMERA_POSITION_WORLD.y-niveau; float b=max(a+max(ou.y,0.0),0.01); float d=length(vu.xz); float loin=d*a/b;
		k=clamp((a-min(0.07+0.010*(d-loin),0.5*a))/b,0.02,1.0);
		force=min(1.8*(0.03+0.97*pow(clamp(1.0+vu.y/length(vu),0.0,1.0),4.6)),1.0)*smoothstep(0.05,0.20,a);
		force*=max(smoothstep(4.0,7.0,loin),smoothstep(0.65,0.45,a)); // rien au ras d'un bateau ; le nageur, lui, le voit jusqu'a ses yeux
	}
	vec4 c=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.0); c.z+=PROJECTION_MATRIX[3][2]*(1.0/k-1.0); POSITION=c;
}
void fragment(){
	float x=UV.x; float s=0.0; float coeur=0.0;
	if(eau>0.0){ // les rides decalent chaque tranche du reflet et l'effilochent de plus en plus vers le bas
		float y=ou.y+0.03*sin(ou.x*3.0+temps_eau); float bas=smoothstep(-0.5,3.5,y); float net=smoothstep(0.12,0.04,fwidth(ou.y));
		x+=(ride(y*5.0-temps_eau*1.1)-0.5)*0.8*bas+(ride(y*17.0+temps_eau*2.3)-0.5)*0.9*bas*net;
		x=max(1.0-x*x,0.0); coeur=x*x*x; coeur*=coeur; float r=ride(y*13.0-temps_eau*1.7+ou.x*0.6);
		s=(x*x*0.24+coeur*0.56)*mix(1.0,smoothstep(0.15,0.75,r)*1.5,bas*net)*smoothstep(-0.06,0.0,ou.y)*(1.0-0.35*bas); coeur*=0.22;
	} else { x=max(1.0-x*x,0.0); s=x*x*x*0.45*smoothstep(0.05,0.70,centre-ou.y); }
	s=min(teinte.a*force*s,1.0); ALBEDO=mix(teinte.rgb,vec3(1.0),coeur)*s; ALPHA=s*0.6;
}
