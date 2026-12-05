shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform vec3 top_color : source_color = vec3(0.66, 0.73, 0.88);
uniform vec3 horizon_color : source_color = vec3(0.91, 0.78, 0.78);
uniform vec3 bottom_color : source_color = vec3(0.38, 0.43, 0.55);

uniform bool stars = false;
uniform bool cloud_sea = false;
uniform bool sun_disc = false;
uniform bool moon_disc = false;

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
	if (stars) {
		vec2 grid = vec2(uv.x * VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, uv.y) * 46.0;
		vec2 id = floor(grid);
		vec2 pos = 0.18 + 0.64 * vec2(hash21(id), hash21(id + 19.0));
		float light = (1.0 - smoothstep(0.012, 0.085, length(fract(grid)-pos))) * step(0.82, hash21(id+7.0));
		ALBEDO += vec3(0.76,0.83,0.97) * light * smoothstep(0.15,0.7,vertical);
	}
	if (cloud_sea) {
		float clouds = noise2(vec2(uv.x*6.0+TIME*0.005,vertical*11.0)) + 0.35*noise2(cloud_uv*4.0);
		ALBEDO = mix(ALBEDO, vec3(0.88,0.91,0.94), smoothstep(0.42,0.98,clouds)*0.48);
	}
	if (sun_disc) {
		vec2 offset = uv - vec2(0.75,0.29);
		offset.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		float r = length(offset);
		ALBEDO += vec3(0.68,0.38,0.16)*(0.6*(1.0-smoothstep(0.034,0.036,r))+0.55*exp(-9.0*r));
	}
	if (moon_disc) {
		vec2 offset = uv - vec2(0.25, 0.27);
		offset.x *= VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
		float disc = 1.0 - smoothstep(0.028, 0.031, length(offset));
		float shadow = 1.0 - smoothstep(0.026, 0.029, length(offset - vec2(0.014, -0.006)));
		float crescent = disc * shadow;
		float halo = exp(-length(offset) * 24.0) * 0.12;
		ALBEDO += vec3(0.76, 0.78, 0.91) * crescent + vec3(0.46, 0.52, 0.72) * halo;
	}
}
