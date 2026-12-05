shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 point;
void vertex(){ point = VERTEX; }
void fragment(){
	float fall = 1.0-abs(normalize(cross(dFdx(point),dFdy(point))).y);
	float x = floor(UV.x*36.0);
	float y = floor((UV.y-TIME*1.25)*20.0);
	float vein = 0.5+0.5*sin(x*1.31+sin(y*0.19+x*0.42));
	float foam = exp(-11.0*min(length(point.yz-vec2(1.16,-3.46)),length(point.yz-vec2(-0.39,-2.3))));
	vec3 blue = mix(vec3(0.09,0.24,0.36),vec3(0.19,0.41,0.52),vein);
	ALBEDO = mix(blue,vec3(0.88,0.95,1.0),min(1.0,foam+fall*(0.28+0.69*vein)));
	ALPHA = 0.96*smoothstep(-3.4,-1.9,point.y);
}
