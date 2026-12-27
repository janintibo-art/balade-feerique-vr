shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 base : source_color; uniform vec3 crete : source_color; uniform vec3 neige : source_color; uniform float neiges=0.5;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
void fragment(){
	float n=texture(bruit,UV*vec2(26.0,2.2)).r;
	float e=UV.y+(n-0.5)*0.5;
	vec3 c=mix(base,crete,smoothstep(0.05,0.75,UV.y));
	c=mix(c,neige,smoothstep(0.62,0.78,e)*neiges*(0.5+n));
	ALBEDO=c;
}
