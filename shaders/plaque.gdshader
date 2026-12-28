shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;
uniform vec2 taille=vec2(1.0,0.5);
uniform vec4 fond : source_color = vec4(0.09,0.09,0.22,0.8);
uniform vec3 lisere_a : source_color = vec3(1.0,0.80,0.48);
uniform vec3 lisere_b : source_color = vec3(1.0,0.55,0.72);
uniform sampler2D image : source_color, filter_linear_mipmap;
uniform float avec_image=0.0;
uniform float survol=0.0;
uniform float opacite=1.0;
void fragment(){
	vec2 p=(UV-0.5)*taille; float r=min(0.055,min(taille.x,taille.y)*0.32);
	vec2 q=abs(p)-(taille*0.5-r); float d=length(max(q,0.0))+min(max(q.x,q.y),0.0)-r;
	float aa=max(fwidth(d),0.0005);
	float dedans=smoothstep(aa,-aa,d);
	float l=0.006+0.004*survol; float bord=smoothstep(aa,-aa,abs(d+l)-l);
	vec4 c=fond; c.rgb+=vec3(0.10,0.08,0.16)*survol;
	if(avec_image>0.5){ vec3 im=texture(image,UV).rgb; float bas=smoothstep(0.52,0.88,UV.y); c=vec4(mix(im*(0.86+0.22*survol),fond.rgb*0.55,bas*0.86),1.0); }
	c.rgb=mix(c.rgb,mix(lisere_a,lisere_b,UV.x)*(0.85+0.5*survol),bord);
	ALBEDO=c.rgb; ALPHA=dedans*max(c.a,bord)*opacite;
}
