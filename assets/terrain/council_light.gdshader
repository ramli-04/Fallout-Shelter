shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV - 0.5;
	float distance_to_flame = length(abs(p)-vec2(0.397,0.258));
	float flame = exp(-distance_to_flame*13.0) * (0.96 + 0.04*sin(TIME*5.0));
	float shade = smoothstep(0.10,0.66,length(p));
	COLOR = vec4(mix(vec3(0.055,0.018,0.01), vec3(1.0,0.52,0.11),min(1.0,flame*2.4)),shade*0.57 + flame*0.08);
}
