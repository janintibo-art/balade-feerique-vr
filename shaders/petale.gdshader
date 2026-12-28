shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Lotus : ouverture 0 (bouton) .. 1 (fleur lumineuse). COLOR.r = distance au coeur, COLOR.g = rangee
uniform vec3 teinte : source_color = vec3(1.0,0.6,0.8);
uniform float ouverture = 0.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float LUEUR = 0.78; // pas de halo de lumiere ici : la fleur eclaire un peu plus
#else
const float LUEUR = 0.62;
#endif
varying vec3 c; varying float k;
void vertex(){
	k=COLOR.r; float a=mix(0.12+0.10*COLOR.g,0.55+0.95*COLOR.g,ouverture);
	vec2 d=UV2; float l=UV.y*(1.0+0.18*COLOR.g);
	float th=a*(0.55+0.45*UV.y*1.2);
	vec3 dir=vec3(d.x,0.0,d.y); vec3 cote=vec3(-d.y,0.0,d.x);
	vec3 p=dir*(0.035+sin(th)*l*0.34)+vec3(0.0,1.0,0.0)*(0.02+cos(th)*l*0.34)+cote*UV.x*(1.0-0.55*(1.0-ouverture)*UV.y);
	VERTEX=p; NORMAL=normalize(vec3(0.0,1.0,0.0)*sin(th)-dir*cos(th)*0.6+vec3(0.0,0.3,0.0));
}
void fragment(){
	vec3 col=mix(vec3(1.0,0.93,0.72),teinte,smoothstep(0.05,0.75,k)); col=mix(col,vec3(1.0),smoothstep(0.85,1.0,k)*0.35);
	// ouverte, elle luit de sa propre couleur : petales vifs, coeur clair. Trop de lumiere la rendait toute blanche
	col*=mix(vec3(1.0),col,0.85*ouverture*k);
	ALBEDO=col*mix(1.0,0.55,ouverture); EMISSION=col*(0.08+ouverture*(LUEUR+0.34*(1.0-k)*(1.0-k))); if(!FRONT_FACING) NORMAL=-NORMAL;
}
