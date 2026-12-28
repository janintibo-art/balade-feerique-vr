shader_type spatial;
// Version Quest : reflet du ciel et eclat du soleil calcules a la main, ecume seulement la ou il y en a.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
// COLOR : r = profondeur, g = remous, b = chute, a = lumiere cuite
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap; uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 clair : source_color; uniform vec3 profond : source_color; uniform vec3 lueur : source_color = vec3(0.0); uniform vec3 ciel_h : source_color; uniform vec3 ciel_z : source_color;
uniform float vitesse = 1.0; uniform float jour = 1.0; uniform float plein = 0.42; uniform float houle = 0.34;
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5); uniform vec3 q_voile = vec3(0.0); uniform float q_reflet = 1.0;
uniform vec3 q_ecume = vec3(1.0);   // l'ecume et les chutes restent blanches : elle defait la teinte que REGLAGES_QUEST donne a l'eau
global uniform float temps_eau;
varying vec3 wp; varying vec3 gn; varying float crete;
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
// la vague est aussi calculee par Riviere.vague, que suivent les bateaux : changer l'une, c'est changer l'autre (tools/essai_eau.gd les compare)
void vertex(){
	bords=CUSTOM0;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; gn=normalize(mat3(MODEL_MATRIX)*NORMAL); if(gn.y<0.0) gn=-gn;
	float a=0.03+houle*COLOR.g*(1.0-COLOR.b); float s=-wp.z;
	float o=sin(s*0.9-temps_eau*2.6+wp.x*0.35)+0.6*sin(s*0.47+wp.x*0.8-temps_eau*1.7); crete=o*0.3125+0.5;
	// pres des rives, un creux s'arrete 10 cm au-dessus du lit : plus bas, le fond percait la vague
	VERTEX.y+=max(a*o*smoothstep(0.0,0.25,COLOR.r),-max(COLOR.r*2.2-0.10,0.0))+0.15*sin(wp.x*1.9+2.0*sin(wp.x*0.7))*COLOR.b*(1.0-COLOR.g);
}
void fragment(){
	float vr=vitesse*2.3; vec2 u=UV;
	vec2 n=(texture(nrm,vec2(u.x*0.13,u.y*0.10-temps_eau*0.055*vitesse)).rg-0.5)+(texture(nrm,vec2(u.x*0.31+0.37,u.y*0.27-temps_eau*0.13*vitesse)).rg-0.5)*0.8;
	float force=mix(0.085,1.0,COLOR.g);
	vec3 wn=normalize(gn+vec3(n.x*force,0.0,n.y*force)); vec3 vd=normalize(CAMERA_POSITION_WORLD-wp);
	float f=1.0-clamp(dot(wn,vd),0.0,1.0); f*=f; float fr=0.03+0.97*f*f*(0.6+0.4*f);
	vec3 r=reflect(-vd,wn); vec3 ciel=mix(ciel_h,ciel_z,smoothstep(0.02,0.65,abs(r.y))); ciel=reflet_rive(r,u,ciel);
	float bord=smoothstep(0.20,0.0,COLOR.r); float e=0.0; float flanc=1.0; vec3 blanc=vec3(0.0); vec3 L=q_amb+q_soleil*0.62*COLOR.a;
	if(COLOR.g+COLOR.b+bord>0.01){
		vec3 m1=texture(bruit,vec2(u.x*0.16,u.y*0.10-temps_eau*0.10*vr)).rgb; vec3 m2=texture(bruit,vec2(u.x*0.43+0.5,u.y*0.24-temps_eau*0.21*vr)).rgb;
		float ecume=m1.r*0.55+m2.r*0.65+COLOR.g*(1.0-COLOR.b)*(0.11*smoothstep(0.36,0.04,m2.g)+0.22*smoothstep(0.34,0.03,m1.g)-0.06);
		float bas=clamp(COLOR.g*1.8-0.68,0.0,1.0); float seuil=1.02-COLOR.g*mix(0.17+0.48*crete,0.52,COLOR.b)-0.40*bord-0.62*COLOR.b+0.62*COLOR.b*(1.0-COLOR.b)*(1.0-bas);  flanc=mix(1.0,smoothstep(0.02,0.20,COLOR.r+(m2.r-0.55)*0.55),COLOR.b); float dru=smoothstep(seuil+0.02,seuil+0.42,ecume);
		e=smoothstep(seuil-0.05,seuil+mix(0.12,0.24,COLOR.g*(1.0-COLOR.b)),ecume)*clamp(COLOR.g*2.0+bord*0.8+COLOR.b*2.0,0.0,1.0);
		blanc=mix(mix(mix(clair,vec3(0.62,0.76,0.82),0.70),vec3(0.86,0.92,0.95),dru),mix(clair*(0.42+0.55*m2.b),vec3(0.86,0.93,0.96)*(0.78+0.30*m1.b),smoothstep(0.60-0.28*bas,0.98-0.32*bas,m1.r*0.5+m2.r*0.62+(m2.g-0.4)*0.16)),COLOR.b)*mix(vec3(dot(L*q_ecume,vec3(0.30,0.59,0.11))),L*q_ecume,0.55)*mix(0.78+0.40*smoothstep(0.30,0.72,m2.r),1.0,COLOR.b);
	}
	float caus=1.0-texture(bruit,u*0.17+n*0.10+vec2(0.0,-temps_eau*0.02)).g; caus*=caus; caus*=caus*caus;
	vec3 base=mix(clair,profond,smoothstep(0.15,1.25,COLOR.r))*(0.66+0.34*caus*(1.0-COLOR.r*0.8));
	vec3 c=base*(1.0-fr)*(L*0.72+0.34*jour)+ciel*fr*0.80*q_reflet+q_voile+lueur*(0.36+caus*0.55);
	// l'astre a sa vraie taille dans l'eau ; le halo remplace le flou lumineux du PC
	float sp=max(dot(r,q_dir),0.0), ec=pow(sp,1600.0)*3.0+pow(sp,220.0)*0.35; c+=q_soleil*COLOR.a*(ec+pow(sp,30.0)*0.10);
	c=mix(c,blanc,e); float op=clamp(mix(0.26,1.0,smoothstep(0.04,plein,COLOR.r))+e+fr*0.5+COLOR.b,0.0,1.0);
	if(plein>0.5 && COLOR.r<0.68){ // canyoning : on marche dans l'eau, elle est claire ; le fond s'y teinte selon l'epaisseur traversee
		op=clamp(mix(0.12,1.0,smoothstep(0.06,0.68,COLOR.r))+e+fr*0.5+COLOR.b+ec*COLOR.a,0.0,1.0); float reste=1.0-op;
		vec3 T=pow(max(clair/max(clair.r,max(clair.g,clair.b)),0.001),vec3(min(0.10+COLOR.r*1.8/max(vd.y,0.25),3.6))); float tm=sqrt(min(T.r,min(T.g,T.b))*reste);
		// le melange se fait dans l'espace de l'ecran : les racines carrees imitent sa courbe
		vec3 fd=L*0.16; c=max(sqrt((fd*T*(0.95+0.45*caus)+lueur*(0.42+0.50*caus))*reste+c*op)-sqrt(fd)*tm,0.0)/(1.001-tm); c*=c; op=1.0-tm;
	}
	ALBEDO=c;
	ALPHA=op*smoothstep(0.0,0.05,COLOR.r+COLOR.b*0.2)*flanc;
}
