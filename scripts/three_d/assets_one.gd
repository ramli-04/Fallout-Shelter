extends RefCounted
## Source coordinates for the supplied projected material sprites.
const SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 origin;
uniform vec2 east;
uniform vec2 south;
uniform float metres;
varying vec2 ground;
void vertex() { ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec2 uv = .07 + .86 * abs(fract(ground / metres) * 2.0 - 1.0);
	vec2 point = origin + east * uv.x + south * uv.y;
	ALBEDO = textureGrad(sheet, point, dFdx(point), dFdy(point)).rgb;
	ROUGHNESS = 1.0;
}
"""
static var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/world/assets_one.json"))
static var surfaces: Dictionary = {}

static func vector(value: Array) -> Vector2:
	return Vector2(value[0], value[1])

static func surface(name: String) -> ShaderMaterial:
	if surfaces.has(name):
		return surfaces[name]
	var record: Dictionary = catalog.surfaces[name]
	var texture := load(record.path) as Texture2D
	var material := ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SHADER
	material.set_shader_parameter("sheet", texture)
	for key in ["origin", "east", "south"]:
		material.set_shader_parameter(key, vector(record[key]) / Vector2(texture.get_size()))
	material.set_shader_parameter("metres", float(record.metres))
	surfaces[name] = material
	return material

static var road_atlas: ImageTexture

static func roads() -> ImageTexture:
	if road_atlas != null:
		return road_atlas
	const SLOT := Vector2i(320, 192)
	var atlas := Image.create_empty(SLOT.x * 5, SLOT.y * 4, false, Image.FORMAT_RGBA8)
	var paths: Array = catalog.road_tiles
	for index in range(paths.size()):
		var texture := load(paths[index]) as Texture2D
		var tile := texture.get_image()
		tile.convert(Image.FORMAT_RGBA8)
		tile.resize(292, 156, Image.INTERPOLATE_LANCZOS)
		var destination := Vector2i(index % 5 * SLOT.x + 14, (index / 5) * SLOT.y + 18)
		atlas.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), destination)
	atlas.generate_mipmaps()
	road_atlas = ImageTexture.create_from_image(atlas)
	return road_atlas
