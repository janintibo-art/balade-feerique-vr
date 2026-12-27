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
global uniform float temps_eau;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	float a=0.03+0.34*COLOR.g*(1.0-COLOR.b);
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
