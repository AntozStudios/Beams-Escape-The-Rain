shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void fragment() {
	vec2 corner = abs(UV - 0.5) - vec2(0.39);
	float edge = abs(length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - 0.056);
	float aa = max(fwidth(edge), 0.002);
	float core = 1.0 - smoothstep(0.012, 0.012 + aa, edge);
	float halo = exp(-edge * edge / 0.0007);
	ALBEDO = vec3(1.0);
	ALPHA = max(core, 0.55 * halo);
}
