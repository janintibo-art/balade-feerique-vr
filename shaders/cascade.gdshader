shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.75,0.92,1.0);
uniform float lueur = 0.05;
void fragment(){
	float a=texture(bruit,vec2(UV.x*0.9,UV.y*0.055-TIME*0.36)).r;
	float b=texture(bruit,vec2(UV.x*2.1+0.3,UV.y*0.12-TIME*0.62)).r;
	float k=a*0.6+b*0.6;
	float bord=smoothstep(0.0,0.22,UV.x)*smoothstep(1.0,0.78,UV.x);
	ALBEDO=mix(teinte*0.42,vec3(0.9),smoothstep(0.48,0.85,k));
	EMISSION=teinte*lueur;
	ALPHA=clamp(smoothstep(0.24,0.62,k)*bord*1.25,0.0,0.95)*COLOR.a;
	ROUGHNESS=0.6;
}
