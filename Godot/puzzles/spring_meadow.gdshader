shader_type spatial;
render_mode cull_disabled, unshaded, world_vertex_coords;

uniform vec4 low : source_color = vec4(0.28,0.47,0.12,1.0);
uniform vec4 green : source_color = vec4(0.49,0.69,0.19,1.0);
uniform vec4 gold : source_color = vec4(0.77,0.81,0.25,1.0);
varying float blade_height;
varying float sunlight;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	blade_height = clamp((VERTEX.y-root.y) / (0.45*length(MODEL_MATRIX[1].xyz)),0.0,1.0);
	float phase = dot(root.xz,vec2(1.65,0.94))-TIME*1.45;
	float breeze = sin(phase+0.65*sin(root.z*1.9)) + 0.28*sin(phase*1.8+root.x);
	VERTEX.xz += vec2(0.078,0.041)*(0.65+breeze)*blade_height*blade_height;
	float drift = sin(root.x*1.28+root.z*0.7)+0.48*cos(root.z*2.18-root.x);
	sunlight = smoothstep(-1.25,1.35,drift+0.18*breeze);
}

void fragment() {
	vec3 tips = mix(green.rgb,gold.rgb,sunlight);
	ALBEDO = mix(low.rgb,tips,0.19+0.81*blade_height);
}
