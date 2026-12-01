extends SceneTree

const Map = preload("res://scripts/city_map.gd")
const Manager = preload("res://scripts/simulation_manager.gd")
const Navigation = preload("res://scripts/vehicle_navigation.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seed_value := int(args[0]) if not args.is_empty() else 42
	var manager := Manager.new()
	root.add_child(manager)
	manager.set_process(false)
	if not manager.load_settings():
		printerr(manager.last_setup_error)
		quit(1)
		return
	manager.ai_bridge.set_process(false)
	manager.social_config.llm_agents = 0
	if not manager.generate_world(seed_value) or not await manager.world.completed:
		printerr("GridWorld initialization: ", manager.world.error)
		quit(1)
		return
	var grid = Map.tile_grid
	var ok: bool = grid.dimensions == Vector2i(512, 512) and grid.chunk_tiles == 32
	ok = ok and manager.agents.size() == 800 and manager.last_setup_error.is_empty()
	ok = ok and grid.world_to_cell(grid.cell_center(Vector2i(511, 511))) == Vector2i(511, 511)
	ok = ok and not grid.contains_cell(Vector2i(512, 0))
	var start: Vector2 = Map.nearest_lane_point(Map.MAP_SIZE * .5)
	for shelter in manager.shelters:
		ok = ok and not Map.free_route(start, shelter.position).is_empty()
		ok = ok and not Navigation.route(manager.social, start, Map.shelter_parcels[shelter.id].road_entry, true, 0, {}).is_empty()
	var slots: Array[Vector2] = Map.spawn_slots()
	ok = ok and slots.size() >= 800 and slots.all(func(point): return Map.clear_point(point, 15))
	var city := preload("res://scripts/three_d/city_3d.gd").new()
	root.add_child(city)
	var valley: Node3D = city.get_node("ValleyEnvironment")
	ok = ok and not valley.road_chunks.is_empty()
	var hypothetical_asset := "res://assets/tiles/roads/road_crossroad_01.glb"
	if not ResourceLoader.exists(hypothetical_asset):
		# The streamed procedural road mesh remains available without any junction GLB.
		var fallback_chunk: Node3D = valley.make_chunk(valley.road_chunks.keys()[0])
		ok = ok and fallback_chunk.get_child_count() > 0
		fallback_chunk.free()
	var positions: Array = manager.agents.map(func(agent): return agent.position)
	var collision_count: int = city.collision.buildings.size()
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.position = Vector3(220, 120, 400)
	camera.rotation_degrees.x = -50
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 150
	city.streamer.configure(camera)
	camera.position.x += 500
	city.streamer.refresh()
	ok = ok and positions == manager.agents.map(func(agent): return agent.position)
	ok = ok and city.collision.buildings.size() == collision_count and collision_count == Map.lots.size()
	camera.queue_free()
	city.queue_free()
	manager.start()
	manager.advance_clock(3)
	ok = ok and manager.agents.all(func(agent): return agent.position.is_finite())
	print("GridWorld integration: ", manager.agents.size(), " agents, ", grid.chunks.size(), " chunks, passed=", ok)
	manager.queue_free()
	await process_frame
	quit(0 if ok else 1)
