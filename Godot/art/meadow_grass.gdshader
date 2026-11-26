shader_type spatial;
render_mode cull_disabled, unshaded, world_vertex_coords;
uniform vec4 root_color : source_color = vec4(0.14,0.40,0.20,1.0);
uniform vec4 tip_color : source_color = vec4(0.64,0.84,0.36,1.0);
varying float height;
varying float patch_tint;
varying float blade_speckle;

float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.0-2.0*f);
	return mix(mix(hash(cell),hash(cell+vec2(1.0,0.0)),f.x),
		mix(hash(cell+vec2(0.0,1.0)),hash(cell+vec2(1.0,1.0)),f.x),f.y);
}

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	height = clamp((VERTEX.y-root.y)*2.5,0.0,1.0);
	patch_tint = value_noise(root.xz*vec2(0.42,0.31));
	blade_speckle = value_noise(VERTEX.xz*13.0+root.xz*0.17);
	float gust = sin(dot(root.xz,vec2(0.72,0.32))-TIME*1.1);
	VERTEX.xz += vec2(0.11,0.04)*height*height*(0.45+gust);
}
void fragment() {
	float clump_tone = smoothstep(0.16,0.88,patch_tint);
	vec3 dark_root = mix(root_color.rgb*vec3(0.88,0.98,0.82),root_color.rgb*vec3(1.25,1.20,0.92),clump_tone);
	vec3 light_tip = mix(tip_color.rgb*vec3(0.88,0.98,0.78),tip_color.rgb*vec3(1.08,1.02,0.84),clump_tone);
	vec3 blade = mix(dark_root,light_tip,smoothstep(0.05,0.98,height));
	float fleck = smoothstep(0.72,0.94,blade_speckle)*smoothstep(0.50,0.88,height);
	vec3 sun_glint = mix(blade,vec3(0.88,0.95,0.53),0.62);
	ALBEDO = mix(blade,sun_glint,fleck);
}
