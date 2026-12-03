shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_texture : source_color;

void fragment() {
	vec2 uv = UV;
	uv.x += sin(UV.y * 10.0 + TIME * 1.4) * 0.012;
	uv.y += TIME * 0.012;
	vec3 water = texture(albedo_texture, uv).rgb;
	float shimmer = 0.5 + 0.5 * sin(UV.x * 17.0 + UV.y * 5.0 - TIME * 2.0);
	ALBEDO = mix(water, vec3(0.78, 0.97, 0.90), shimmer * 0.075);
	ROUGHNESS = 0.24;
	SPECULAR = 0.52;
}
