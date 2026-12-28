shader_type spatial;
// COLOR : r = herbe, g = sable/humide, b = teinte, a = lumiere cuite
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 herbe_a : source_color = vec3(0.20,0.42,0.12);
uniform vec3 herbe_b : source_color = vec3(0.50,0.62,0.18);
uniform vec3 roche_a : source_color = vec3(0.30,0.28,0.30);
uniform vec3 roche_b : source_color = vec3(0.58,0.52,0.48);
uniform vec3 sable : source_color = vec3(0.72,0.62,0.46);
uniform vec3 lueur : source_color = vec3(0.0);
uniform float lueur_part = 0.0; // 0 = veines partout, 1 = seulement par plaques
uniform float strates = 0.0;    // bandes de couleur du gres
varying vec3 wp; varying vec3 wn; varying vec3 halo;
void vertex(){ halo=CUSTOM0.rgb; wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize(mat3(MODEL_MATRIX)*NORMAL); }
void fragment(){
	vec3 t=texture(bruit,wp.xz*0.045).rgb;
	vec3 t2=texture(bruit,wp.xz*0.31).rgb;
	vec3 an=abs(wn);
	// roche : projection sur les deux plans verticaux
	float kx=smoothstep(0.35,0.65,an.x/(an.x+an.z+0.001));
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 s1=mix(texture(bruit,wp.xy*vec2(0.055,0.085)).rgb,texture(bruit,wp.zy*vec2(0.055,0.085)).rgb,kx);
	vec3 s2=texture(bruit,vec2((wp.x+wp.z)*0.17,wp.y*0.34)).rgb;
#else
	vec3 s1=mix(texture(bruit,wp.xy*vec2(0.055,0.085)).rgb,texture(bruit,wp.zy*vec2(0.055,0.085)).rgb,kx);
	vec3 s2=mix(texture(bruit,wp.xy*vec2(0.23,0.34)).rgb,texture(bruit,wp.zy*vec2(0.23,0.34)).rgb,kx);
	vec3 s3=mix(texture(bruit,wp.xy*vec2(0.83,1.10)).rgb,texture(bruit,wp.zy*vec2(0.83,1.10)).rgb,kx);
	float ky=smoothstep(0.42,0.78,an.y); vec3 t3=texture(bruit,wp.xz*0.90).rgb;
	s1=mix(s1,t,ky); s2=mix(s2,t2,ky); s3=mix(s3,t3,ky);
	s2.r=s2.r*0.68+s3.r*0.32;
#endif
	float strat=0.5+0.5*sin(wp.y*1.1+s1.b*9.0);
	vec3 roche=mix(roche_a,roche_b,clamp(s1.r*0.75+strat*0.3+(s2.r-0.5)*0.9,0.0,1.0));
	if(strates>0.0){
		float yy=wp.y+(s1.b-0.5)*2.6; float b1=texture(bruit,vec2(yy*0.021,0.31)).r, b2=texture(bruit,vec2(yy*0.083,0.77)).r;
		vec3 bande=mix(mix(roche_a*1.05,roche_b*vec3(0.98,0.86,0.80),smoothstep(0.34,0.52,b1)),vec3(0.95,0.80,0.62)*roche_b.r,smoothstep(0.58,0.68,b1));
		roche=mix(roche,bande*(0.72+0.42*b2)*(0.78+0.44*s2.r),strates*(1.0-0.75*smoothstep(0.45,0.8,an.y)));
	}
	roche*=mix(0.90,1.04,smoothstep(0.0,0.25,s2.g))*mix(0.80,1.05,smoothstep(0.0,0.30,s1.g+(s2.r-0.5)*0.25));
	vec3 herbe=mix(herbe_a,herbe_b,clamp(t.b*0.9+(t2.r-0.5)*1.1+COLOR.b*0.35-0.1,0.0,1.0));
	herbe*=0.72+0.5*t2.r;
	float pente=smoothstep(0.50,0.76,wn.y+(t2.r-0.5)*0.35);
	float veg=COLOR.r*pente;
	vec3 col=mix(roche,herbe,veg);
	vec3 sb=sable*(0.75+0.4*t2.r);
	col=mix(col,sb,COLOR.g*(1.0-veg*0.4)*smoothstep(0.35,0.7,wn.y));
	// lit de la riviere et rive mouillee : plus sombre, plus frais
	float lit=smoothstep(0.86,1.0,COLOR.g);
	col*=mix(vec3(1.0),vec3(0.50,0.66,0.62),lit*smoothstep(0.35,0.7,wn.y)); lit*=smoothstep(0.60,0.85,wn.y);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	lit*=0.5; // ce rendu durcit les contrastes
#endif
	if(lit>0.0){ // galets dans du gravier, aux teintes de pierre et de sable du pays ; ils s'espacent sur la berge
		vec3 ga=texture(bruit,wp.xz*0.95+(t2.rb-0.5)*0.07).rgb, gb=texture(bruit,wp.xz*0.36+(t2.br-0.5)*0.10+0.4).rgb;
		float gros=smoothstep(0.13,0.24,gb.g+(ga.r-0.5)*0.10)*smoothstep(0.35,0.50,(t.b+t2.b)*0.5);
		vec3 galet=mix(mix(roche_a,sable,0.30),mix(roche_b,sable,0.5),clamp(mix(ga.r*0.9+gb.r*0.5-0.25,gb.b*1.5+ga.r*0.4-0.55,gros),0.0,1.0));
		galet*=mix(mix(0.42,0.86,smoothstep(0.02,0.30,ga.g)),mix(0.60,1.05,smoothstep(0.13,0.50,gb.g)),gros);
		col=mix(col,galet,lit*mix(0.60,1.0,smoothstep(0.95,1.0,COLOR.g))*smoothstep(0.62,0.97,COLOR.g+(t2.r-0.5)*0.9));
	}
	ALBEDO=col*mix(0.55,1.0,COLOR.a);
	AO=mix(0.35,1.0,COLOR.a); AO_LIGHT_AFFECT=0.75;
	ROUGHNESS=mix(0.93,0.55,COLOR.g*0.6);
	SPECULAR=0.25;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	// relief fin. Le grain de la pierre est relu un peu plus loin, sur le plan qui lui fait face : les derivees d'ecran,
	// par blocs de 2x2 points, le dessinaient en marches qui fourmillaient a chaque mouvement de tete
	float doux=max(veg,COLOR.g*smoothstep(0.35,0.7,wn.y));
	float ht=mix(s1.r*0.20-0.03*smoothstep(0.25,0.0,s1.g),t2.r*0.05+t3.r*0.012,doux);
	// chaque plan au poids qu'il a dans la couleur : un choix tranche laissait une couture droite la ou la paroi tourne
	vec3 wx=dFdx(wp)*2.0, wy=dFdy(wp)*2.0, pl=vec3(ky,(1.0-ky)*(1.0-kx),(1.0-ky)*kx)*0.10*(1.0-doux); float hx=0.0, hy=0.0;
	for(int i=0;i<3;i++) if(pl[i]>0.001){
		vec2 ec=i==0?vec2(0.31):vec2(0.23,0.34), u=(i==0?wp.xz:i==1?wp.xy:wp.zy)*ec, ux=(i==0?wx.xz:i==1?wx.xy:wx.zy)*ec, uy=(i==0?wy.xz:i==1?wy.xy:wy.zy)*ec;
		float h0=textureGrad(bruit,u,ux,uy).r; hx+=(textureGrad(bruit,u+ux,ux,uy).r-h0)*pl[i]; hy+=(textureGrad(bruit,u+uy,ux,uy).r-h0)*pl[i];
	}
	vec3 dpx=dFdx(VERTEX), dpy=dFdy(VERTEX); vec3 r1=cross(dpy,NORMAL), r2=cross(NORMAL,dpx); float det=dot(dpx,r1);
	vec3 gr=sign(det)*((dFdx(ht)+hx)*r1+(dFdy(ht)+hy)*r2);
	NORMAL=normalize(abs(det)*NORMAL-gr*smoothstep(70.0,12.0,length(VERTEX)));
#endif
	// la lave craquelle la roche en plaques ; la glace et le cristal y courent en filets, jamais en mailles fermees ni sur le sable
	float ve=0.0;
	if(lueur_part>0.95) ve=smoothstep(0.10,0.0,s1.g)*smoothstep(0.50,0.66,texture(bruit,vec2((wp.x+wp.z)*0.011,wp.y*0.021)).r);
	else if(lueur.b>0.0) ve=1.7*smoothstep(0.12,0.0,texture(bruit,(kx>0.5?wp.zy:wp.xy)*vec2(0.055,0.085)+(s2.rb-0.5)*0.06).g)*smoothstep(0.35,0.60,s2.r)*mix(1.0,smoothstep(0.42,0.60,s1.b),lueur_part)*(1.0-COLOR.g*smoothstep(0.35,0.7,wn.y));
	EMISSION=lueur*ve*(1.0-veg)*0.6+col*halo;
}
