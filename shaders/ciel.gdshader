shader_type sky;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 zenith : source_color; uniform vec3 milieu : source_color; uniform vec3 horizon : source_color;
uniform vec3 soleil_c : source_color = vec3(1.0,0.85,0.6);
uniform vec3 nuage_c : source_color = vec3(1.0); uniform vec3 nuage_o : source_color = vec3(0.6);
uniform float etoiles = 0.0; uniform float aurore = 0.0; uniform float lune = 0.0; uniform float nuages = 1.0; uniform float arc = 0.0;
uniform vec3 lune_dir = vec3(-0.35,0.42,-0.84);
float h(vec3 p){ p=fract(p*0.3183099+0.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
void sky(){
	vec3 d=EYEDIR; float y=max(d.y,0.0);
	vec3 c=mix(horizon,milieu,smoothstep(0.0,0.22,y)); c=mix(c,zenith,smoothstep(0.15,0.75,y));
	float sd=max(dot(d,LIGHT0_DIRECTION),0.0);
	c+=soleil_c*(pow(sd,6.0)*0.22+pow(sd,48.0)*0.45)*(1.0-lune*0.7);
	if(!AT_CUBEMAP_PASS){
		c+=soleil_c*smoothstep(0.9988,0.9994,sd)*6.0*(1.0-lune);
		if(etoiles>0.01){
			vec3 g=d*150.0; vec3 i=floor(g); float r=h(i);
			float s=smoothstep(0.38,0.0,length(fract(g)-0.5))*step(0.985,r);
			c+=vec3(0.85,0.92,1.0)*s*etoiles*(0.6+0.4*sin(TIME*2.0+r*900.0))*smoothstep(0.03,0.3,d.y)*1.6;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
			vec3 g2=d*320.0; vec3 i2=floor(g2);
			c+=vec3(1.0,0.9,0.95)*smoothstep(0.45,0.0,length(fract(g2)-0.5))*step(0.99,h(i2+3.0))*etoiles*0.5*smoothstep(0.03,0.3,d.y);
#endif
		}
		vec3 ld=normalize(lune_dir); float m=dot(d,ld);
		if(lune>0.01 && m>0.2){
			vec3 q=(d-ld*m)*9.0;
			float tex=texture(bruit,q.xy*0.35+0.4).r;
			c=mix(c,vec3(1.0,0.96,0.86)*(0.45+0.75*tex)*0.95,smoothstep(0.99640,0.99665,m)*lune);
			c+=vec3(0.75,0.8,1.0)*pow(max(m,0.0),60.0)*0.16*lune;
		}
	}
	if(aurore>0.01 && d.y>0.02 && d.y<0.97){ // les rideaux passent au-dessus de la tete et se dissolvent avant le zenith
		vec2 p=d.xz/(d.y+0.25);
		float w=texture(bruit,vec2(p.x*0.10+TIME*0.004,p.y*0.05)).b;
		float band=smoothstep(0.10,0.0,abs(w-0.5+0.10*sin(p.x*1.4+TIME*0.07)));
		float ray=0.45+0.9*texture(bruit,vec2(p.x*0.55+TIME*0.01,0.3)).r;
		c+=mix(vec3(0.10,0.95,0.62),vec3(0.62,0.25,0.95),smoothstep(0.15,0.75,d.y))*band*ray*aurore*smoothstep(0.03,0.25,d.y)*smoothstep(0.96,0.58,d.y);
	}
	if(nuages>0.01 && d.y>0.01){
		vec2 p=d.xz/(d.y+0.12)*0.055;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		float n=texture(bruit,p*1.25+vec2(TIME*0.0007,0.0)).r;
		float n2=texture(bruit,p*1.25+LIGHT0_DIRECTION.xz*0.012+vec2(TIME*0.0007,0.0)).r;
#else
		float n=texture(bruit,p+vec2(TIME*0.0006,0.0)).r*0.62+texture(bruit,p*2.7+vec2(TIME*0.0012,0.2)).r*0.38;
		float n2=texture(bruit,p+LIGHT0_DIRECTION.xz*0.012+vec2(TIME*0.0006,0.0)).r;
#endif
		float a=smoothstep(0.50,0.72,n)*smoothstep(0.01,0.16,d.y)*nuages;
		vec3 nc=mix(nuage_o,nuage_c,clamp(0.55+(n-n2)*4.0+pow(sd,4.0)*0.5,0.0,1.25));
		c=mix(c,nc,a*0.85);
	}
	if(arc>0.01 && d.y>0.0){ // arc-en-ciel, a 42 degres du point oppose au soleil
		float an=degrees(acos(clamp(dot(d,-LIGHT0_DIRECTION),-1.0,1.0))); float k=(an-40.2)/2.6;
		vec3 a=clamp(vec3(1.5-abs(k-0.92)*3.6,1.4-abs(k-0.52)*3.6,1.5-abs(k-0.12)*3.6),0.0,1.0)*smoothstep(-0.25,0.05,k)*smoothstep(1.25,0.95,k);
		c+=(a*0.55+0.05*smoothstep(0.4,-6.0,k)*step(-15.0,k))*arc*smoothstep(0.0,0.05,d.y);
	}
	COLOR=c;
}
