shader_type spatial;
render_mode cull_disabled;

uniform vec4 tint : source_color = vec4(1.0);

void vertex() {
	float height = clamp(VERTEX.y / 0.38, 0.0, 1.0);
	vec2 root = MODEL_MATRIX[3].xz;
	float phase = TIME * 1.05 + dot(root, vec2(0.19, 0.11));
	float gust = sin(phase) + 0.22 * sin(phase * 0.57 + 1.3);
	float bend = height * height * gust;
	VERTEX.xz += vec2(0.085, 0.037) * bend;
}

void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = 0.88;
}
