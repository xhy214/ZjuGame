shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, filter_linear;
void fragment() {
	vec2 pixel = UV * vec2(textureSize(art, 0));
	if (distance(pixel, vec2(155.0, 131.0)) > 89.5) discard;
	ALBEDO = texture(art, UV).rgb;
}
