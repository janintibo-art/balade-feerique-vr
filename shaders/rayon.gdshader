shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 couleur : source_color; uniform float force=0.16;
void fragment(){
	float b=pow(sin(UV.x*PI),2.0)*smoothstep(0.0,0.25,UV.y)*smoothstep(1.0,0.45,UV.y);
	float d=length(VERTEX);
	ALBEDO=couleur; ALPHA=b*force*(0.75+0.25*sin(TIME*0.5+NODE_POSITION_WORLD.x))*smoothstep(3.0,14.0,d);
}
