shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Papillons et oiseaux : tout le vol est calcule ici. INSTANCE_CUSTOM.rgb = couleur, .a = phase
uniform float rayon=1.6; uniform float vitesse=0.9; uniform float battement=11.0; uniform float amplitude=1.0; uniform float lueur=0.0; uniform float bosse=0.5;
varying vec3 t;
void vertex(){
	t=INSTANCE_CUSTOM.rgb; float ph=INSTANCE_CUSTOM.a*6.2832; float T=TIME;
	float plane=0.55+0.45*smoothstep(-0.3,0.4,sin(T*0.7+ph*3.0));
	float a=(sin(T*battement+ph*7.0)*0.75+0.25)*amplitude*plane;
	float s=sign(VERTEX.x); float x=abs(VERTEX.x);
	vec3 v=vec3(s*x*cos(a),VERTEX.y+x*sin(a),VERTEX.z);
	float an=T*vitesse/rayon+ph; float r=rayon*(0.75+0.35*sin(an*2.3+ph));
	vec3 c=vec3(cos(an)*r,sin(T*1.3+ph*2.0)*bosse,sin(an)*r);
	vec3 av=normalize(vec3(-sin(an),0.0,cos(an))); vec3 dr=normalize(cross(av,vec3(0.0,1.0,0.0)));
	VERTEX=c+dr*v.x+vec3(0.0,1.0,0.0)*v.y-av*v.z;
	NORMAL=normalize(vec3(0.0,1.0,0.0)-dr*s*sin(a)*0.6);
}
void fragment(){ vec3 c=t*COLOR.rgb; ALBEDO=c; BACKLIGHT=c*0.5; EMISSION=c*lueur; ROUGHNESS=0.8; if(!FRONT_FACING) NORMAL=-NORMAL; }
