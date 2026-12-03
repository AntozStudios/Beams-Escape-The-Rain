shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 top_color : source_color = vec3(0.66, 0.73, 0.88);
uniform vec3 horizon_color : source_color = vec3(0.91, 0.78, 0.78);
uniform vec3 bottom_color : source_color = vec3(0.38, 0.43, 0.55);

float hash21(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 point) {
	vec2 cell = floor(point);
	vec2 local = fract(point);
	local = local * local * (3.0 - 2.0 * local);
	float a = hash21(cell);
	float b = hash21(cell + vec2(1.0, 0.0));
	float c = hash21(cell + vec2(0.0, 1.0));
	float d = hash21(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, local.x), mix(c, d, local.x), local.y);
}

void fragment() {
	vec2 uv = UV;
	float vertical = 1.0 - uv.y;
	float horizon_band = smoothstep(0.0, 0.74, vertical);
	vec3 color = mix(bottom_color, horizon_color, horizon_band);
	float upper_fade = smoothstep(0.50, 1.0, vertical);
	color = mix(color, top_color, upper_fade * 0.94);
	float horizon_glow = exp(-pow((vertical - 0.42) / 0.22, 2.0));
	color = mix(color, horizon_color, horizon_glow * 0.18);
	vec2 cloud_uv = vec2(uv.x * 4.2 + TIME * 0.003, vertical * 4.0);
	float cloud_noise = noise2(cloud_uv) * 0.55 + noise2(cloud_uv * 2.0) * 0.30 + noise2(cloud_uv * 4.0) * 0.15;
	float cloud_band = smoothstep(0.42, 0.67, cloud_noise) * smoothstep(0.16, 0.42, vertical) * (1.0 - smoothstep(0.66, 0.88, vertical));
	ALBEDO = mix(color, mix(horizon_color, vec3(1.0), 0.16), cloud_band * 0.28);
}
