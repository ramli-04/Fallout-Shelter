extends ColorRect

func _ready() -> void:
	material = material.duplicate()

func apply_ground(mask: Image) -> void:
	var terrain := material as ShaderMaterial
	terrain.set_shader_parameter("map_size", size)
	terrain.set_shader_parameter("patches", ImageTexture.create_from_image(mask))
