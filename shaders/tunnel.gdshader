shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Sphere autour de la tete : fondu et tunnel de confort
uniform float fondu : hint_range(0.0,1.0) = 0.0;
uniform float tunnel : hint_range(0.0,1.0) = 0.0;
uniform vec3 couleur : source_color = vec3(0.02,0.02,0.05);
varying vec3 d;
void vertex(){ d=normalize(VERTEX); }
void fragment(){
	float a=acos(clamp(-normalize(d).z,-1.0,1.0));
	float lim=mix(1.25,0.80,min(tunnel/0.7,1.0));   // un casque montre environ 0,85 rad de chaque cote
	float t=smoothstep(lim-0.22,lim+0.12,a)*step(0.001,tunnel);
	ALBEDO=couleur; ALPHA=clamp(max(fondu,t),0.0,1.0);
}
