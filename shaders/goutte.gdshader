shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Goutte ou brume : un disque doux, efface juste devant les yeux.
uniform vec3 teinte : source_color = vec3(0.90, 0.96, 1.0);
uniform float flou = 0.45;
uniform float force = 0.92;
uniform vec2 pres = vec2(0.25, 0.8);
varying float proche;

void vertex() {
	proche = smoothstep(pres.x, pres.y, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
}

void fragment() {
	float a = 1.0 - smoothstep(1.0 - flou, 1.0, length(UV * 2.0 - 1.0));
	ALBEDO = teinte * COLOR.rgb;
	ALPHA = a * force * COLOR.a * proche;
}
