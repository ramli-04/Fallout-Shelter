shader_type canvas_item;
render_mode unshaded;

uniform sampler2D soil : source_color, filter_linear;
uniform sampler2D moss : source_color, filter_linear;
uniform sampler2D patches : filter_linear;
uniform vec2 map_size = vec2(1280.0, 900.0);

vec2 mirrored_uv(vec2 point) {
	return 1.0 - abs(mod(point, 2.0) - 1.0);
}

void fragment() {
	vec2 ground = UV * map_size;
	float density = texture(patches, UV).r;
	float soil_detail = texture(soil, mirrored_uv(ground / 310.0)).r - 0.5;
	float grass_detail = texture(moss, mirrored_uv(ground / 270.0)).g - 0.5;
	float grass_cover = smoothstep(0.45, 0.71, density + grass_detail * 0.25);
	vec3 earth = vec3(0.319, 0.191, 0.104) + soil_detail * 0.31;
	vec3 grass = vec3(0.272, 0.225, 0.089) + grass_detail * 0.25;
	grass += (density - 0.5) * 0.06;
	COLOR = vec4(mix(earth, grass, grass_cover), 1.0);
}
