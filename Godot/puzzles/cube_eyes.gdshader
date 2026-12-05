shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec2 openness = vec2(1.0);
uniform float eye_width = 1.0;
uniform bool happy = false;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float height = p.x < 0.0 ? openness.x : openness.y;
	p.x = abs(p.x) - 0.115;
	float distance_to_eye;
	if (happy) {
		// Upper semicircle with rounded stroke ends.
		vec2 nearest = normalize(vec2(p.x, min(p.y, -0.0001))) * 0.05;
		distance_to_eye = length(p - nearest) - 0.014;
	} else {
		vec2 radius = vec2(0.044 * eye_width, 0.094 * height);
		distance_to_eye = (length(p / radius) - 1.0) * min(radius.x, radius.y);
	}
	float aa = max(fwidth(distance_to_eye), 0.0001);
	ALPHA = 1.0 - smoothstep(-aa, aa, distance_to_eye);
	ALBEDO = vec3(0.035, 0.025, 0.023);
}
