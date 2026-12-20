extends Node2D

const BRICK := preload("res://assets/terrain/decoded/Wall_Atlas_Bricks.png")
const PLANK := preload("res://assets/terrain/decoded/Wall_Atlas_Planks.png")
const WOOD := preload("res://assets/terrain/decoded/WoodFloor.png")
const TILE := preload("res://assets/terrain/decoded/GenericFloorTile.png")
const STREETS := preload("res://assets/terrain/map_layers/streets.png")
const VEGETATION := preload("res://assets/terrain/map_layers/vegetation.png")
const SHADOWS := preload("res://assets/terrain/map_layers/shadows.png")
const OBJECTS := preload("res://assets/terrain/objects/placeables.png")
var regions: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/terrain/objects/regions.json"))
const DOOR := preload("res://assets/terrain/map_layers/door.png")
const BLOCK_SIZE := Vector2(1280, 900)
const MAP_SIZE := BLOCK_SIZE * 3
# Each row lists the lots reserved for green space in three adjacent blocks.
const PARKS := [
	[[0, 3], [2], [1, 2]],
	[[4], [], [0]],
	[[1], [3, 4], [2, 4]]
]
const LOTS := [
	Rect2(120, 124, 384, 240), Rect2(684, 148, 144, 168),
	Rect2(880, 140, 288, 240), Rect2(216, 552, 240, 192),
	Rect2(692, 552, 384, 216)
]
# Plans face south. A space leaves the terrain exposed. # wall, + door,
# . timber floor, : stone aisle, = storage rack, * brick hearth.
const WAREHOUSES := [
	[
		"###############",
		"#.............#",
		"#.====.:.====.#",
		"#......:......#",
		"#.====.:.====.#",
		"#......:......#",
		"#####..:..#####",
		"    #..:..#    ",
		"    ###+###    ",
	], [
		"#####     #####",
		"#...#     #...#",
		"#.=.#######.=.#",
		"#.=....:....=.#",
		"#.=.==.:.==.=.#",
		"#......:......#",
		"#.====.:.====.#",
		"#......:......#",
		"#######+#######",
	], [
		"    ###########",
		"    #.........#",
		"    #.===.===.#",
		"#####.........#",
		"#...#..::::::.#",
		"#.*.+..:..#####",
		"#...#..:..#    ",
		"#...#..:..#    ",
		"#######+###    ",
	]
]
const FARMHOUSES := [
	[
		"######     ",
		"#...*#     ",
		"#....######",
		"#....+....#",
		"###+##....#",
		"#.........#",
		"#.........#",
		"#.........#",
		"#####+#####",
	], [
		"  #######  ",
		"  #....*#  ",
		"###.....###",
		"#..#...#..#",
		"#..+...+..#",
		"#..#...#..#",
		"####...####",
		"   #...#   ",
		"   ##+##   ",
	]
]
const COTTAGES := [
	["#########", "#*..#...#", "#...+...#", "#...#...#", "###.#...#", "  #.....#", "  ##+####"],
	["   ######", "   #...*#", "####....#", "#..+....#", "#..#....#", "#..#....#", "####+####"]
]
const CABINS := [
	["#####  ", "#..*#  ", "#...###", "#.....#", "#.....#", "#.....#", "###+###"],
	["  ###  ", "  #*#  ", "###.###", "#.....#", "#.....#", "#.....#", "###+###"]
]
const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
const SHADOW_SAMPLE := Rect2(600, 600, 4, 4)

@onready var camera: Camera2D = $Camera2D

func _enter_tree() -> void:
	$TemperateFloor.size = MAP_SIZE

func _ready() -> void:
	camera.position = MAP_SIZE * 0.5
	camera.zoom = Vector2.ONE * 0.68
	get_viewport().size_changed.connect(_clamp_camera)
	_clamp_camera()

func _draw() -> void:
	for row in PARKS.size():
		for col in PARKS[row].size():
			var origin := Vector2(col, row) * BLOCK_SIZE
			_draw_block(origin, PARKS[row][col], row * 3 + col)

func _draw_block(origin: Vector2, parks: Array, block_index: int) -> void:
	var bounds := Rect2(origin, BLOCK_SIZE)
	draw_texture_rect(STREETS, bounds, false)
	for i in LOTS.size():
		var lot: Rect2 = LOTS[i]
		var building := Rect2(origin + lot.position, lot.size)
		if i in parks:
			_draw_grove(building, (block_index + i) % 6)
			continue
		var plans: Array = [WAREHOUSES, CABINS, FARMHOUSES, COTTAGES, WAREHOUSES][i]
		var variant := (block_index + i) % plans.size()
		_building(building, plans[variant], lot.position.y > 458, i == 0 or i == 4, variant, block_index + i)
	draw_texture_rect(VEGETATION, bounds, false)

func _draw_grove(lot: Rect2, kind: int) -> void:
	var center := lot.get_center()
	var radius := minf(75, lot.size.x * 0.31)
	for side in [-1, 1]:
		var edge := center + Vector2(side * radius, -46)
		_prop("TreeOakA" if side == 1 else "TreeMapleA", edge, Vector2(58, 64))
		_prop("BerryBushA", edge + Vector2(9, 40), Vector2(26, 26))
		_prop("BushB", center + Vector2(side * radius, 54), Vector2(28, 25))
	match kind:
		0, 1:
			var crops := ["CornPlantA", "PotatoPlant", "StrawberryPlant", "CottonPlantA"]
			for row in 4:
				for col in 5:
					_prop(crops[(row + kind) % 4], center + Vector2((col - 2) * 16, row * 16 - 10), Vector2(17, 19))
		2:
			_prop("SolarCollector", center, Vector2(76, 62))
			_prop("Battery_north", center + Vector2(-17, 46), Vector2(16, 30))
			_prop("PowerSwitch", center + Vector2(12, 46), Vector2(16, 16))
		3:
			_prop("ChessTable", center, Vector2(36, 36), Color("#c89968"))
			_prop("DiningChair_north", center + Vector2(0, 28), Vector2(19, 19), TIMBER)
			_prop("DiningChair_south", center - Vector2(0, 28), Vector2(19, 19), TIMBER)
		4:
			_prop("SculptureGrandAbstractB", center, Vector2(66, 68))
			for i in 5:
				_prop("DaylilyA", center + Vector2((i - 2) * 15, 44), Vector2(18, 18))
		5:
			_prop("Campfire", center, Vector2(38, 32))
			_prop("Bedroll_north", center + Vector2(32, 12), Vector2(22, 46), Color("#89a38d"))
			_prop("WoodLog_c", center + Vector2(-25, 28), Vector2(23, 18))

func _building(bounds: Rect2, plan: Array, north: bool, warehouse: bool, variant: int, theme: int) -> void:
	var grid := Vector2i(plan[0].length(), plan.size())
	var step := bounds.size / Vector2(grid)
	var walls := {}
	var cells := {}
	for y in grid.y:
		var line: String = plan[grid.y - 1 - y if north else y]
		assert(line.length() == grid.x)
		for x in grid.x:
			var symbol := line.substr(x, 1)
			if symbol == " ":
				continue
			var cell := Vector2i(x, y)
			var tile := Rect2(bounds.position + Vector2(cell) * step, step)
			cells[cell] = tile
			if symbol in ["#", "+"]:
				walls[cell] = symbol
			draw_texture_rect_region(SHADOWS, Rect2(tile.position + Vector2(12, 15), step), SHADOW_SAMPLE)

	for cell: Vector2i in cells:
		var tile: Rect2 = cells[cell]
		var symbol: String = plan[grid.y - 1 - cell.y if north else cell.y][cell.x]
		if symbol == "#":
			_draw_joined_wall(tile, cell, walls, warehouse)
		elif symbol == "+":
			draw_texture_rect(DOOR, tile, false)
		else:
			var stone := symbol in [":", "*"]
			var tint := Color("#a79a84") if stone else Color("#ae7141" if warehouse else "#c68a55")
			var source := Rect2(Vector2(cell) * 64, Vector2(64, 64))
			draw_texture_rect_region(TILE if stone else WOOD, tile, source, tint)

	# Place props after the floor pass so multi-cell objects remain visible.
	var origin := bounds.position + step * 0.5
	if north:
		origin.y = bounds.end.y - step.y * 0.5
		step.y *= -1
	for y in grid.y:
		for x in grid.x:
			var point := origin + Vector2(x, y) * step
			match plan[y][x]:
				"=":
					_prop("ShelfSmall_south", point, step.abs(), TIMBER)
					var stock := ["Steel_c", "WoodLog_c", "Hay_c", "StoneBlocks_c", "ComponentIndustrial", "Cloth_b", "MedicineHerbal_b", "Hops", "Rice", "Corn", "Potatoes", "Leather_b"]
					_prop(stock[(theme * 3 + x + y) % stock.size()], point, step.abs() * 0.62)
				"*":
					_prop("TorchLamp", point, step.abs() * 0.85)
	var layout: Array = FURNISHINGS[grid.x][variant]
	for entry in layout:
		var name_key: String = entry[0]
		if OPTIONS.has(name_key):
			var choices: Array = OPTIONS[name_key]
			name_key = choices[theme % choices.size()]
		var pos := origin + Vector2(entry[1], entry[2]) * step
		var size := Vector2(entry[3], entry[4]) * step.abs() * 0.94
		var color: Color = entry[5] if entry.size() > 5 else Color.WHITE
		_prop(name_key, pos, size, color)

const TIMBER := Color("#c28b55")
const LINEN := Color("#9db9b0")
const OPTIONS := {
	"bed": ["Bed_south", "Bed_north", "Bedroll_south"],
	"seat": ["Armchair_south", "DiningChair_south", "Stool_north"],
	"station": ["TableBrewery_south", "TableButcher_south", "TableTailorHand_south",
		"TableSmithingFueled_south", "TableStonecutter_south", "TableSculpting_south",
		"TableMachining_south", "ResearchBenchSimple_south", "TableStoveFueled_south"],
	"cargo": ["CrateA", "CrateB", "CrateC", "AncientBarrelB", "FermentingBarrel_north"],
	"decor": ["PlantPot", "LampStanding", "SculptureSmallBustA", "Urn", "EndTable_south"]
}
# Layout entries use floor-plan coordinates and a maximum footprint in cells.
const FURNISHINGS := {
	7: [
		[["bed",1,1.5,1,2,LINEN], ["EndTable_south",2,1,1,1,TIMBER],
		 ["Table1x2_east",1.5,4,2,1,TIMBER], ["seat",1,3,1,1,TIMBER],
		 ["Bookcase_south",4.5,3,2,1,TIMBER], ["decor",5,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["BookcaseSmall_south",5,3,1,1,TIMBER], ["Stool_north",5,4,1,1,TIMBER],
		 ["Table1x2_east",4.5,5,2,1,TIMBER]]
	],
	9: [
		[["bed",3,1.5,1,2,LINEN], ["decor",1,3,1,1],
		 ["Couch_south",6.5,1,2,1,LINEN], ["Table2x2_north",6.5,3.5,2,2,TIMBER],
		 ["DiningChair_south",7,2,1,1,TIMBER], ["LampStanding",7,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["TableStoveFueled_south",5,1,3,1], ["Table1x2_east",6.5,4,2,1,TIMBER],
		 ["DiningChair_south",7,2,1,1,TIMBER], ["PlantPot",7,3,1,1]]
	],
	11: [
		[["DoubleBed_south",1.5,1.5,2,2,LINEN], ["EndTable_south",3,1,1,1,TIMBER],
		 ["TableStoveFueled_south",8,3,3,1], ["Bookcase_south",1.5,5,2,1,TIMBER],
		 ["Couch_south",1.5,7,2,1,LINEN], ["Table2x2_north",7.5,5.5,2,2,TIMBER],
		 ["DiningChair_north",8,7,1,1,TIMBER], ["DiningChair_east",6,5,1,1,TIMBER],
		 ["decor",9,7,1,1], ["LampStanding",4,5,1,1]],
		[["bed",1,3.5,1,2,LINEN], ["decor",1,5,1,1],
		 ["bed",9,3.5,1,2,LINEN], ["Dresser_south",8.5,5,2,1,TIMBER],
		 ["Table1x2_east",4.5,1,2,1,TIMBER], ["seat",3,1,1,1,TIMBER],
		 ["BookcaseSmall_south",6,6,1,1,TIMBER], ["LampStanding",4,6,1,1]]
	],
	15: [
		[["station",2,5,3,1], ["ToolCabinet_north",12.5,1,2,1],
		 ["cargo",1,1,1,1], ["cargo",13,5,1,1], ["LampStanding",5,7,1,1]],
		[["station",7,3,3,1], ["cargo",2,1,1,1], ["cargo",12,1,1,1],
		 ["FermentingBarrel_north",3,1,1,1], ["TorchLamp",11,1,1,1],
		 ["AncientBarrelA",1,7,1,1], ["CrateC",13,7,1,1]],
		[["station",11,3,3,1], ["cargo",5,1,1,1], ["cargo",13,1,1,1],
		 ["Table1x2_east",1.5,4,2,1,TIMBER], ["seat",1,5,1,1,TIMBER],
		 ["Bookcase_south",1.5,7,2,1,TIMBER], ["LampStanding",9,7,1,1]]
	]
}

func _prop(key: String, center: Vector2, footprint: Vector2, tint := Color.WHITE) -> void:
	var region: Array = regions[key]
	var source := Rect2(region[0], region[1], region[2], region[3])
	var size := source.size * minf(footprint.x / source.size.x, footprint.y / source.size.y)
	var destination := Rect2(center - size * 0.5, size)
	draw_texture_rect_region(OBJECTS, Rect2(destination.position + Vector2(2, 2), size),
		source, Color(0.08, 0.05, 0.03, 0.32))
	draw_texture_rect_region(OBJECTS, destination, source, tint)

func _draw_joined_wall(tile: Rect2, cell: Vector2i, walls: Dictionary, warehouse: bool) -> void:
	# The atlas counts north/east/south/west links from the bottom left.
	var mask := 0
	for direction in DIRECTIONS.size():
		if walls.has(cell + DIRECTIONS[direction]):
			mask |= 1 << direction
	var source := Rect2(8 + 80 * (mask % 4), 248 - 80 * (mask >> 2), 64, 64)
	var tint := Color("#b79172") if warehouse else Color("#c88449")
	draw_texture_rect_region(BRICK if warehouse else PLANK, tile, source, tint)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_HOME:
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
