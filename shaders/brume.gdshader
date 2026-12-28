shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
// Brume au pied d'une chute : un nuage large et dechire, qui se fond dans l'eau et s'efface devant les yeux.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap;
uniform vec3 teinte : source_color = vec3(0.90, 0.96, 1.0);
uniform float force = 0.4;
uniform float eau = 0.0;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
uniform sampler2D prof : hint_depth_texture, repeat_disable, filter_nearest;
#endif
varying float proche;
varying float haut;
varying vec2 ou;

void vertex() {
	proche = smoothstep(3.0, 9.0, -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z);
	haut = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - eau;
	ou = UV * 0.24 + vec2(float(INSTANCE_ID) * 0.371, float(INSTANCE_ID) * 0.173);
	if (proche <= 0.0) POSITION = vec4(2.0, 2.0, 2.0, 1.0); // rien a dessiner dans les yeux
	else POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	vec3 n = texture(bruit, ou).rgb;
	float a = 1.0 - smoothstep(0.0, 1.0, d + (0.52 - n.r * 0.6 - n.b * 0.4) * 1.9); // le bruit dechire le contour
	a *= smoothstep(1.0, 0.65, d) * smoothstep(-0.1, 1.3, haut);
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(prof, SCREEN_UV, 0.0).r, 1.0);
	a *= smoothstep(0.0, 1.0, VERTEX.z - v.z / v.w); // fondu contre la roche et la coque, au lieu d'une coupure droite
#endif
	ALBEDO = teinte * COLOR.rgb;
	ALPHA = a * force * COLOR.a * proche;
}
