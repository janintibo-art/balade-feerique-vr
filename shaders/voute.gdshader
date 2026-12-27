shader_type spatial;
// Interieur des tunnels (lave, glace, gres) : sombre au milieu, eclaire aux deux bouches. COLOR : r = jour, g = pres de l'eau, b = relief
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 sombre : source_color; uniform vec3 clair : source_color; uniform vec3 veine : source_color; uniform float force = 1.0;
void fragment(){
	vec3 a=texture(bruit,UV*0.045).rgb; vec3 b=texture(bruit,UV*0.17+0.3).rgb;
	vec3 c=mix(sombre,clair,clamp(a.r*0.75+(b.r-0.5)*0.8,0.0,1.0))*(0.45+0.85*COLOR.b)*mix(0.42,1.15,COLOR.r);
	float v=smoothstep(0.055,0.0,abs(a.g-0.42))*smoothstep(0.25,0.6,b.g+a.b*0.4);
	c+=veine*v*force*(0.75+0.25*sin(TIME*0.9+UV.y*0.3));
	float k=pow(1.0-texture(bruit,UV*0.13+vec2(TIME*0.030,TIME*0.022)).g,5.0);
	c+=mix(clair,veine,0.5)*k*0.55*COLOR.g;
	ALBEDO=c;
}
