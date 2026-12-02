shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color;
uniform float wind_amount = 0.018;

void vertex() {
	float height = clamp((VERTEX.y + 0.25) / 7.3,0.0,1.0);
	float phase = TIME*0.72 + MODEL_MATRIX[3].x*0.7 + MODEL_MATRIX[3].z*0.43;
	float breeze = sin(phase + VERTEX.x*0.7 + VERTEX.z*0.35);
	VERTEX.xz += vec2(breeze, breeze*0.52)*wind_amount*height*height;
}

void fragment() {
	vec4 texel = texture(albedo_texture,UV) * COLOR;
	ALBEDO = texel.rgb;
	ALPHA = texel.a;
	ROUGHNESS = 0.88;
}
