extends CharacterBody2D
## A parked survivor vehicle. The physics body remains solid while parked.
var driving := false
var speed := 0.0
var tile_size: float
var map_size: Vector2
var body_shape := RectangleShape2D.new()

func setup(texture: Texture2D, region: Array, spawn: Dictionary, unit: float, extent: Vector2) -> void:
	tile_size = unit
	map_size = extent
	position = spawn.position * unit
	rotation = 0 if spawn.north else PI
	motion_mode = MOTION_MODE_FLOATING
	z_index = 2
	body_shape.size = Vector2(1.7, 3.4) * unit
	var collider := CollisionShape2D.new()
	collider.shape = body_shape
	add_child(collider)
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(region[0], region[1], region[2], region[3])
	sprite.region_filter_clip_enabled = true
	sprite.scale = Vector2.ONE * minf(body_shape.size.x / region[2], body_shape.size.y / region[3])
	sprite.modulate = Color(1.25, 1.6, 1.5)
	add_child(sprite)

func park() -> void:
	driving = false
	speed = 0
	velocity = Vector2.ZERO

func _physics_process(delta: float) -> void:
	if not driving:
		return
	var throttle := int(Input.is_key_pressed(KEY_W)) - int(Input.is_key_pressed(KEY_S))
	var steer := int(Input.is_key_pressed(KEY_D)) - int(Input.is_key_pressed(KEY_A))
	var braking := Input.is_key_pressed(KEY_SPACE)
	var target := 0.0 if braking else throttle * (10.0 if throttle > 0 else 5.0)
	speed = move_toward(speed, target, delta * (22.0 if braking else 7.0))
	drive(speed, steer, delta)

func drive(rate: float, steer: float, delta: float) -> void:
	var angle := rotation + steer * clampf(rate / 3.0, -1.0, 1.0) * 2.2 * delta
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = body_shape
	query.transform = Transform2D(angle, position)
	query.exclude = [get_rid()]
	if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		rotation = angle
	velocity = Vector2.UP.rotated(rotation) * rate * tile_size
	if move_and_collide(velocity * delta):
		speed = 0.0
	var margin := Vector2.ONE * body_shape.size.length() * 0.5
	position = position.clamp(margin, map_size - margin)
