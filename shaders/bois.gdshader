shader_type spatial;
render_mode cull_disabled;
// Bois verni : UV.x le long du fil (metres), UV.y en travers ; la couleur vient des sommets.
uniform sampler2D bruit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float rugosite = 0.42;
uniform float contraste = 1.0; // plus doux sur Quest, dont le rendu durcit les veines

void fragment() {
	float veine = texture(bruit, vec2(UV.x * 0.20, UV.y * 2.3)).r;
	float fibre = texture(bruit, vec2(UV.x * 0.75 + 0.31, UV.y * 11.0)).r;
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	c *= mix(1.0, mix(0.66, 1.20, smoothstep(0.28, 0.72, veine)) * mix(0.84, 1.12, fibre), contraste);
	c.b *= mix(0.86, 1.0, smoothstep(0.3, 0.7, veine)); // les veines sombres tirent vers le roux
	ALBEDO = c;
	ROUGHNESS = clamp(rugosite + (0.5 - fibre) * 0.22, 0.05, 1.0);
	SPECULAR = 0.45;
}
