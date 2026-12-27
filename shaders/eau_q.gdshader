shader_type spatial;
// Version Quest : reflet du ciel et eclat du soleil calcules a la main, ecume seulement la ou il y en a.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
// COLOR : r = profondeur, g = remous, b = chute, a = lumiere cuite
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap; uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 clair : source_color; uniform vec3 profond : source_color; uniform vec3 lueur : source_color = vec3(0.0); uniform vec3 ciel_h : source_color; uniform vec3 ciel_z : source_color;
uniform float vitesse = 1.0; uniform float jour = 1.0; uniform float plein = 0.42; uniform float houle = 0.34;
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5); uniform vec3 q_voile = vec3(0.0); uniform float q_reflet = 1.0;
global uniform float temps_eau;
varying vec3 wp; varying vec3 gn;
// Reflet des rives : hauteur de la rive a gauche et a droite, distance du plan de rive, pente du trace
uniform vec3 rive_v = vec3(0.3); uniform vec3 rive_r = vec3(0.2); uniform vec3 rive_soleil = vec3(0.0,1.0,0.0); uniform vec3 rive_cs = vec3(1.0); uniform vec3 rive_ca = vec3(0.4);
varying vec4 bords;
vec3 reflet_rive(vec3 r, vec2 u, vec3 ciel){
	vec2 lat=normalize(vec2(1.0,bords.w)); float rl=dot(r.xz,lat); float cote=step(0.0,rl); float sg=cote*2.0-1.0;
	float H=mix(bords.x,bords.y,cote); float d=max(bords.z-sg*u.x,0.5)/max(abs(rl),0.03); float y=max(r.y,0.0)*d;
	float sh=u.y+d*dot(r.xz,vec2(lat.y,-lat.x));
	float n=textureLod(bruit,vec2(sh*0.016+cote*0.37,0.13+cote*0.4),1.0).r; float n2=textureLod(bruit,vec2(sh*0.05,y*0.05+cote*0.4),1.0).r;
	float cime=H*(0.62+0.62*n); float dans=smoothstep(cime*1.06+0.35,cime*0.94-0.35,y);
	float raide=smoothstep(0.65,1.5,H/bords.z); float sol=max(dot(vec2(-sg)*lat,rive_soleil.xz),0.0);
	vec3 c=mix(rive_v,rive_r,raide)*(0.55+0.9*n2)*(rive_ca+rive_cs*(0.10+0.62*sol))*(0.55+0.45*smoothstep(0.0,3.0,y));
	return mix(ciel,mix(c,ciel_h,1.0-exp(-d*0.010)),dans);
}
void vertex(){
	bords=CUSTOM0;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; gn=normalize(mat3(MODEL_MATRIX)*NORMAL); if(gn.y<0.0) gn=-gn;
	float a=0.03+houle*COLOR.g*(1.0-COLOR.b); float s=-wp.z;
	VERTEX.y+=a*(sin(s*0.9-temps_eau*2.6+wp.x*0.35)+0.6*sin(s*0.47+wp.x*0.8-temps_eau*1.7))*smoothstep(0.0,0.25,COLOR.r);
}
void fragment(){
	float vr=vitesse*2.3; vec2 u=UV;
	vec2 n=(texture(nrm,vec2(u.x*0.13,u.y*0.10-temps_eau*0.055*vitesse)).rg-0.5)+(texture(nrm,vec2(u.x*0.31+0.37,u.y*0.27-temps_eau*0.13*vitesse)).rg-0.5)*0.8;
	float force=mix(0.085,1.0,COLOR.g);
	vec3 wn=normalize(gn+vec3(n.x*force,0.0,n.y*force)); vec3 vd=normalize(CAMERA_POSITION_WORLD-wp);
	float f=1.0-clamp(dot(wn,vd),0.0,1.0); f*=f; float fr=0.03+0.97*f*f*(0.6+0.4*f);
	vec3 r=reflect(-vd,wn); vec3 ciel=mix(ciel_h,ciel_z,smoothstep(0.02,0.65,abs(r.y))); ciel=reflet_rive(r,u,ciel);
	float bord=smoothstep(0.20,0.0,COLOR.r); float e=0.0; vec3 blanc=vec3(0.0); vec3 L=q_amb+q_soleil*0.62*COLOR.a;
	if(COLOR.g+COLOR.b+bord>0.01){
		float m1=texture(bruit,vec2(u.x*0.16,u.y*0.10-temps_eau*0.10*vr)).r; float m2=texture(bruit,vec2(u.x*0.43+0.5,u.y*0.24-temps_eau*0.21*vr)).r;
		float seuil=1.02-0.52*COLOR.g-0.40*bord-0.62*COLOR.b;
		e=smoothstep(seuil-0.05,seuil+0.12,m1*0.55+m2*0.65)*clamp(COLOR.g*2.0+bord*0.8+COLOR.b*2.0,0.0,1.0);
		blanc=mix(vec3(0.80,0.88,0.92),mix(clair*0.75,vec3(0.86,0.93,0.96),smoothstep(0.40,0.74,m1*0.5+m2*0.62)),COLOR.b)*L*mix(0.70+0.52*smoothstep(0.30,0.72,m2),1.0,COLOR.b);
	}
	float caus=1.0-texture(bruit,u*0.17+n*0.10+vec2(0.0,-temps_eau*0.02)).g; caus*=caus; caus*=caus*caus;
	vec3 base=mix(clair,profond,smoothstep(0.15,1.25,COLOR.r))*(0.66+0.34*caus*(1.0-COLOR.r*0.8));
	vec3 c=base*(1.0-fr)*(L*0.72+0.34*jour)+ciel*fr*0.80*q_reflet+q_voile+lueur*(0.25+caus*1.1);
	float sp=max(dot(r,q_dir),0.0); c+=q_soleil*COLOR.a*(pow(sp,420.0)*4.0+pow(sp,36.0)*0.06);
	ALBEDO=mix(c,blanc,e);
	ALPHA=clamp(mix(0.26,1.0,smoothstep(0.04,plein,COLOR.r))+e+fr*0.5+COLOR.b,0.0,1.0)*smoothstep(0.0,0.05,COLOR.r+COLOR.b*0.2);
}
