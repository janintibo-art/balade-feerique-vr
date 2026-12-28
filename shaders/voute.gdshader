shader_type spatial;
// Interieur des tunnels (lave, glace, gres) : sombre au milieu, eclaire aux deux bouches. COLOR : r = jour, g = pres de l'eau, b = relief
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 sombre : source_color; uniform vec3 clair : source_color; uniform vec3 veine : source_color; uniform float force = 1.0;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float LUEUR = 0.30; // sans halo de lumiere, la voute a besoin d'etre plus claire
#else
const float LUEUR = 0.20;
#endif
void fragment(){
	vec3 a=texture(bruit,UV*0.045).rgb; vec3 b=texture(bruit,UV*0.17+0.3).rgb;
	vec3 c=mix(sombre,clair,clamp(a.r*0.75+(b.r-0.5)*0.8,0.0,1.0))*(0.45+0.85*COLOR.b)*mix(0.42,1.15,COLOR.r);
	// les bords du dessin en cellules, ondules par le grain : des coulees et des fissures, plus de mailles fermees
	float v=smoothstep(0.13,0.0,texture(bruit,UV*0.045+(b.rb-0.5)*0.07).g)*smoothstep(0.35,0.62,b.r)*smoothstep(0.38,0.58,a.b);
	c+=veine*v*force*(0.75+0.25*sin(TIME*0.9+UV.y*0.3));
	// l'eau renvoie sa lumiere sur la roche, surtout en bas : des reflets qui bougent et une lueur douce, plus faible dans les creux
	float k=pow(1.0-texture(bruit,UV*0.11+(a.rb-0.5)*0.30+(b.rb-0.5)*0.10+vec2(TIME*0.024,TIME*0.017)).g,7.0);
	c+=mix(clair,veine,0.5)*(k*0.45*COLOR.g+LUEUR*a.r)*COLOR.g;
	ALBEDO=c;
}
