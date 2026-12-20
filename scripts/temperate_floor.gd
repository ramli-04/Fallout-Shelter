extends ColorRect
## Press R to redistribute grass across the terrain.
@export var map_seed: int = 0


func _ready() -> void:
	material = material.duplicate()
	resized.connect(_update_size)
	_update_size()
	_generate(map_seed if map_seed != 0 else randi())

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		_generate(randi())

func _update_size() -> void:
	(material as ShaderMaterial).set_shader_parameter("map_size", size)

func _generate(seed_value: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.018
	noise.fractal_octaves = 3
	var resolution := Vector2i(size / 4.0)
	var mask := noise.get_image(resolution.x, resolution.y, false, false, false)
	(material as ShaderMaterial).set_shader_parameter("patches", ImageTexture.create_from_image(mask))
