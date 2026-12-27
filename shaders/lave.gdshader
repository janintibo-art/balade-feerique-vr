shader_type spatial;
// Coulee de lave : croute sombre qui se dechire sur un coeur incandescent.
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment(){
	float a=texture(bruit,vec2(UV.x*0.50,UV.y*0.040-TIME*0.045)).r; float b=texture(bruit,vec2(UV.x*1.3+0.4,UV.y*0.11-TIME*0.085)).r;
	float bord=smoothstep(0.0,0.35,UV.x)*smoothstep(1.0,0.65,UV.x); float k=a*0.62+b*0.42+bord*0.22;
	vec3 chaud=mix(vec3(1.0,0.10,0.01),vec3(1.0,0.62,0.16),smoothstep(0.62,0.95,k));
	ALBEDO=mix(vec3(0.035,0.012,0.014),chaud*2.3,smoothstep(0.44,0.66,k)); 
	ALPHA=COLOR.a*smoothstep(0.0,0.10,UV.x+(b-0.5)*0.10)*smoothstep(1.0,0.90,UV.x+(a-0.5)*0.10);
}
