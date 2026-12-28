shader_type spatial;
// Version Quest : lumiere cuite + soleil par sommet ; deux ou trois lectures de texture au sol, trois ou quatre sur les parois.
render_mode unshaded, shadows_disabled;
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 herbe_a : source_color; uniform vec3 herbe_b : source_color; uniform vec3 roche_a : source_color; uniform vec3 roche_b : source_color; uniform vec3 sable : source_color;
uniform vec3 lueur : source_color = vec3(0.0); uniform float lueur_part = 0.0; uniform float strates = 0.0;
uniform vec3 q_dir = vec3(0.0,1.0,0.0); uniform vec3 q_soleil = vec3(1.0); uniform vec3 q_amb = vec3(0.5); uniform vec3 q_voile = vec3(0.0);
varying vec3 wp; varying vec4 l; varying vec3 halo; varying vec2 pl;
void vertex(){
	halo=CUSTOM0.rgb;
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 n=normalize(mat3(MODEL_MATRIX)*NORMAL); float ao=mix(0.35,1.0,COLOR.a);
	float vu=INSTANCE_CUSTOM.r>0.5?mix(INSTANCE_CUSTOM.g,INSTANCE_CUSTOM.b,clamp(VERTEX.y,0.0,1.0)):1.0; // part du soleil que la gorge laisse aux colonnes et aux rochers
	l=vec4((q_amb*ao+q_soleil*max(dot(n,q_dir),0.0)*vu*mix(1.0,ao,0.75))*mix(0.55,1.0,COLOR.a),n.y);
	// pl : x = abscisse du grand dessin le long de la paroi, y = part de la face tournee vers l'amont ou l'aval.
	// x+z ne bougeait plus sur une paroi en biais et la pierre filait en trainees ; rochers et colonnes, poses un a un, le gardent
	pl=vec2(wp.z+(INSTANCE_CUSTOM.r>0.5?1.0:0.35)*wp.x,n.z*n.z/(n.x*n.x+n.z*n.z+0.001));
}
void fragment(){
	vec3 t2=texture(bruit,wp.xz*0.31).rgb; vec2 h=vec2(pl.x,wp.y)*vec2(0.050,0.085);
	// le grain fin suit le plan qui fait face ; une seconde lecture seulement la ou la paroi tourne
	vec3 s1=texture(bruit,h).rgb, s2=t2;
	if(l.a<0.72){
		vec3 g=texture(bruit,wp.zy*vec2(0.21,0.34)).rgb; float tr=smoothstep(0.38,0.70,pl.y); if(tr>0.0) g=mix(g,texture(bruit,wp.xy*vec2(0.21,0.34)).rgb,tr);
		s2=mix(g,t2,smoothstep(0.48,0.72,l.a));
	}
	float strat=0.5+0.5*sin(wp.y*1.1+s1.b*9.0);
	vec3 roche=mix(roche_a,roche_b,clamp(s1.r*0.75+strat*0.3+(s2.r-0.5)*0.9,0.0,1.0));
	if(strates>0.0){
		float yy=wp.y+(s1.b-0.5)*2.6; vec2 bb=texture(bruit,vec2(yy*0.021,0.31)).rr;
		vec3 bande=mix(mix(roche_a*1.05,roche_b*vec3(0.98,0.86,0.80),smoothstep(0.34,0.52,bb.x)),vec3(0.95,0.80,0.62)*roche_b.r,smoothstep(0.58,0.68,bb.x));
		roche=mix(roche,bande*0.93*(0.78+0.44*s2.r),strates*(1.0-0.75*smoothstep(0.45,0.8,l.a)));
	}
	// le bruit rompt le bord des cellules : sinon, de pres, la roche montre un filet regulier
	roche*=mix(0.88,1.05,smoothstep(-0.04,0.30,s2.g+(s2.r-0.5)*0.70))*mix(0.78,1.06,smoothstep(0.0,0.30,s1.g+(s2.r-0.5)*0.25));
	vec3 herbe=mix(herbe_a,herbe_b,clamp((t2.r-0.5)*1.1+COLOR.b*0.8,0.0,1.0))*(0.72+0.5*t2.r);
	float veg=COLOR.r*smoothstep(0.50,0.76,l.a+(t2.r-0.5)*0.35);
	vec3 col=mix(roche,herbe,veg);
	col=mix(col,sable*(0.75+0.4*t2.r),COLOR.g*(1.0-veg*0.4)*smoothstep(0.35,0.7,l.a));
	float lit=smoothstep(0.86,1.0,COLOR.g);
	col*=mix(vec3(1.0),vec3(0.50,0.66,0.62),lit*smoothstep(0.35,0.7,l.a)); lit*=smoothstep(0.72,0.88,l.a);
	if(lit>0.0){ // galets : ils foncent ou eclaircissent le sable mouille ; hors de l'eau, par taches seulement
		vec3 ga=texture(bruit,wp.xz*0.95+(t2.rb-0.5)*0.07).rgb;
		float gros=smoothstep(0.13,0.24,t2.g+(ga.r-0.5)*0.16)*smoothstep(0.35,0.50,(s1.b+t2.b)*0.5);
		vec3 galet=mix(mix(0.76,1.12,smoothstep(0.0,0.34,ga.g)),mix(0.78,1.32,smoothstep(0.10,0.50,t2.g)),gros)*mix(vec3(0.92,0.98,1.02),vec3(1.12,1.02,0.94),ga.r);
		col*=mix(vec3(1.0),galet,lit*mix(0.65*smoothstep(0.32,0.58,t2.r),1.0,smoothstep(0.97,1.0,COLOR.g)));
	}
	// la lave craquelle la roche en plaques ; la glace et le cristal y courent en filets, jamais en mailles fermees ni sur le sable
	float ve=0.0;
	if(lueur_part>0.95) ve=smoothstep(0.10,0.0,s1.g)*smoothstep(0.50,0.66,texture(bruit,vec2((wp.x+wp.z)*0.011,wp.y*0.021)).r);
	else if(lueur.b>0.0) ve=1.3*(lueur_part>0.0?smoothstep(0.045,0.0,abs(s1.r-0.5+(s2.r-0.5)*0.12)):smoothstep(0.12,0.0,s1.g))*smoothstep(0.35,0.60,s2.r)*mix(1.0,smoothstep(0.42,0.60,s1.b),lueur_part)*(1.0-COLOR.g*smoothstep(0.35,0.7,l.a));
	ALBEDO=col*(l.rgb+halo)+q_voile+lueur*ve*(1.0-veg)*0.6;
}
