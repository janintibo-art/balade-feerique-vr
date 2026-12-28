shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Goutte : un disque doux. Brume : un nuage au contour dechire par le bruit. L'un et l'autre s'effacent juste devant les yeux.
uniform vec3 teinte : source_color = vec3(0.90, 0.96, 1.0);
uniform float flou = 0.45;
uniform float force = 0.92;
uniform vec2 pres = vec2(0.25, 0.8);
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform float dechire = 0.0;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
#endif
varying float proche;
varying vec2 ou;

void vertex() {
	proche = smoothstep(pres.x, pres.y, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	ou = UV * 0.26 + vec2(float(INSTANCE_ID) * 0.371, float(INSTANCE_ID) * 0.173);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float a = 1.0 - smoothstep(1.0 - flou, 1.0, d);
	if (dechire > 0.5) {
		vec3 n = texture(bruit, ou).rgb;
		a = smoothstep(0.10, 1.05, n.r * 1.4 + n.b * 0.6 - d * 0.9) * smoothstep(1.0, 0.40, d);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
		vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(prof, SCREEN_UV, 0.0).r, 1.0);
		a *= smoothstep(0.0, 0.5, VERTEX.z - v.z / v.w); // fondu contre la roche et la coque, au lieu d'une coupure droite
#endif
	}
	ALBEDO = teinte * COLOR.rgb;
	ALPHA = a * force * COLOR.a * proche;
}
