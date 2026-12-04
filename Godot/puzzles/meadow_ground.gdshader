shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D meadow_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 tint_ratio = vec3(1.0);
uniform vec2 uv_repeat = vec2(1.0);

void fragment() {
	vec3 texel = texture(meadow_texture, UV * uv_repeat).rgb;
	// Shift only green-dominant grass. Flower accents keep their painted colors.
	float grass_mask = smoothstep(0.025, 0.12, texel.g - max(texel.r, texel.b));
	ALBEDO = mix(texel, min(texel * tint_ratio, vec3(1.0)), grass_mask);
	ROUGHNESS = 1.0;
}
