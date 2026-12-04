shader_type spatial;
render_mode cull_disabled;
varying vec3 local_pos;
void vertex() { local_pos = VERTEX; }
void fragment() {
	float angle = atan(local_pos.z, local_pos.x);
	float band = sin(local_pos.y*18.0 + 0.9*sin(angle*3.0+local_pos.y));
	float scar = smoothstep(0.82,0.98,band)*smoothstep(0.3,0.75,sin(angle*2.0+local_pos.y*4.1));
	ALBEDO = mix(vec3(0.77,0.74,0.65),vec3(0.14,0.14,0.13),scar);
	EMISSION = ALBEDO*0.16;
	ROUGHNESS = 0.95;
}
