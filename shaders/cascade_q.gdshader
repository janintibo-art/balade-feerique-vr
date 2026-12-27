shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap; uniform vec3 teinte : source_color = vec3(0.75,0.92,1.0); uniform float lueur = 0.05;
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5);
void fragment(){
	float k=texture(bruit,vec2(UV.x*0.9,UV.y*0.055-TIME*0.36)).r*0.6+texture(bruit,vec2(UV.x*2.1+0.3,UV.y*0.12-TIME*0.62)).r*0.6;
	ALBEDO=mix(teinte*0.42,vec3(0.9),smoothstep(0.48,0.85,k))*(q_amb+q_soleil*0.34)+teinte*lueur;
	ALPHA=clamp(smoothstep(0.24,0.62,k)*smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x)*1.25,0.0,0.95)*COLOR.a;
}
