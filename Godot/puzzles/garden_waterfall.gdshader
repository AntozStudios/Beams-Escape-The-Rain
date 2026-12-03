shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform sampler2D albedo_texture : source_color;

void fragment() {
	vec2 uv = UV;
	float flow_line = UV.y * 32.0 - TIME * 6.0 + sin(UV.x * 13.0 + TIME * 1.2) * 1.6;
	float threads = pow(max(0.0, sin(flow_line) * 0.5 + 0.5), 7.0);
	float broken_flow = 0.56 + 0.44 * sin(UV.x * 10.0 + TIME * 1.3 + sin(UV.y * 7.0));
	float edge = smoothstep(0.0, 0.12, UV.x) * (1.0 - smoothstep(0.88, 1.0, UV.x));
	float splash = smoothstep(0.72, 1.0, UV.y) * (0.5 + 0.5 * sin(UV.x * 42.0 + TIME * 2.4));
	uv.y -= TIME * 0.8;
	uv.x += sin(UV.y * 11.0 + TIME * 2.2) * 0.035;
	vec3 water = texture(albedo_texture, uv).rgb;
	ALBEDO = mix(water, vec3(0.84, 0.99, 0.96), 0.12 + threads * broken_flow * 0.38 + splash * 0.24);
	ALPHA = edge * (0.52 + threads * 0.22 + splash * 0.18);
	ROUGHNESS = 0.16;
	SPECULAR = 0.7;
}
