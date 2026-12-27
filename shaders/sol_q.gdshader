shader_type spatial;
// Version Quest : lumiere cuite + soleil par sommet, trois lectures de texture.
render_mode unshaded, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 herbe_a : source_color; uniform vec3 herbe_b : source_color; uniform vec3 roche_a : source_color; uniform vec3 roche_b : source_color; uniform vec3 sable : source_color;
uniform vec3 lueur : source_color = vec3(0.0);
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5); uniform vec3 q_voile = vec3(0.0);
varying vec3 wp; varying vec4 l;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL); float ao=mix(0.35,1.0,COLOR.a);
	l=vec4((q_amb*ao+q_soleil*max(dot(n,q_dir),0.0)*mix(1.0,ao,0.75))*mix(0.55,1.0,COLOR.a),n.y);
}
void fragment(){
	vec3 t2=texture(bruit,wp.xz*0.31).rgb; vec2 h=vec2(wp.x+wp.z,wp.y);
	vec3 s1=texture(bruit,h*vec2(0.050,0.085)).rgb; vec3 s2=texture(bruit,h*vec2(0.21,0.34)).rgb;
	float strat=0.5+0.5*sin(wp.y*1.1+s1.b*9.0);
	vec3 roche=mix(roche_a,roche_b,clamp(s1.r*0.75+strat*0.3+(s2.r-0.5)*0.9,0.0,1.0));
	roche*=mix(0.88,1.05,smoothstep(0.0,0.25,s2.g))*mix(0.78,1.06,smoothstep(0.0,0.30,s1.g+(s2.r-0.5)*0.25));
	vec3 herbe=mix(herbe_a,herbe_b,clamp((t2.r-0.5)*1.1+COLOR.b*0.8,0.0,1.0))*(0.72+0.5*t2.r);
	float veg=COLOR.r*smoothstep(0.50,0.76,l.a+(t2.r-0.5)*0.35);
	vec3 col=mix(roche,herbe,veg);
	col=mix(col,sable*(0.75+0.4*t2.r),COLOR.g*(1.0-veg*0.4)*smoothstep(0.35,0.7,l.a));
	col*=mix(vec3(1.0),vec3(0.50,0.66,0.62),smoothstep(0.86,1.0,COLOR.g));
	ALBEDO=col*l.rgb+q_voile+lueur*smoothstep(0.10,0.0,s1.g)*(1.0-veg)*0.6;
}
