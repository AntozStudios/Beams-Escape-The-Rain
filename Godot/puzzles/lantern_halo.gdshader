shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float radius = length(UV - vec2(0.5)) * 2.0;
	float falloff = max(0.0, 1.0 - radius);
	ALBEDO = vec3(1.0, 0.53, 0.13);
	ALPHA = 0.65 * falloff * falloff;
}
