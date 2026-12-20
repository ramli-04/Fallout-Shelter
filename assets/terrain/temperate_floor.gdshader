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
	float grass_cover = smoothstep(0.43, 0.55, density);
	float soil_detail = texture(soil, mirrored_uv(ground / 310.0)).r - 0.5;
	float grass_detail = texture(moss, mirrored_uv(ground / 270.0)).g - 0.5;
	vec3 earth = vec3(0.45, 0.39, 0.28) + soil_detail * 0.12;
	vec3 grass = vec3(0.34, 0.46, 0.24) + grass_detail * 0.12;
	grass += (density - 0.5) * 0.16;
	COLOR = vec4(mix(earth, grass, grass_cover), 1.0);
}
