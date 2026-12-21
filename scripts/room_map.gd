extends Node2D

const BRICK := preload("res://assets/terrain/decoded/Wall_Atlas_Bricks.png")
const PLANK := preload("res://assets/terrain/decoded/Wall_Atlas_Planks.png")
const WOOD := preload("res://assets/terrain/decoded/WoodFloor.png")
const TILE := preload("res://assets/terrain/decoded/GenericFloorTile.png")
const STREETS := preload("res://assets/terrain/map_layers/streets.png")
const SHADOWS := preload("res://assets/terrain/map_layers/shadows.png")
const OBJECTS := preload("res://assets/terrain/objects/placeables.png")
var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/objects/regions.json"))
const DOOR := preload("res://assets/terrain/map_layers/door.png")
const Grid = preload("res://scripts/generation/settlement_grid.gd")
const PAVERS := preload("res://assets/terrain/decoded/TileStone.png")
const EARTH := preload("res://assets/terrain/decoded/RoughHewnRock.png")
const Car = preload("res://scripts/survivor_car.gd")
const GUNS := {
	"AssaultRifle": preload("res://assets/terrain/objects/AssaultRifle.png"),
	"Shotgun": preload("res://assets/terrain/objects/Shotgun.png"),
	"BoltActionRifle": preload("res://assets/terrain/objects/BoltActionRifle.png"),
	"HeavySMG": preload("res://assets/terrain/objects/HeavySMG.png"),
	"Revolver": preload("res://assets/terrain/objects/Revolver.png"),
	"Autopistol": preload("res://assets/terrain/objects/Autopistol.png")
}
var cars: Array[Car] = []
var active_car: Car
var car_index := -1
const TILE_SIZE := 24
const MAP_SIZE := Vector2.ONE * Grid.SIZE * TILE_SIZE
const SHADOW_SAMPLE := Rect2(600, 600, 4, 4)
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
@export var map_seed := 0
@onready var camera: Camera2D = $Camera2D
var grid: Grid
var obstacles: StaticBody2D
var object_layers := {}
const Outbreak = preload("res://scripts/outbreak.gd")
var outbreak: Outbreak

func _ready() -> void:
	modulate = Color("#d4af89")
	$TemperateFloor.size = MAP_SIZE
	var initial := map_seed if map_seed != 0 else randi()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed=") and arg.substr(7).is_valid_int():
			initial = arg.substr(7).to_int()
			break
	generate(initial)
	camera.position = (Vector2(Grid.CENTER) + Vector2(0.5,1.5)) * TILE_SIZE
	camera.zoom = Vector2.ONE * minf(get_viewport_rect().size.x / 91.0,get_viewport_rect().size.y / 76.0) / TILE_SIZE
	get_viewport().size_changed.connect(_clamp_camera)
	_clamp_camera()

func generate(value: int) -> void:
	if outbreak: outbreak.free()
	active_car = null
	car_index = -1
	for car in cars:
		car.free()
	cars.clear()
	grid = Grid.new(value)
	for spawn in grid.cars:
		var car := Car.new()
		car.setup(OBJECTS, regions[spawn.key], spawn, TILE_SIZE, MAP_SIZE)
		add_child(car)
		cars.append(car)
	outbreak = Outbreak.new()
	add_child(outbreak)
	outbreak.setup(grid,cars[0],TILE_SIZE)
	if "--horde" in OS.get_cmdline_user_args(): outbreak.start()
	$TemperateFloor.apply_ground(grid.ground_mask)
	_rebuild_collision()
	for chunk in grid.chunks:
		if not object_layers.has(chunk):
			var layer := Node2D.new()
			add_child(layer)
			layer.draw.connect(_draw_objects.bind(layer, chunk))
			object_layers[chunk] = layer
	for layer in object_layers.values():
		layer.queue_redraw()
	queue_redraw()
	get_window().set_deferred("title", "BEFORE ZERO  |  Seed %d   |   H start horde" % value)
	print("Seed %d, settlement %s, %d buildings, %d objects" % [value,grid.settlement,grid.buildings.size(),grid.objects.size()])

func world_to_tile(point: Vector2) -> Vector2i:
	return Vector2i((point / TILE_SIZE).floor())

func _rebuild_collision() -> void:
	# Combine contiguous blocked cells into runs on one physics body.
	if obstacles:
		obstacles.free()
	obstacles = StaticBody2D.new()
	add_child(obstacles)
	var shapes := {}
	for y in Grid.SIZE:
		var x := 0
		while x < Grid.SIZE:
			if grid.can_walk(Vector2i(x,y)):
				x += 1
				continue
			var start := x
			while x < Grid.SIZE and not grid.can_walk(Vector2i(x,y)):
				x += 1
			var width := x - start
			if not shapes.has(width):
				var rectangle := RectangleShape2D.new()
				rectangle.size = Vector2(width, 1) * TILE_SIZE
				shapes[width] = rectangle
			var id := obstacles.create_shape_owner(obstacles)
			var center := Vector2(start + width * 0.5, y + 0.5) * TILE_SIZE
			obstacles.shape_owner_set_transform(id, Transform2D(0, center))
			obstacles.shape_owner_add_shape(id, shapes[width])

func _draw() -> void:
	if grid == null:
		return
	for p in grid.paved:
		var tile := Rect2(Vector2(p) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
		var kind := grid.tile_at(p)
		var source := Rect2(Vector2(p.x % 16, p.y % 16) * 64, Vector2.ONE * 64)
		match kind:
			Grid.Tile.ROAD:
				var lane := p.y - Grid.HIGHWAY_Y + 2
				var sample := Rect2((p.x % 16) * 48, 418 * 3 + lane * 48, 48, 48)
				if grid.tile_at(Vector2i(p.x, Grid.HIGHWAY_Y - 3)) == Grid.Tile.PARKING or grid.tile_at(Vector2i(p.x, Grid.HIGHWAY_Y + 3)) == Grid.Tile.PARKING:
					sample.position.x = 596 * 3
				draw_texture_rect_region(STREETS, tile, sample)
			Grid.Tile.TRAIL:
				draw_texture_rect_region(PAVERS, tile, source, Color("#98816c95"))
			Grid.Tile.PARKING:
				draw_texture_rect_region(STREETS, tile, Rect2(120, 1268, 48, 38), Color("#aaa59c"))
				for lot in grid.parking_lots:
					if not lot.has_point(p):
						continue
					var local: Vector2i = p - lot.position
					if local.y in [1,2,3,4,8,9,10,11] and local.x in [0,3,6,9,12,14]:
						var stripe := Rect2(tile.position, Vector2(2, TILE_SIZE))
						draw_texture_rect_region(STREETS, stripe, Rect2(1700, 300, 3, 48), Color("#d3ba8c"))
			Grid.Tile.DIRT:
				draw_texture_rect_region(EARTH,tile,source,Color("#89765c"))
			Grid.Tile.STONE:
				draw_texture_rect_region(TILE, tile, source, Color("#70655c"))
			Grid.Tile.WOOD:
				draw_texture_rect_region(WOOD, tile, source, Color("#773c20"))
	for p: Vector2i in grid.walls:
		var tile := Rect2(Vector2(p) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
		draw_texture_rect_region(SHADOWS, Rect2(tile.position + Vector2(5, 7), tile.size), SHADOW_SAMPLE)
	for p: Vector2i in grid.walls:
		var tile := Rect2(Vector2(p) * TILE_SIZE, Vector2.ONE * TILE_SIZE)
		if grid.tile_at(p) == Grid.Tile.DOOR:
			if grid.walls.has(p + Vector2i.UP) and grid.walls.has(p + Vector2i.DOWN):
				draw_set_transform(tile.get_center(),PI * 0.5)
				draw_texture_rect(DOOR,Rect2(-tile.size * 0.5,tile.size),false)
				draw_set_transform(Vector2.ZERO)
			else:
				draw_texture_rect(DOOR, tile, false)
		else:
			_draw_joined_wall(tile, p, grid.walls, grid.walls[p])

# Each chunk is independently culled by Godot when the camera is zoomed in.
func _draw_objects(layer: Node2D, chunk: Vector2i) -> void:
	for obj in grid.chunks.get(chunk, []):
		var rect: Rect2i = obj.bounds
		var point := Rect2(rect).get_center() * TILE_SIZE
		var footprint := Vector2(rect.size) * TILE_SIZE
		if obj.key in Grid.TREES or obj.key == "TreePoplarA":
			footprint *= 1.65
			point.y -= TILE_SIZE * 0.3
		_prop(layer, obj.key, point, footprint, obj.tint)
		if GUNS.has(obj.stock):
			var gun: Texture2D = GUNS[obj.stock]
			var gun_size := gun.get_size() * (TILE_SIZE * 0.94 / maxf(gun.get_width(), gun.get_height()))
			layer.draw_texture_rect(gun, Rect2(point - gun_size * 0.5, gun_size), false)
		elif obj.stock != "":
			_prop(layer, obj.stock, point, footprint * 0.62)

func _prop(layer: Node2D, key: String, center: Vector2, footprint: Vector2, tint := Color.WHITE) -> void:
	var region: Array = regions[key]
	var source := Rect2(region[0], region[1], region[2], region[3])
	# The collector sprite contains two panels. Each occupies its own 2x4 footprint.
	if key == "SolarCollector":
		source.size.x *= 0.5
	var size := source.size * minf(footprint.x / source.size.x, footprint.y / source.size.y)
	var destination := Rect2(center - size * 0.5, size)
	layer.draw_texture_rect_region(OBJECTS, Rect2(destination.position + Vector2(2, 2), size),
		source, Color(0.08, 0.05, 0.03, 0.32))
	layer.draw_texture_rect_region(OBJECTS, destination, source, tint)

func _draw_joined_wall(tile: Rect2, cell: Vector2i, walls: Dictionary, warehouse: bool) -> void:
	# The atlas counts north/east/south/west links from the bottom left.
	var mask := 0
	for direction in DIRECTIONS.size():
		if walls.has(cell + DIRECTIONS[direction]):
			mask |= 1 << direction
	var source := Rect2(8 + 80 * (mask % 4), 248 - 80 * (mask >> 2), 64, 64)
	var tint := Color("#908574") if warehouse else Color("#82431f")
	draw_texture_rect_region(BRICK if warehouse else PLANK, tile, source, tint)

func _select_car(car: Car) -> void:
	if active_car:
		active_car.park()
	active_car = car
	if active_car:
		active_car.driving = true
		car_index = cars.find(car)
		camera.zoom = Vector2.ONE * maxf(camera.zoom.x, 1.2)
		camera.position = car.position
		_clamp_camera()

func _process(_delta: float) -> void:
	if active_car:
		camera.position = active_car.position
		_clamp_camera()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_H:
				outbreak.start()
				return
			KEY_P:
				if outbreak.running:
					outbreak.paused = not outbreak.paused
					if outbreak.paused: get_window().title = "BEFORE ZERO  |  Paused   P resume"
				return
			KEY_TAB:
				_select_car(cars[(car_index + 1) % cars.size()])
				return
			KEY_F, KEY_ESCAPE, KEY_HOME:
				_select_car(null)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for car in cars:
			if Rect2(-car.body_shape.size * 0.5, car.body_shape.size).has_point(car.get_local_mouse_position()):
				_select_car(car)
				return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		generate(randi())
		camera.position = MAP_SIZE * 0.5
		_clamp_camera()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_HOME:
		camera.zoom = Vector2.ONE * _overview_zoom()
		camera.position = MAP_SIZE * 0.5
		_clamp_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at_cursor(1.15)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at_cursor(1.0 / 1.15)
	elif event is InputEventMouseMotion:
		if event.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
			camera.position -= event.relative / camera.zoom
			_clamp_camera()

func _zoom_at_cursor(factor: float) -> void:
	var before := get_global_mouse_position()
	var level := clampf(camera.zoom.x * factor, _overview_zoom(), 4.0)
	camera.zoom = Vector2.ONE * level
	camera.force_update_scroll()
	camera.position += before - get_global_mouse_position()
	_clamp_camera()

func _overview_zoom() -> float:
	var ratio := get_viewport_rect().size / MAP_SIZE
	return minf(ratio.x, ratio.y)

func _clamp_camera() -> void:
	var half_view := (get_viewport_rect().size / camera.zoom * 0.5).min(MAP_SIZE * 0.5)
	camera.position = camera.position.clamp(half_view, MAP_SIZE - half_view)
	camera.force_update_scroll()
