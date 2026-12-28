shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// Or, argent, bronze : un metal peint, avec son propre studio de lumiere, qui garde sa couleur dans la glace comme dans les canyons
uniform vec4 metal : source_color = vec4(1.0,0.80,0.28,1.0);
varying vec3 n; varying vec3 vu; varying vec2 ou;
void vertex(){ n=NORMAL; ou=VERTEX.xy; vu=VERTEX-(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz; }
void fragment(){
	vec3 r=reflect(normalize(vu),normalize(n));   // ce que le metal renvoie : un sol sombre, un ciel clair, une lampe en haut a gauche
	float l=smoothstep(-0.70,0.65,r.y-0.35*r.x)*COLOR.r;
	float lampe=smoothstep(0.80,0.99,dot(r,vec3(-0.45,0.62,0.643)));
	float passe=smoothstep(0.030,0.0,abs(ou.x+ou.y*0.5-0.9*fract(TIME*0.25)+0.25));   // un eclat traverse la medaille toutes les quatre secondes
	vec3 c=mix(pow(metal.rgb,vec3(1.6))*0.30,metal.rgb*1.05,l);   // dans l'ombre un metal se colore, il ne grise pas
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	c*=mix(0.45,0.80,l); // l'image du PC eclaircit et ravive
#endif
	ALBEDO=c+mix(metal.rgb,vec3(1.0),0.55)*(lampe*0.45+passe*0.40)*COLOR.r;
}
