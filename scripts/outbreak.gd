extends Node2D
## Tile-space outbreak simulation. The map owns the car and all static collisions.
const Grid = preload("res://scripts/generation/settlement_grid.gd")
const Escort = preload("res://scripts/child_escort.gd")
const ART := {
	"ranger": preload("res://assets/people/ranger.png"),
	"medic": preload("res://assets/people/medic.png"),
	"scout": preload("res://assets/people/scout.png"),
	"officer": preload("res://assets/people/officer.png"),
	"walker": preload("res://assets/people/walker.png"),
	"infected": preload("res://assets/people/infected.png")
}
var residents: Array[Dictionary] = []
var horde: Array[Dictionary] = []
var shelters: Array[Vector2i] = []
var routes := AStarGrid2D.new()
var running := false
var paused := false
var elapsed := 0.0
var unit: float
var car: CharacterBody2D
var driver: Dictionary
var parking: Vector2
var nav_tick := 0.0
var entrances: Array[Vector2i] = []
var taken := {}
var rng := RandomNumberGenerator.new()

func setup(grid: Grid, vehicle: CharacterBody2D, scale_px: float) -> void:
	rng.seed = grid.map_seed + 761
	unit = scale_px
	car = vehicle
	parking = car.position / unit
	z_index = 1
	routes.region = grid.settlement.grow(6)
	routes.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	routes.update()
	for y in range(routes.region.position.y,routes.region.end.y):
		for x in range(routes.region.position.x,routes.region.end.x):
			var p := Vector2i(x,y)
			if not grid.can_walk(p):
				routes.set_point_solid(p)
	for b in grid.buildings:
		if b.role in ["pen","battery_room"]: continue
		var inward := Vector2i.DOWN if b.door.y == b.bounds.position.y else Vector2i.UP
		entrances.append(b.door - inward)
		for depth in range(1,5):
			var p: Vector2i = b.door + inward * depth
			if not grid.can_walk(p): break
			shelters.append(p)
	var population: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://resources/social_population.json"))
	var profiles := {}
	for person in population.agents:
		profiles[person.id] = person
	var spawned := {}
	var family_index := 0
	for family in population.families:
		var members: Array = family.members
		if not members.any(func(id): return profiles[id].age < 18): continue
		var origin := Vector2(Grid.CENTER) + Vector2(-20 + 10 * (family_index%5),0)
		family_index += 1
		for i in members.size():
			var profile: Dictionary = profiles[members[i]]
			var art := "scout" if profile.age < 18 else ("medic" if profile.gender=="female" else "ranger")
			var offset := Vector2((i%3)*1.65, -1.25 if i<3 else 1.4)
			offset.y += rng.randf_range(-0.5,0.5)
			_add(profile,origin + offset,art)
			spawned[profile.id] = true
	var officers := 0
	for profile in population.agents:
		if spawned.has(profile.id) or profile.age < 18: continue
		if profile.occupation == "Police" and officers < 3:
			_add(profile,Vector2(Grid.CENTER)+Vector2(-15+officers*22,1.5),"officer")
			officers += 1
		elif driver.is_empty() and profile.role == "Civilian":
			driver = _add(profile,Vector2(Grid.CENTER)+Vector2(-30,0),"ranger")
		if officers==3 and not driver.is_empty(): break
	queue_redraw()

func _add(person: Dictionary, at: Vector2, art: String) -> Dictionary:
	var a := person.duplicate(true)
	a.merge({"position":at+Vector2.ONE*0.5,"art":art,"state":"idle","supervisor":"","path":[],"step":0},true)
	residents.append(a)
	return a

func start() -> void:
	if running: return
	running = true
	for i in 36:
		var p := Grid.CENTER + Vector2i(40 + i / 5, i % 5 - 2)
		for attempt in 24:
			var trial := Grid.CENTER + Vector2i(rng.randi_range(35,49),rng.randi_range(-14,14))
			if routes.is_point_solid(trial) or routes.get_id_path(trial,Grid.CENTER).is_empty(): continue
			if horde.any(func(z):return z.position.distance_to(Vector2(trial)+Vector2.ONE*0.5)<1.8): continue
			# Spawn outside the buildings, with most of the pack near the road.
			if abs(trial.y-Grid.CENTER.y)>2 and trial.x<Grid.CENTER.x+43: continue
			p = trial
			break
		horde.append({"position":Vector2(p)+Vector2.ONE*0.5,"art":"infected" if i%2 else "walker",
			"path":[],"step":0,"speed":1.5 + (i%7)*0.12})
	for a in residents:
		if a.age < 18: continue
		if not driver.is_empty() and a.id == driver.id and not car.driving and parking.distance_to(car.position/unit)<0.2:
			a.state = "boarding"
			_route(a,Vector2i(parking))
		else:
			a.state = "alert"
			a.react_at = 0.5 + (100.0 - a.stress_tolerance) * 0.045

func _route(a: Dictionary, destination: Vector2i) -> void:
	var path := routes.get_id_path(Vector2i(a.position),destination)
	a.path = path
	a.step = 1 if path.size()>1 else 0

func _shelter(a: Dictionary, near := Vector2.INF) -> void:
	var best := INF
	var choice := Vector2i.ZERO
	for spot in shelters:
		if taken.has(spot): continue
		var cost: float = a.position.distance_to(Vector2(spot))
		if near.is_finite(): cost += near.distance_to(Vector2(spot))*4.0
		if spot.x > a.position.x: cost += 3.0
		if cost < best:
			best = cost
			choice = spot
	if choice == Vector2i.ZERO: return
	taken[choice] = a.id
	a.state = "seeking"
	_route(a,choice)

func _walk(a: Dictionary, amount: float) -> bool:
	if a.path.is_empty(): return false
	if a.step >= a.path.size(): return true
	var next := Vector2(a.path[a.step]) + Vector2.ONE * 0.5
	a.position = a.position.move_toward(next,amount)
	if a.position == next: a.step += 1
	return a.step >= a.path.size()

func _guide(child: Dictionary) -> void:
	if child.state=="seeking": return
	var nearby := residents.filter(func(other): return child.position.distance_to(other.position)<12.0)
	child.supervisor = Escort.choose(child,nearby)
	for guide in nearby:
		if guide.id != child.supervisor: continue
		child.state = "following"
		if guide.state=="hidden":
			_shelter(child,guide.position)
		elif child.position.distance_to(guide.position)>1.3:
			_route(child,Vector2i(guide.position))
		else:
			child.path = []
		return
	if child.state != "seeking": _shelter(child)

func _pursue(z: Dictionary) -> void:
	var distance := INF
	var target := Grid.CENTER
	for a in residents:
		if a.state in ["hidden","infected","escaped","driving","passenger"]: continue
		var d: float = z.position.distance_squared_to(a.position)
		if d < distance:
			distance = d
			target = Vector2i(a.position)
	if distance == INF:
		if z.get("searching",false) and z.step<z.path.size(): return
		target = entrances[rng.randi_range(0,entrances.size()-1)]
		z.searching = true
	else:
		z.searching = false
	_route(z,target)

func _escape(delta: float) -> void:
	if car.driving:
		driver.position = car.position / unit
		driver.state = "passenger"
	elif driver.state == "passenger":
		if routes.region.has_point(Vector2i(driver.position)):
			_shelter(driver)
		else: driver.state = "escaped"
	else:
		if car.position.y >= (Grid.HIGHWAY_Y+0.5)*unit: car.rotation = -PI/2
		car.drive(8.0,0,delta)
		driver.position = car.position / unit
		if driver.position.x < routes.region.position.x:
			driver.state = "escaped"
			car.park()

func _physics_process(delta: float) -> void:
	if not running or paused: return
	if int(elapsed) != int(elapsed+delta):
		var safe := residents.filter(func(a): return a.state=="hidden").size()
		var escaped := residents.filter(func(a): return a.state=="escaped").size()
		get_window().title = "BEFORE ZERO  |  %d sheltered   %d escaped   %d zombies   |  P pause   R reset" % [safe,escaped,horde.size()]
	elapsed += delta
	nav_tick -= delta
	var refresh := nav_tick <= 0
	if refresh: nav_tick = 0.4
	for a in residents:
		if a.state in ["hidden","escaped","infected"]: continue
		if a.state in ["driving","passenger"]:
			_escape(delta)
			continue
		if a.state == "alert" and elapsed>=a.react_at: _shelter(a)
		if a.age < 18 and refresh: _guide(a)
		if a.state == "boarding" and (car.driving or parking.distance_to(car.position/unit)>0.2):
			_shelter(a)
		if a.state == "following" and not a.path.is_empty() and a.position.distance_to(Vector2(a.path.back())+Vector2.ONE*0.5)<1.1:
			continue
		if _walk(a,delta * (3.9 if a.age<18 else 3.2)):
			if a.state == "seeking": a.state = "hidden"
			elif a.state == "boarding": a.state = "driving"
	var turned := []
	for z in horde:
		if refresh: _pursue(z)
		_walk(z,z.speed*delta)
		for a in residents:
			if a.state in ["hidden","escaped","driving","passenger","infected"]: continue
			if z.position.distance_to(a.position)<0.7:
				if a.state=="seeking" and not a.path.is_empty(): taken.erase(a.path.back())
				a.state = "infected"
				for kid in residents:
					if kid.supervisor==a.id:
						kid.supervisor = ""
						if kid.state=="following": _guide(kid)
				turned.append({"position":a.position,"art":"infected","path":[],"step":0,"speed":1.8})
	horde.append_array(turned)
	queue_redraw()

func _draw() -> void:
	for a in residents:
		if a.state in ["escaped","infected","driving","passenger"]: continue
		_draw_actor(a,1.15 if a.age<18 else 1.6, a.state=="hidden")
	for z in horde: _draw_actor(z,1.55,false)

func _draw_actor(a: Dictionary, height: float, hiding: bool) -> void:
	var size := Vector2(0.8,1.0)*height*unit
	var point: Vector2 = a.position*unit - size * Vector2(0.5,0.69)
	if running and not hiding and a.step<a.path.size():
		point.y += sin(elapsed*11 + a.position.x)*1.4
	draw_texture_rect(ART[a.art],Rect2(point,size),false,Color(1,1,1,0.6 if hiding else 1.0))
