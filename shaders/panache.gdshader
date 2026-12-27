shader_type spatial;
// Fumee du volcan, eclairee par le feu a sa base.
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 fumee : source_color = vec3(0.20,0.11,0.17); uniform vec3 feu : source_color = vec3(1.0,0.36,0.12);
void fragment(){
	float h=1.0-UV.y; float x=UV.x-0.5-0.16*h*h; float l=0.055+0.30*pow(h,0.85);
	float n=texture(bruit,vec2(UV.x*0.55-h*0.10,UV.y*0.75+TIME*0.010)).r*0.6+texture(bruit,vec2(UV.x*1.4,UV.y*1.7+TIME*0.022)).r*0.4;
	float a=smoothstep(l,l*0.35,abs(x)+(0.5-n)*l*1.3)*smoothstep(1.0,0.55,h)*smoothstep(0.0,0.03,h);
	ALBEDO=mix(fumee*(0.55+0.9*n),feu*1.7,exp(-h*7.0)*0.9+0.10*smoothstep(0.55,0.8,n)); ALPHA=a*0.92;
}
