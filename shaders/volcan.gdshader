shader_type spatial;
// Volcan lointain : UV = (tour, hauteur 0..1), COLOR.r = ravine
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 base : source_color; uniform vec3 crete : source_color; uniform vec3 feu : source_color = vec3(1.0,0.28,0.05);
void fragment(){
	float n=texture(bruit,vec2(UV.x*7.0,UV.y*0.9)).r; float n2=texture(bruit,vec2(UV.x*19.0+n*0.10,UV.y*0.35-TIME*0.003)).r;
	vec3 c=mix(base,crete*(0.65+0.6*n),smoothstep(0.16,0.62,UV.y));
	float r=smoothstep(0.075,0.0,abs(texture(bruit,vec2(UV.x*4.0,0.10+UV.y*0.12)).b-0.5))*smoothstep(0.34,0.70,UV.y+(n2-0.5)*0.35);
	c+=feu*r*(1.6+0.5*sin(TIME*0.6+UV.y*9.0))+feu*smoothstep(0.90,1.0,UV.y)*2.2;
	ALBEDO=c;
}
