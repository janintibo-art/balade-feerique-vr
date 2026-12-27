shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, depth_draw_never;
// Sillage en V : UV.x = travers -1..1, UV.y = 0 proue .. 1 loin derriere
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float force = 0.0;
global uniform float temps_eau;
void fragment(){
	float x=abs(UV.x*2.0-1.0); float y=UV.y;
	float n=texture(bruit,vec2(UV.x*1.3,y*1.6-temps_eau*0.28)).r;
	float v=smoothstep(0.10+0.06*y,0.0,abs(x-(0.12+0.80*y)))*(1.0-y)*smoothstep(0.0,0.12,y);
	float c=smoothstep(0.30,0.0,x)*smoothstep(0.46,0.62,y)*(1.0-y)*1.5;
	ALBEDO=vec3(0.92,0.97,1.0);
	ALPHA=clamp((v+c)*smoothstep(0.42,0.66,n+force*0.05)*force*0.75,0.0,0.7);
	ROUGHNESS=0.8;
}
