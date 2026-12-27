shader_type spatial;
// Arc-en-ciel dans la brume des chutes : s'efface quand on s'en approche. UV.x = tour 0..1, UV.y = rouge (1) vers violet (0)
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
uniform float force = 0.42;
varying float d;
void vertex(){ d=distance((MODEL_MATRIX*vec4(0.0,0.0,0.0,1.0)).xyz,CAMERA_POSITION_WORLD); }
void fragment(){
	float k=UV.y; vec3 c=clamp(vec3(1.5-abs(k-0.86)*3.6,1.4-abs(k-0.52)*3.6,1.5-abs(k-0.16)*3.6),0.0,1.0);
	c*=smoothstep(0.0,0.14,k)*smoothstep(1.0,0.90,k)*smoothstep(0.0,0.16,UV.x)*smoothstep(1.0,0.84,UV.x);
	ALBEDO=c*c; ALPHA=force*smoothstep(7.0,22.0,d)*smoothstep(130.0,70.0,d);
}
