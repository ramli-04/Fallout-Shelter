extends RefCounted
## Integer tile coordinates are authoritative. Rendering converts them to pixels.
const Plans = preload("res://scripts/generation/settlement_plans.gd")
const SIZE := 300
const CENTER := Vector2i(150, 150)
const BOUNDS := Rect2i(0, 0, SIZE, SIZE)
enum Tile { GRASS, EARTH, TRAIL, ROAD, PARKING, WOOD, STONE, WALL, DOOR, BARE, DIRT }
const HIGHWAY_Y := CENTER.y
# Northwest corners relative to the road crossing. Last column selects house size.
const COMPOUND := [
	["warehouse",-43,-33,false,0], ["home",-21,-32,false,1],
	["armory",-5,-29,false,0], ["home",12,-26,false,1],
	["workshop",25,-28,false,0], ["armory",26,-15,false,0],
	["home",-40,5,true,1], ["home",-29,8,true,0],
	["warehouse",-38,19,true,0], ["home",-19,23,true,2],
	["workshop",-4,24,true,0], ["home",15,24,true,1],
	["armory",27,5,true,0], ["home",30,19,true,1], ["home",28,29,true,0]
]
const WEAPONS := ["AssaultRifle", "Shotgun", "BoltActionRifle", "HeavySMG", "Revolver", "Autopistol"]
var parking_lots: Array[Rect2i] = []
var cars: Array[Dictionary] = []
const TREES := ["TreeOakA", "TreeOakB", "TreeMapleA", "TreeBirchA", "TreePineA"]
const BRUSH := ["GrassA", "GrassB", "BushA", "BerryBushA", "ShrubLowA", "Dandelion"]
const STOCK := ["Steel_c", "WoodLog_c", "Hay_c", "StoneBlocks_c", "Cloth_b", "Rice", "Corn"]
var map_seed: int
var settlement: Rect2i
var tiles := PackedByteArray()
# A reserved surface and an object occupying it are tracked separately.
var occupied := PackedByteArray()
var blocked := PackedByteArray()
var buildings: Array[Dictionary] = []
var objects: Array[Dictionary] = []
var walls := {}
var paved: Array[Vector2i] = []
var rng := RandomNumberGenerator.new()
var ground_mask: Image
var chunks := {}
const CHUNK := 25

func _init(value: int) -> void:
	map_seed = value
	rng.seed = value
	for buffer in [tiles, occupied, blocked]:
		buffer.resize(SIZE * SIZE)
	var radius := 49
	settlement = Rect2i(CENTER - Vector2i(radius, radius), Vector2i.ONE * (radius * 2 + 1))
	_ground()
	_network()
	_wilderness()
	for obj in objects:
		var chunk: Vector2i = obj.bounds.position / CHUNK
		if not chunks.has(chunk):
			chunks[chunk] = []
		chunks[chunk].append(obj)

func tile_at(p: Vector2i) -> int:
	return tiles[p.y * SIZE + p.x] if BOUNDS.has_point(p) else -1

func can_walk(p: Vector2i) -> bool:
	return BOUNDS.has_point(p) and blocked[p.y * SIZE + p.x] == 0

func is_free(p: Vector2i) -> bool:
	return BOUNDS.has_point(p) and occupied[p.y * SIZE + p.x] == 0

func _ground() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.065
	noise.fractal_octaves = 3
	ground_mask = noise.get_image(SIZE, SIZE, false, false, false)
	var values := ground_mask.get_data()
	for i in tiles.size():
		tiles[i] = Tile.GRASS if values[i] >= 139 else Tile.EARTH

func _pave(p: Vector2i, kind: int) -> void:
	var index := p.y * SIZE + p.x
	if tiles[index] <= Tile.EARTH:
		paved.append(p)
	tiles[index] = kind
	occupied[index] = 1

func _network() -> void:
	for x in SIZE:
		for lane in range(-2, 3):
			_pave(Vector2i(x, HIGHWAY_Y + lane), Tile.ROAD)
	_parking(CENTER + Vector2i(-33,-10))
	_roadside()
	_power_station()
	for site in COMPOUND:
		_plot(CENTER + Vector2i(site[1],site[2]),site[0],site[3],site[4])
	_paths()
	for offset in [Vector2i(-23,-18),Vector2i(-1,-16),Vector2i(22,15),Vector2i(-26,17)]:
		_salvage(Rect2i(CENTER + offset - Vector2i(4,4), Vector2i(9,9)))

func _power_station() -> void:
	var room := CENTER + Vector2i(-10,14)
	_stamp(room,"battery_room",Plans.BATTERY_ROOM,Vector2i(3,0))
	for x in [1,2,4,5]:
		_place("Battery_north", room + Vector2i(x,3), Vector2i(1,2))
	_place("AncientTerminal_south",room + Vector2i(5,1))
	for x in [-6,-4]:
		_place("SolarCollector",room + Vector2i(x,1),Vector2i(2,4),Color("#adc2bb"))

func _paths() -> void:
	var routes := AStarGrid2D.new()
	routes.region = settlement
	routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	routes.update()
	for b in buildings:
		routes.fill_solid_region(b.bounds)
	for obj in objects:
		routes.fill_solid_region(obj.bounds)
	# Each side of the settlement feeds into the same east-west road.
	for b in buildings:
		var outside: Vector2i = b.door + (Vector2i.UP if b.door.y == b.bounds.position.y else Vector2i.DOWN)
		_track(routes, outside, Vector2i(outside.x,HIGHWAY_Y))

func _track(routes: AStarGrid2D, start: Vector2i, end: Vector2i) -> void:
	var path := routes.get_id_path(start,end)
	assert(not path.is_empty())
	for cell in path:
		if is_free(cell):
			_pave(cell,Tile.TRAIL)
			routes.set_point_weight_scale(cell,0.35)

func _plot(corner: Vector2i, role: String, north: bool, house: int) -> void:
	var plan: Array
	var layout: Array = []
	if role == "warehouse" and not north:
		plan = Plans.DEPOT
		layout = [["station",4,11,3,1],["ToolCabinet_north",6.5,11,2,1],
			["cargo",14,11,1,1],["cargo",15,11,1,1],["TorchLamp",1,1,1,1]]
	elif role == "home" or role == "warehouse":
		var choices: Array = Plans.WAREHOUSES if role == "warehouse" else [Plans.CABINS, Plans.COTTAGES, Plans.FARMHOUSES][house]
		var variant := rng.randi_range(0, choices.size() - 1)
		plan = choices[variant]
		layout = Plans.FURNISHINGS[plan[0].length()][variant]
	else:
		var w := rng.randi_range(6, 7) * 2 + 1
		var h := rng.randi_range(8, 11)
		var mid := w >> 1
		plan.append("#".repeat(w))
		for y in range(1, h - 1):
			plan.append("#" + ".".repeat(w - 2) + "#")
		plan.append("#".repeat(mid) + "+" + "#".repeat(mid))
		if role == "workshop":
			layout = [["station", 2, 1, 3, 1], ["ToolCabinet_north", w-2.5, 1, 2, 1],
				["cargo", 1, h-2, 1, 1], ["FermentingBarrel_north", w-2, h-2, 1, 1]]
		else:
			# Keep the center aisle and the door clear between the two racks.
			for x in [2, w-5]:
				layout.append(["AncientLockerBank_south", x + 1, 1, 3, 1])
				for k in 3:
					layout.append(["gun", x+k, 3, 1, 1])
				layout.append(["AncientMilitaryCrateB", x, h-2, 1, 1])
				layout.append(["AncientMilitaryCrateD", x+1, h-2, 1, 1])
		layout.append(["LampStanding",1,1 if role == "armory" else 2,1,1])
		layout.append(["Shelf_south",mid+0.5,1,2,1,Plans.TIMBER])
		layout.append(["CrateB",1,4,1,1])
		layout.append(["cargo",w-2,4,1,1])
		if role == "workshop":
			layout.append(["station",w-4,4,3,1])
			layout.append(["AncientTerminal_south",2,4,1,1])
	var entry := Vector2i(plan[0].length() >> 1, 0 if north else plan.size()-1)
	_stamp(corner,role,plan,entry,layout,north)

func _roadside() -> void:
	var base := CENTER - Vector2i(21,12)
	var store := base + Vector2i(1,17)
	var dorm := base + Vector2i(19,16)
	_stamp(base + Vector2i(7,-10),"pen",Plans.PEN,Vector2i(3,5))
	for x in [8,9,12]:
		_place("WoodLog_c",base + Vector2i(x,-9))
	_place("CrateA",base + Vector2i(12,-7))
	_stamp(base,"yard",Plans.YARD,Vector2i(6,8))
	_stamp(base + Vector2i(19,-1),"hall",Plans.HALL,Vector2i(8,9))
	for x in [2,5,8]:
		_place("HospitalBed_south",base + Vector2i(x,1),Vector2i(1,2))
		_place("EndTable_south",base + Vector2i(x+1,1),Vector2i.ONE,Plans.TIMBER)
	_place("Shelf_south",base + Vector2i(1,6),Vector2i(2,1),Plans.TIMBER)
	_place("LampStanding",base + Vector2i(9,6))
	_place("CrateC",base + Vector2i(14,5))
	for x in [22,26,30]:
		_place("Table1x2_north",base + Vector2i(x,5),Vector2i(1,2),Plans.TIMBER)
		for dx in [-1,1]:
			_place("DiningChair_east",base + Vector2i(x+dx,5),Vector2i.ONE,Plans.TIMBER)
	_place("TableStoveFueled_south",base + Vector2i(26,0),Vector2i(3,1))
	_place("Shelf_south",base + Vector2i(31,0),Vector2i(2,1),Plans.TIMBER)
	_place("LampStanding",base + Vector2i(33,3))
	_stamp(store,"store",Plans.STORE,Vector2i(5,0))
	_place("ResearchBenchSimple_south",store + Vector2i(1,1),Vector2i(3,1))
	_place("CrateA",store + Vector2i(1,5))
	_place("CrateC",store + Vector2i(2,5))
	_stamp(dorm,"barracks",Plans.BARRACKS,Vector2i(9,0))
	# Keep the unpaved approaches clear of trees and boulders.
	for x in [6,12,27]:
		_pave(base + Vector2i(x,9),Tile.BARE)
	for x in [6,28]:
		for y in range(15,17 if x == 6 else 16):
			_pave(base + Vector2i(x,y),Tile.BARE)
	for y in range(-4,10):
		_pave(base + Vector2i(17,y),Tile.BARE)
	for x in range(10,17):
		_pave(base + Vector2i(x,-4),Tile.BARE)
	for x in range(12,17):
		_pave(base + Vector2i(x,9),Tile.BARE)
	for y in [4,5,6]:
		_place("Shelf_south",store + Vector2i(7,y),Vector2i(2,1),Plans.TIMBER)
	for x in [3,7]:
		for y in [1,4]:
			_place("Table1x2_north",dorm + Vector2i(x,y),Vector2i(1,2),Plans.TIMBER)
			for dx in [-1,1]:
				for dy in [0,1]:
					_place("DiningChair_east",dorm + Vector2i(x+dx,y+dy),Vector2i.ONE,Plans.TIMBER)
	for x in range(2,19,2):
		_place("Bed_north",dorm + Vector2i(x,11),Vector2i(1,2),Color("#a0aa79"))
	for x in [13,15,18]:
		for y in [1,3,5]:
			_place("Bed_east",dorm + Vector2i(x,y),Vector2i(2,1),Color("#a0aa79"))
	for offset in [Vector2i(41,1),Vector2i(40,2),Vector2i(42,4),Vector2i(42,5),Vector2i(41,6),Vector2i(42,7),Vector2i(43,7),Vector2i(44,7),Vector2i(45,6),Vector2i(13,19),Vector2i(13,20),Vector2i(14,21),Vector2i(15,22)]:
		_place("RockLowA",base + offset,Vector2i.ONE,Color("#967457"))

func _stamp(corner: Vector2i, role: String, plan: Array, entry: Vector2i, layout: Array = [], north := false) -> void:
	var size := Vector2i(plan[0].length(), plan.size())
	var origin := corner + Vector2i.DOWN * (size.y-1 if north else 0)
	var flip := Vector2i(1, -1 if north else 1)
	var door := corner + entry
	buildings.append({"role":role, "bounds":Rect2i(corner,size), "door":door})
	for y in size.y:
		for x in size.x:
			var symbol: String = plan[y][x]
			if symbol == " ":
				continue
			var p := origin + Vector2i(x,y) * flip
			var index := p.y * SIZE + p.x
			assert(is_free(p))
			tiles[index] = Tile.STONE if role in ["workshop", "armory"] or symbol in [":","*"] else Tile.WOOD
			paved.append(p)
			if symbol == ",":
				tiles[index] = Tile.BARE
			elif symbol in ["f","|"]:
				tiles[index] = Tile.DIRT
				_place("FenceGate_Mover_east" if symbol == "f" else "FenceGate_Mover_south",p,Vector2i.ONE,Color("#826346"))
			elif symbol == ":" and role == "yard":
				tiles[index] = Tile.DIRT
			elif symbol in ["#", "+"]:
				walls[p] = role in ["warehouse","workshop","armory","yard","battery_room"]
				occupied[index] = 1
				blocked[index] = int(symbol == "#")
				tiles[index] = Tile.WALL if symbol == "#" else Tile.DOOR
			elif symbol == "=":
				_place("ShelfSmall_south", p, Vector2i.ONE, Plans.TIMBER, true, STOCK[rng.randi_range(0, STOCK.size()-1)])
			elif symbol == "*":
				_place("TorchLamp", p)
	var weapon_index := rng.randi_range(0, WEAPONS.size()-1)
	for item in layout:
		var key: String = item[0]
		if Plans.OPTIONS.has(key):
			var variants: Array = Plans.OPTIONS[key]
			key = variants[rng.randi_range(0, variants.size()-1)]
		var footprint := Vector2i(item[3], item[4])
		var center := Vector2(origin) + Vector2(item[1],item[2]) * Vector2(flip)
		var anchor := Vector2i(center - Vector2(footprint - Vector2i.ONE) * 0.5)
		if key == "gun":
			_place("ShelfSmall_south", anchor, footprint, Color("#82775e"), true, WEAPONS[weapon_index])
			weapon_index = (weapon_index + 1) % WEAPONS.size()
		else:
			_place(key, anchor, footprint, item[5] if item.size() > 5 else Color.WHITE)

func _salvage(plot: Rect2i) -> void:
	var debris := ["AncientBarrelD", "AncientRazorWireB", "AncientConcreteBarrierA",
		"RustedEngineBlockC", "AncientTankTrapA", "CrateB", "AncientMilitaryCrateA"]
	var origin := plot.position + Vector2i(rng.randi_range(0, plot.size.x-1), rng.randi_range(0, plot.size.y-1))
	for attempt in 18:
		var cell := origin + Vector2i(rng.randi_range(-4,4), rng.randi_range(-4,4))
		if plot.has_point(cell) and tile_at(cell) <= Tile.EARTH and is_free(cell):
			_place(debris[rng.randi_range(0, debris.size()-1)], cell)

func _parking(center: Vector2i) -> void:
	var lot := Rect2i(center - Vector2i(7,6), Vector2i(15,13))
	parking_lots.append(lot)
	for y in range(lot.position.y, lot.end.y):
		for x in range(lot.position.x, lot.end.x):
			_pave(Vector2i(x,y), Tile.PARKING)

	for y in range(lot.end.y, HIGHWAY_Y - 2):
		for x in range(center.x-2, center.x+3):
			_pave(Vector2i(x,y), Tile.PARKING)
	var facing := "_south"
	var car := "RustedCarB" if rng.randf() < 0.5 else "RustedCarD"
	cars.append({"position":Vector2(center) + Vector2(0.5, 0.5), "north":false, "key":car + "_north"})
	var wrecks := ["RustedCarA","RustedTruck","RustedCarC","RustedMilitaryJeep","RustedCarE"]
	for offset in [-7,-4,2,5]:
		for row in [-5,2]:
			if rng.randf() < 0.23 and row == 2:
				continue
			var anchor := center + Vector2i(offset,row)
			var key: String = wrecks[rng.randi_range(0, wrecks.size()-1)]
			_place(key + (facing if row < 0 else "_north"), anchor, Vector2i(2,4), Color("#ae9a87"))
	for x in [-6,6]:
		_place("AncientConcreteBarrierB", center + Vector2i(x,0))

func _place(key: String, p: Vector2i, size := Vector2i.ONE, tint := Color.WHITE, solid := true, stock := "") -> void:
	for y in size.y:
		for x in size.x:
			var cell := p + Vector2i(x,y)
			if not is_free(cell) and not (tile_at(cell) == Tile.PARKING and can_walk(cell)):
				push_error("Occupied cell %s for %s" % [cell, key])
				return
	for y in size.y:
		for x in size.x:
			var index := (p.y + y) * SIZE + p.x + x
			occupied[index] = 1
			blocked[index] = int(solid)
	objects.append({"key":key,"bounds":Rect2i(p,size),"tint":tint,"stock":stock})

func _wilderness() -> void:
	var forest := FastNoiseLite.new()
	forest.seed = rng.randi()
	forest.frequency = 0.031
	forest.fractal_octaves = 3
	for y in SIZE:
		for x in SIZE:
			var p := Vector2i(x,y)
			var index := y * SIZE + x
			if occupied[index] or tiles[index] > Tile.EARTH:
				continue
			var distance := maxi(absi(x-150), absi(y-150)) - (settlement.size.x >> 1)
			var wild := lerpf(0.24,1.0,smoothstep(-16.0, 17.0, distance))
			var cover := smoothstep(-0.12, 0.43, forest.get_noise_2d(x,y))
			var chance := rng.randf()
			if settlement.has_point(p):
				if chance < 0.048:
					_place(["TreeOakA","TreePoplarA","TreeBirchA"][rng.randi_range(0,2)],p)
				elif chance < 0.19:
					_place(BRUSH[rng.randi_range(0, BRUSH.size()-1)],p,Vector2i.ONE,Color("#beaa71"),false)
				continue
			if chance < (0.04 + cover) * wild * 0.38:
				_place(TREES[rng.randi_range(0, TREES.size()-1)], p)
			elif chance < (0.04 + cover) * wild * 0.38 + wild * 0.012:
				_place("RockLow" + ["A","B","C"][rng.randi_range(0,2)], p)
			elif rng.randf() < 0.045 + cover * 0.055:
				_place(BRUSH[rng.randi_range(0, BRUSH.size()-1)], p, Vector2i.ONE, Color.WHITE, false)
