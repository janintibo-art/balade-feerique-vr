shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
// COLOR : r = profondeur 0..1, g = remous 0..1, b = chute 0..1 ; UV = (travers m, aval m)
uniform sampler2D nrm : repeat_enable, filter_linear_mipmap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 clair : source_color = vec3(0.25,0.75,0.70);
uniform vec3 profond : source_color = vec3(0.02,0.22,0.30);
uniform vec3 lueur : source_color = vec3(0.0);
uniform vec3 ciel_h : source_color = vec3(0.9,0.7,0.6);
uniform vec3 ciel_z : source_color = vec3(0.3,0.5,0.8);
uniform float vitesse = 1.0;
uniform float jour = 1.0;
uniform float houle = 0.34;
global uniform float temps_eau;
varying vec3 wp;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D ecran : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D fond_ecran : hint_depth_texture, repeat_disable, filter_nearest;
uniform float miroir = 1.0;
#endif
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
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float a=0.03+houle*COLOR.g*(1.0-COLOR.b);
	float s=-wp.z;
	float y=a*(sin(s*0.9-temps_eau*2.6+wp.x*0.35)+0.6*sin(s*0.47+wp.x*0.8-temps_eau*1.7))*smoothstep(0.0,0.25,COLOR.r);
	VERTEX.y+=y;
}
void fragment(){
	// deux vitesses constantes (jamais une vitesse qui varie dans l'espace : la texture se dechirerait avec le temps)
	float v=vitesse, vr=vitesse*2.3;
	vec2 u=UV;
	vec2 f1=vec2(u.x*0.13,u.y*0.10-temps_eau*0.055*v);
	vec2 f2=vec2(u.x*0.31+0.37,u.y*0.27-temps_eau*0.13*v);
	vec2 n=(texture(nrm,f1).rg-0.5)*1.0+(texture(nrm,f2).rg-0.5)*0.8;
	if(COLOR.g>0.02) n=mix(n,(texture(nrm,vec2(u.x*0.22,u.y*0.19-temps_eau*0.13*vr)).rg-0.5)*1.7,min(COLOR.g*1.4,1.0));
	float force=mix(0.085,1.0,COLOR.g);
	vec3 wn=normalize(vec3(n.x*force,1.0,n.y*force));
	vec3 gn=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.0)).xyz);
	if(gn.y<0.0) gn=-gn;
	wn=normalize(gn+vec3(wn.x,0.0,wn.z));
	NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.0)).xyz);
	vec3 vd=normalize(CAMERA_POSITION_WORLD-wp);
	float fr=0.03+0.97*pow(1.0-clamp(dot(wn,vd),0.0,1.0),4.6);
	vec3 r=reflect(-vd,wn);
	vec3 ciel=mix(ciel_h,ciel_z,smoothstep(0.02,0.65,abs(r.y)));
	ciel=reflet_rive(r,u,ciel);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// vrais reflets : on suit le rayon reflechi dans l'image deja dessinee (arbres, falaises, arches, aurore, lune)
	if(miroir>0.5 && fr>0.045){
		vec3 rv=normalize((VIEW_MATRIX*vec4(r,0.0)).xyz); float t=0.35, pas=0.35; vec2 uv=vec2(0.0); float ok=0.0;
		t*=0.7+0.6*fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(0.06711056,0.00583715))));
		for(int i=0;i<20;i++){
			vec3 q=VERTEX+rv*t; vec4 c=PROJECTION_MATRIX*vec4(q,1.0); uv=c.xy/c.w*0.5+0.5;
			if(q.z>-0.05 || uv.x<0.0 || uv.x>1.0 || uv.y<0.0 || uv.y>1.0) break;
			float zb=textureLod(fond_ecran,uv,0.0).r; vec4 v=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,zb,1.0); float dz=v.z/v.w-q.z;
			if(zb>0.0 && dz>0.0 && dz<pas*1.6+0.4){
				float a=t-pas, z2=t; // affinage
				for(int k=0;k<4;k++){
					float m=(a+z2)*0.5; q=VERTEX+rv*m; c=PROJECTION_MATRIX*vec4(q,1.0); vec2 w2=c.xy/c.w*0.5+0.5;
					zb=textureLod(fond_ecran,w2,0.0).r; v=INV_PROJECTION_MATRIX*vec4(w2*2.0-1.0,zb,1.0);
					if(v.z/v.w-q.z>0.0){ z2=m; uv=w2; } else a=m;
				}
				ok=1.0; break;
			}
			pas*=1.32; t+=pas;
		}
		if(ok<0.5){ // rien touche : le ciel ou le lointain, dans la direction du rayon
			vec4 c=PROJECTION_MATRIX*vec4(VERTEX+rv*2000.0,1.0); uv=c.xy/c.w*0.5+0.5;
			if(rv.z<-0.02 && uv.x>0.0 && uv.x<1.0 && uv.y>0.0 && uv.y<1.0){ float zb=textureLod(fond_ecran,uv,0.0).r; vec4 v=INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,max(zb,1e-7),1.0); ok=smoothstep(60.0,140.0,-v.z/v.w); }
		}
		vec2 b2=smoothstep(vec2(0.0),vec2(0.10),uv)*smoothstep(vec2(0.0),vec2(0.10),1.0-uv);
		ciel=mix(ciel,min(textureLod(ecran,uv,1.0+COLOR.g*3.0).rgb,vec3(3.0)),ok*b2.x*b2.y);
	}
#endif
	vec3 fond=mix(clair,profond,smoothstep(0.15,1.25,COLOR.r));
	float m1=texture(bruit,vec2(u.x*0.16,u.y*0.10-temps_eau*0.10*vr)).r;
	float m2=texture(bruit,vec2(u.x*0.43+0.5,u.y*0.24-temps_eau*0.21*vr)).r;
	float ecume=m1*0.55+m2*0.65;
	float bord=smoothstep(0.20,0.0,COLOR.r);
	float seuil=1.02-0.52*COLOR.g-0.40*bord-0.62*COLOR.b;
	float e=smoothstep(seuil-0.05,seuil+0.12,ecume)*clamp(COLOR.g*2.0+bord*0.8+COLOR.b*2.0,0.0,1.0);
	float caus=pow(1.0-texture(bruit,u*0.17+n*0.10+vec2(0.0,-temps_eau*0.02)).g,6.0);
	vec3 base=fond*(0.62+0.45*caus*(1.0-COLOR.r*0.8));
	vec3 blanc=mix(vec3(0.80,0.88,0.92),mix(clair*0.75,vec3(0.86,0.93,0.96),smoothstep(0.40,0.74,m1*0.5+m2*0.62)),COLOR.b);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO=mix(base*(1.0-fr),blanc,e);
#else
	ALBEDO=mix(base*(1.0-fr)*0.62,blanc,e);
#endif
	EMISSION=(ciel*fr*0.80)*(1.0-e)+lueur*(0.25+caus*1.4)*(1.0-e)+lueur*e*0.5;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	EMISSION+=base*0.42*jour*(1.0-e);
#else
	EMISSION+=base*0.30*jour*(1.0-fr)*(1.0-e);
#endif
	ROUGHNESS=mix(0.09,0.7,e); SPECULAR=0.6; METALLIC=0.0;
	ALPHA=clamp(mix(0.26,0.95,smoothstep(0.04,0.60,COLOR.r))+e+fr*0.5+COLOR.b,0.0,1.0)*smoothstep(0.0,0.05,COLOR.r+COLOR.b*0.2);
}
