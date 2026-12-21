extends SceneTree
const Grid = preload("res://scripts/generation/settlement_grid.gd")

func _initialize():
	call_deferred("run")

func validate(world) -> bool:
	assert(world.tiles.size() == 90000)
	assert(world.settlement.get_center() == Grid.CENTER)
	assert(world.settlement.size.x in range(70,101))
	assert(world.settlement.size.x == world.settlement.size.y)
	var roles := {}
	var lots := []
	var used := {}
	for building in world.buildings:
		roles[building.role] = true
		assert(world.settlement.encloses(building.bounds))
		for previous in lots:
			assert(not previous.intersects(building.bounds))
		lots.append(building.bounds)
		assert(world.tile_at(building.door) == Grid.Tile.DOOR)
	for role in ["warehouse", "workshop", "armory", "home"]:
		assert(roles.has(role))
	for obj in world.objects:
		var box: Rect2i = obj.bounds
		assert(Grid.BOUNDS.encloses(box))
		for y in range(box.position.y,box.end.y):
			for x in range(box.position.x,box.end.x):
				var p := Vector2i(x,y)
				assert(not used.has(p))
				assert(world.tile_at(p) in [Grid.Tile.WOOD,Grid.Tile.STONE,Grid.Tile.PARKING,Grid.Tile.GRASS,Grid.Tile.EARTH,Grid.Tile.DIRT,Grid.Tile.BARE])
				assert(not world.is_free(p))
				used[p] = true
	assert(world.cars.size() == 1 and world.parking_lots.size() == 1)
	assert(world.objects.filter(func(o): return o.stock in Grid.WEAPONS).size() == 18)
	for spawn in world.cars:
		var start := Vector2i(spawn.position)
		var travel := Vector2i.UP if spawn.north else Vector2i.DOWN
		while world.tile_at(start) == Grid.Tile.PARKING:
			for dx in range(-1,2):
				assert(world.can_walk(start + Vector2i(dx,0)))
			start += travel
		assert(world.tile_at(start) == Grid.Tile.ROAD)
	var rooms = world.buildings.filter(func(b): return b.role == "battery_room")
	assert(rooms.size() == 1)
	var panels = world.objects.filter(func(o): return o.key == "SolarCollector")
	assert(panels.size() == 2)
	for panel in panels:
		assert(rooms[0].bounds.grow(9).encloses(panel.bounds))
	var batteries = world.objects.filter(func(o): return o.key.begins_with("Battery_"))
	assert(batteries.size() == 4)
	for battery in batteries:
		assert(rooms[0].bounds.encloses(battery.bounds))
	var dorm = world.buildings.filter(func(b): return b.role == "barracks")[0]
	assert(world.objects.filter(func(o): return o.key.begins_with("Bed_") and dorm.bounds.encloses(o.bounds)).size() == 18)
	assert(world.tile_at(Grid.CENTER) == Grid.Tile.ROAD)
	var seen := {Grid.CENTER:true}
	var queue := [Grid.CENTER]
	while not queue.is_empty():
		var point: Vector2i = queue.pop_back()
		for direction: Vector2i in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
			var p := point + direction
			if not seen.has(p) and world.tile_at(p) >= Grid.Tile.TRAIL and world.can_walk(p):
				seen[p] = true
				queue.append(p)
	for p in world.paved:
		if world.can_walk(p):
			assert(seen.has(p), "Disconnected tile %s in seed %d" % [p,world.map_seed])
		if world.tile_at(p) == Grid.Tile.WALL:
			assert(not world.can_walk(p))
	assert(seen.has(Vector2i(0,Grid.HIGHWAY_Y)) and seen.has(Vector2i(299,Grid.HIGHWAY_Y)))

	return true

func run():
	var layouts := {}
	for i in 64:
		var world = Grid.new(i)
		if not validate(world):
			quit(1)
			return
		layouts[hash(world.buildings)] = true
	assert(layouts.size() == 64)
	var a := Grid.new(42)
	var b := Grid.new(42)
	assert(a.tiles == b.tiles and a.objects == b.objects and a.buildings == b.buildings)
	var scene = load("res://scenes/temperate_floor.tscn").instantiate()
	scene.map_seed = 42
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var physics = scene.get_world_2d().direct_space_state
	var query := PhysicsPointQueryParameters2D.new()
	for p in [a.buildings[0].door, a.buildings[0].door + Vector2i.LEFT, Grid.CENTER]:
		query.position = (Vector2(p) + Vector2.ONE * 0.5) * scene.TILE_SIZE
		assert(physics.intersect_point(query).is_empty() == a.can_walk(p))
	var car = scene.cars[0]
	scene._select_car(car)
	var parked: Vector2 = car.position
	for i in 60:
		car.drive(6.0, 0.0, 1.0/60.0)
	assert(car.position.distance_to(parked) > 5.9 * scene.TILE_SIZE)
	car.position = parked - Vector2(0.5, 3) * scene.TILE_SIZE
	car.rotation = PI * 0.5
	for i in 60:
		car.drive(8.0, 0.0, 1.0/60.0)
	assert(car.position.x > parked.x - 0.5 * scene.TILE_SIZE and car.position.x < parked.x)
	scene._select_car(null)
	assert(not car.driving)
	var started := Time.get_ticks_msec()
	scene.generate(81)
	print("Regeneration ms: ", Time.get_ticks_msec()-started)
	assert(scene.grid.map_seed == 81)
	print("PASS: 64 settlements, deterministic replay, occupancy, connectivity, physics and regeneration")
	quit()
