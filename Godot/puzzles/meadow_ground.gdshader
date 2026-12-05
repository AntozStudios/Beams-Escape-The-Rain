shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D meadow_texture : source_color, repeat_enable, filter_linear_mipmap;
uniform vec2 uv_repeat = vec2(1.0);
uniform vec4 grass_color : source_color = vec4(0.49, 0.69, 0.19, 1.0);

uniform bool continuous = false;
varying vec2 ground_uv;

void vertex() {
	ground_uv = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz / 2.4;
}

void fragment() {
	vec3 texel = texture(meadow_texture, continuous ? ground_uv : UV * uv_repeat).rgb;
	// Retint only grass-colored texels; keep soil flecks and painted accents intact.
	float grass_mask = smoothstep(-0.01, 0.075, texel.g - max(texel.r, texel.b));
	float texture_light = dot(texel, vec3(0.299, 0.587, 0.114));
	vec3 texture_shade = grass_color.rgb * mix(0.72, 1.22, texture_light);
	ALBEDO = mix(texel, texture_shade, grass_mask);
	ROUGHNESS = 1.0;
}
